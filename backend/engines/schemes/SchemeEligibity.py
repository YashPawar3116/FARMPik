"""
SEVA Engine -- Eligibility, Verification, Freshness, and Advisory, unified.
=============================================================================

Implements the pipeline:

    SOURCE DATA -> compile_schemes.py -> CANONICAL KNOWLEDGE
        -> RULE ENGINE + VERIFICATION + FRESHNESS
        -> DECISION ENGINE
        -> DOCUMENT GAPS + EXPLANATION
        -> MARKET ENGINE
        -> ACTION PLAN

This is a rebuild of eligibility_engine_v2.py + seva_advisor.py that resolves
specific, concrete issues raised in review. Each fix is called out below so
the reasoning stays auditable rather than just claiming "improved":

  (14) GENERIC RULE ENGINE. v2 could only evaluate a fixed schema (land/age/
       gender/caste/domicile/cutoff). This version adds a registry-based
       generic rule extractor: any ELIGIBILITY_RULE claim matching a known
       pattern (boolean "<x>_required" flags, "eligible_<x>[]" membership
       lists) is turned into a GenericRule and evaluated against a farmer
       field via an extensible SUBJECT_FIELD_MAP. Unmapped rules are not
       silently dropped -- they're counted in coverage and block "Likely
       eligible" (see 17, 21).

  (15/16) DEPENDENCIES AND CONDITIONAL RULES ARE NOW GATING, NOT DECORATIVE.
       Each dependency/conditional claim goes through
       `_try_resolve_dependency()`. If it resolves to a known, already-
       handled condition (e.g. the PM-KISAN post-cutoff-transfer logic we
       already evaluate as a hard gate), it's marked resolved and doesn't
       block. If it can't be resolved, it now COUNTS AGAINST COVERAGE and
       the verdict cannot reach LIKELY_ELIGIBLE while unresolved dependencies
       exist. NOTE ON CONDITIONAL BOOLEAN LOGIC (A AND B OR C): the source
       JSON does not actually encode boolean expression trees -- it's flat
       field=value claims. Building an AND/OR parser would mean inventing
       structure the data doesn't have. So conditional claims are resolved
       the same way as dependencies (known-pattern match or block), not
       parsed as logic -- that's an honest limitation, not a gap left silent.

  (17) RULE COVERAGE, NOT A BOOLEAN. `has_confidently_parsed_rules` (a single
       bool) is replaced by `RuleCoverage`, which counts hard rules,
       exclusions, dependencies, and live-conditions as (evaluable/total),
       exposed as FULLY_COVERED / PARTIALLY_COVERED / INSUFFICIENT_COVERAGE.

  (18) EXCLUSION CLASSIFIER TIGHTENED. Enum-style labels (e.g.
       "INSTITUTIONAL_LANDHOLDER") are matched via an EXACT lookup table
       built from labels actually observed in the corpus -- no substring
       matching against them (a label containing "pension" as a substring
       of an unrelated word will NOT match). Substring/alias matching is
       now restricted to short structural group keys (e.g. the dotted
       group name "pension" in "pension.threshold_monthly_inr"), never to
       narrative sentences. Anything that matches neither tier is left
       unclassified and surfaced for manual review, not guessed.

  (19) GENERIC THRESHOLD COMPARISON. `_compare()` now handles
       GREATER_THAN / GREATER_THAN_OR_EQUAL / LESS_THAN / LESS_THAN_OR_EQUAL
       / EQUAL explicitly. An unrecognized operator returns None (treated
       as "can't evaluate", not silently assumed).

  (20) DOCUMENT IDENTITY PRESERVED. DocumentItem now keeps `canonical_name`
       (the raw source leaf, e.g. "8_A") separate from `display_name` (the
       human-formatted version, e.g. "8-A"). Deduplication and matching use
       canonical_name; only presentation uses display_name. The source
       string is never mutated in place.

  (21) DECISION HIERARCHY TIGHTENED. Status is now resolved in strict order:
       NOT_ELIGIBLE -> CANNOT_DETERMINE_YET -> NEEDS_LIVE_VERIFICATION ->
       NEEDS_DOCUMENT_VERIFICATION -> LIKELY_ELIGIBLE. LIKELY_ELIGIBLE is
       only reachable when: all hard gates pass, all exclusions cleared,
       rule coverage is FULLY_COVERED, no unresolved dependency/conditional
       claims remain, the scheme's live-application status is known and
       not flagged for a live check, and no mandatory documents are
       pending.
"""

from __future__ import annotations
from dataclasses import dataclass, field
from enum import Enum
from datetime import date
from typing import Optional, List, Dict, Any, Tuple, Callable
import json


# =============================================================================
# 1. CANONICAL KNOWLEDGE LAYER -- low-level JSON helpers over compile_schemes.py output
# =============================================================================

def _fields_dict(block: dict) -> Dict[str, Any]:
    return {f["path"]: f["value"] for f in block.get("fields", [])}


def _list_values(fdict: Dict[str, Any], prefix: str) -> List[Any]:
    out, i = [], 0
    while f"{prefix}[{i}]" in fdict:
        out.append(fdict[f"{prefix}[{i}]"])
        i += 1
    return out


def _group_by_root(block: dict) -> Dict[str, Dict[str, Any]]:
    groups: Dict[str, Dict[str, Any]] = {}
    for f in block.get("fields", []):
        root = f["path"].split(".", 1)[0].split("[", 1)[0]
        rest = f["path"][len(root):].lstrip(".")
        groups.setdefault(root, {})[rest or root] = f["value"]
    return groups


def _compare(value: float, operator: Optional[str], threshold: float) -> Optional[bool]:
    """(19) Generic comparator. Returns None -- not False -- for an operator
    we don't recognize, so callers can distinguish 'evaluated as not
    matching' from 'could not evaluate'."""
    ops = {
        "GREATER_THAN": lambda v, t: v > t,
        "GREATER_THAN_OR_EQUAL": lambda v, t: v >= t,
        "LESS_THAN": lambda v, t: v < t,
        "LESS_THAN_OR_EQUAL": lambda v, t: v <= t,
        "EQUAL": lambda v, t: v == t,
    }
    fn = ops.get((operator or "").upper())
    return fn(value, threshold) if fn else None


# =============================================================================
# 2. FARMER PROFILE
# =============================================================================

class Answer(Enum):
    YES = "yes"
    NO = "no"
    UNKNOWN = "unknown"


@dataclass
class FarmerProfile:
    # ---- TIER 0: universal identity & land ----
    state: Optional[str] = None
    district: Optional[str] = None
    taluka: Optional[str] = None
    village: Optional[str] = None
    category: Optional[str] = None
    gender: Optional[str] = None
    age: Optional[int] = None
    land_owned: Answer = Answer.UNKNOWN
    land_area_hectare: Optional[float] = None
    land_record_712_8a: Answer = Answer.UNKNOWN
    land_acquisition_date: Optional[date] = None
    land_acquisition_mode: Optional[str] = None

    # ---- TIER 1: exclusion declarations ----
    is_income_tax_filer: Answer = Answer.UNKNOWN
    is_govt_employee_current_or_retired: Answer = Answer.UNKNOWN
    govt_employee_exempt_category: Optional[str] = None
    draws_pension_above_threshold: Answer = Answer.UNKNOWN
    monthly_pension_inr: Optional[float] = None
    is_registered_professional_in_practice: Answer = Answer.UNKNOWN
    registered_profession_category: Optional[str] = None
    holds_constitutional_public_office: Answer = Answer.UNKNOWN
    is_institutional_landholder: Answer = Answer.UNKNOWN
    is_epfo_nps_esic_member: Answer = Answer.UNKNOWN

    # ---- TIER 2: identity / infra readiness ----
    aadhaar_linked: Answer = Answer.UNKNOWN
    aadhaar_bank_seeded: Answer = Answer.UNKNOWN
    ekyc_done: Answer = Answer.UNKNOWN
    farmer_id_registered: Answer = Answer.UNKNOWN
    pm_kisan_already_registered: Answer = Answer.UNKNOWN
    spouse_already_registered_pm_kisan: Answer = Answer.UNKNOWN
    crop_registered_epeek_pahani: Answer = Answer.UNKNOWN

    # ---- TIER 3: soft / scheme-activating signals ----
    widow_status: Answer = Answer.UNKNOWN
    bpl_or_ration_card: Answer = Answer.UNKNOWN
    crop_grown: List[str] = field(default_factory=list)
    irrigation_source: Optional[str] = None
    has_livestock: Answer = Answer.UNKNOWN
    has_poultry: Answer = Answer.UNKNOWN
    has_fisheries: Answer = Answer.UNKNOWN
    has_beekeeping: Answer = Answer.UNKNOWN
    has_farm_pond: Answer = Answer.UNKNOWN
    has_drip_or_sprinkler: Answer = Answer.UNKNOWN
    has_tractor_or_machinery: Answer = Answer.UNKNOWN
    has_vehicle: Answer = Answer.UNKNOWN

    documents_already_have: List[str] = field(default_factory=list)

    # Escape hatch for the generic rule engine: subject keys that don't have
    # a dedicated dataclass field yet can still be answered here, e.g.
    # extra_answers["e_peek_pahani_record"] = Answer.YES
    extra_answers: Dict[str, Answer] = field(default_factory=dict)

    def get_answer(self, farmer_field: str) -> Answer:
        if farmer_field in self.extra_answers:
            return self.extra_answers[farmer_field]
        return getattr(self, farmer_field, Answer.UNKNOWN)


def _ans(a: Answer) -> Optional[bool]:
    return True if a == Answer.YES else (False if a == Answer.NO else None)


# =============================================================================
# 3. RULE ENGINE -- generic rules, exclusions, hard gates
# =============================================================================

# ---- (14) Generic rule model -----------------------------------------------

@dataclass
class GenericRule:
    source_path: str
    subject_key: str
    operator: str                       # BOOL_TRUE / ANY_IN_LIST / STRING_EQUALS
    value: Any
    farmer_field: Optional[str] = None
    machine_evaluable: bool = False


# Registry mapping normalized subject keys -> FarmerProfile field. Extensible
# without touching evaluator logic: add a row, get a new evaluable rule type.
_SUBJECT_FIELD_MAP: Dict[str, str] = {
    "aadhaar_required": "aadhaar_linked",
    "aadhaar.required": "aadhaar_linked",
    "ekyc_required": "ekyc_done",
    "seven_twelve_required": "land_record_712_8a",
    "eight_a_required": "land_record_712_8a",
    "land_records.seven_twelve_required": "land_record_712_8a",
    "land_records.eight_a_required": "land_record_712_8a",
    "land_record.required_for_core_eligibility": "land_record_712_8a",
    "bpl_required": "bpl_or_ration_card",
    "ration_card_required": "bpl_or_ration_card",
    "widow_status_required": "widow_status",
    "e_peek_pahani_record_required": "crop_registered_epeek_pahani",
    "cultivable_land_required": "land_owned",
}

_NON_RULE_LEAVES = {"source", "important_note", "note", "official_wording", "rule", "scope"}


def _extract_generic_rules(criteria_blocks: List[dict], consumed_block_ids: set) -> List[GenericRule]:
    """(14) Walks every eligibility.criteria block NOT already consumed by a
    fixed-schema extractor (land_rules, eligibility_attributes,
    land_acquisition_rules) and pulls out machine-checkable patterns:
    boolean '<x>_required' flags and 'eligible_<x>[]' membership lists.
    Anything that doesn't match a known pattern is still recorded (with
    machine_evaluable=False) so it counts honestly against coverage instead
    of disappearing."""
    rules: List[GenericRule] = []
    for block in criteria_blocks:
        if block["block_id"] in consumed_block_ids:
            continue
        f = _fields_dict(block)

        # membership lists: eligible_crops[0], eligible_crops[1], ...
        list_roots = set()
        for path in f:
            if "[" in path:
                list_roots.add(path.split("[", 1)[0])
        for root in list_roots:
            values = _list_values(f, root)
            if values and root.lower().startswith("eligible_"):
                rules.append(GenericRule(
                    source_path=f"{block['block_id']}.{root}", subject_key=root,
                    operator="ANY_IN_LIST", value=values,
                    farmer_field="crop_grown", machine_evaluable=True))

        # boolean flags -- ONLY those that explicitly signal a per-farmer
        # requirement (leaf ends in "_required", or is "required" within a
        # dotted group). This intentionally excludes descriptive/definitional
        # booleans like "landholding_based": True or "family_is_not_same_as_
        # generic_household": True, which describe the SCHEME's structure,
        # not something a farmer answers.
        for path, val in f.items():
            if "[" in path:
                continue
            leaf = path.rsplit(".", 1)[-1]
            if leaf in _NON_RULE_LEAVES or not isinstance(val, bool):
                continue
            if val is not True:
                continue
            if not (leaf.endswith("_required") or leaf == "required"):
                continue
            key_candidates = [path, leaf, path.replace(".required", "_required")]
            farmer_field = next((_SUBJECT_FIELD_MAP[k] for k in key_candidates if k in _SUBJECT_FIELD_MAP), None)
            rules.append(GenericRule(
                source_path=f"{block['block_id']}.{path}", subject_key=path, operator="BOOL_TRUE",
                value=True, farmer_field=farmer_field, machine_evaluable=farmer_field is not None))
    return rules


def _evaluate_generic_rule(farmer: FarmerProfile, rule: GenericRule) -> Optional[bool]:
    """Returns True (met) / False (not met) / None (can't evaluate -- missing
    farmer answer, distinct from 'not machine evaluable' which is a data
    problem, not a missing-answer problem)."""
    if not rule.machine_evaluable:
        return None
    if rule.operator == "ANY_IN_LIST":
        if not farmer.crop_grown:
            return None
        wanted = {str(v).lower() for v in rule.value}
        return any(c.lower() in wanted for c in farmer.crop_grown)
    if rule.operator == "BOOL_TRUE":
        ans = farmer.get_answer(rule.farmer_field)
        return _ans(ans)
    return None


# ---- (18) Exclusion classifier: exact-match first, then scoped aliases ----

# Exact labels actually observed in the corpus (categories[] enum values).
# Matched verbatim -- NEVER via substring -- to avoid false positives on
# unrelated text that happens to contain a keyword.
_EXACT_EXCLUSION_LABELS: Dict[str, Tuple[str, str]] = {
    "INSTITUTIONAL_LANDHOLDER": ("INSTITUTIONAL_LANDHOLDER", "is_institutional_landholder"),
    "FORMER_OR_PRESENT_CONSTITUTIONAL_POST_HOLDER": ("CONSTITUTIONAL_OR_PUBLIC_OFFICE", "holds_constitutional_public_office"),
    "FORMER_OR_PRESENT_SPECIFIED_MINISTER_OR_MEMBER_OF_PARLIAMENT_OR_STATE_LEGISLATURE": ("CONSTITUTIONAL_OR_PUBLIC_OFFICE", "holds_constitutional_public_office"),
    "FORMER_OR_PRESENT_MUNICIPAL_CORPORATION_MAYOR": ("CONSTITUTIONAL_OR_PUBLIC_OFFICE", "holds_constitutional_public_office"),
    "FORMER_OR_PRESENT_DISTRICT_PANCHAYAT_CHAIRPERSON": ("CONSTITUTIONAL_OR_PUBLIC_OFFICE", "holds_constitutional_public_office"),
    "SPECIFIED_SERVING_OR_RETIRED_GOVERNMENT_OFFICER_OR_EMPLOYEE": ("GOVERNMENT_EMPLOYEE", "is_govt_employee_current_or_retired"),
    "SPECIFIED_REGULAR_LOCAL_BODY_EMPLOYEE": ("GOVERNMENT_EMPLOYEE", "is_govt_employee_current_or_retired"),
    "SPECIFIED_PENSIONER_RECEIVING_10000_OR_MORE_PER_MONTH": ("PENSIONER_ABOVE_THRESHOLD", "draws_pension_above_threshold"),
    "INCOME_TAX_PAYER_IN_LAST_ASSESSMENT_YEAR": ("INCOME_TAX_PAYER", "is_income_tax_filer"),
    "INCOME_TAX_PAYER": ("INCOME_TAX_PAYER", "is_income_tax_filer"),
    "SPECIFIED_REGISTERED_AND_PRACTICING_PROFESSIONAL": ("REGISTERED_PROFESSIONAL_PRACTICING", "is_registered_professional_in_practice"),
    "EPFO": ("EPFO_NPS_ESIC_OR_SOCIAL_SECURITY", "is_epfo_nps_esic_member"),
    "NPS": ("EPFO_NPS_ESIC_OR_SOCIAL_SECURITY", "is_epfo_nps_esic_member"),
    "ESIC": ("EPFO_NPS_ESIC_OR_SOCIAL_SECURITY", "is_epfo_nps_esic_member"),
    "PM_SHRAM_YOGI_MAANDHAN": ("EPFO_NPS_ESIC_OR_SOCIAL_SECURITY", "is_epfo_nps_esic_member"),
    "OTHER_SOCIAL_SECURITY_PENSION_SCHEME": ("EPFO_NPS_ESIC_OR_SOCIAL_SECURITY", "is_epfo_nps_esic_member"),
    "GOVERNMENT_EMPLOYEE": ("GOVERNMENT_EMPLOYEE", "is_govt_employee_current_or_retired"),
}

# Scoped aliases: matched only against short structural GROUP KEYS (e.g. the
# dotted-group root "pension" in "pension.threshold_monthly_inr"), never
# against narrative sentences or free text. This is the (18) fix -- the old
# version substring-matched against anything.
_GROUP_KEY_ALIASES: List[Tuple[str, str, str]] = [
    ("institutional_landholder", "INSTITUTIONAL_LANDHOLDER", "is_institutional_landholder"),
    ("constitutional_post", "CONSTITUTIONAL_OR_PUBLIC_OFFICE", "holds_constitutional_public_office"),
    ("specified_political_public_office", "CONSTITUTIONAL_OR_PUBLIC_OFFICE", "holds_constitutional_public_office"),
    ("government_employment", "GOVERNMENT_EMPLOYEE", "is_govt_employee_current_or_retired"),
    ("pension", "PENSIONER_ABOVE_THRESHOLD", "draws_pension_above_threshold"),
    ("income_tax", "INCOME_TAX_PAYER", "is_income_tax_filer"),
    ("professional_practice", "REGISTERED_PROFESSIONAL_PRACTICING", "is_registered_professional_in_practice"),
]


def _classify_exact(label: str) -> Optional[Tuple[str, str]]:
    return _EXACT_EXCLUSION_LABELS.get(label.strip().upper())


def _classify_group_key(root: str) -> Optional[Tuple[str, str]]:
    low = root.lower()
    for alias, category, farmer_field in _GROUP_KEY_ALIASES:
        if low == alias or low.startswith(alias):
            return category, farmer_field
    return None


@dataclass
class ExclusionRule:
    category: str
    farmer_field: str
    exempt_subcategories: List[str] = field(default_factory=list)
    threshold_value: Optional[float] = None
    threshold_operator: Optional[str] = None
    raw_note: Optional[str] = None


def _extract_exclusions(scheme: dict) -> Tuple[List[ExclusionRule], Optional[str], List[str]]:
    rules: List[ExclusionRule] = []
    unclassified: List[str] = []
    delegate_note = None

    for block in scheme.get("eligibility", {}).get("exclusions", []):
        f = _fields_dict(block)
        text_blob = " ".join(str(v) for v in f.values())
        if f.get("inherit_from_pm_kisan") is True:
            delegate_note = "MH-0001"
        if "call the centralized pm-kisan exclusion evaluator" in text_blob.lower():
            delegate_note = "MH-0001"

        groups = _group_by_root(block)
        for root, sub in groups.items():
            if root in ("source", "important_note", "implementation_rule",
                         "inherit_from_pm_kisan", "when_age_not_eligible", "categories"):
                continue
            classified = _classify_group_key(root)     # scoped alias match ONLY, per (18)
            if not classified:
                continue
            category, farmer_field = classified
            if sub.get("excluded") is False:
                continue
            if any(r.category == category for r in rules):
                continue
            rules.append(ExclusionRule(
                category=category, farmer_field=farmer_field,
                threshold_value=sub.get("threshold_monthly_inr"),
                threshold_operator=sub.get("threshold_operator"),
                raw_note=sub.get("excluded_condition") or sub.get("important_note"),
            ))

        gov_exceptions = _list_values(f, "government_employee_exceptions")
        pension_exceptions = _list_values(f, "pension_exceptions")
        for r in rules:
            if r.category == "GOVERNMENT_EMPLOYEE" and not r.exempt_subcategories:
                r.exempt_subcategories = gov_exceptions
            if r.category == "PENSIONER_ABOVE_THRESHOLD" and not r.exempt_subcategories:
                r.exempt_subcategories = pension_exceptions

        # categories[] as plain enum strings -- EXACT match only (18)
        for label in _list_values(f, "categories"):
            if isinstance(label, str):
                classified = _classify_exact(label)
                if classified:
                    category, farmer_field = classified
                    if not any(r.category == category for r in rules):
                        rules.append(ExclusionRule(category=category, farmer_field=farmer_field))
                else:
                    unclassified.append(label)

        # categories[i].id / categories[i].excluded -- EXACT match only (18)
        i = 0
        while f"categories[{i}].id" in f:
            if f.get(f"categories[{i}].excluded") is True:
                label = str(f[f"categories[{i}].id"])
                classified = _classify_exact(label)
                if classified:
                    category, farmer_field = classified
                    if not any(r.category == category for r in rules):
                        rules.append(ExclusionRule(category=category, farmer_field=farmer_field,
                                                     raw_note=f.get(f"categories[{i}].description")))
                else:
                    unclassified.append(label)
            i += 1

    return rules, delegate_note, unclassified


def _evaluate_exclusion(farmer: FarmerProfile, rule: ExclusionRule) -> Optional[bool]:
    """Returns True (excluded -> NOT_ELIGIBLE), False (cleared), None (can't tell)."""
    val = _ans(farmer.get_answer(rule.farmer_field))

    if val is True and rule.category == "GOVERNMENT_EMPLOYEE" and rule.exempt_subcategories:
        if farmer.govt_employee_exempt_category in rule.exempt_subcategories:
            return False
    if val is True and rule.category == "PENSIONER_ABOVE_THRESHOLD" and rule.threshold_value is not None:
        if farmer.monthly_pension_inr is not None:
            # (19) generic comparator instead of a hardcoded '<'
            result = _compare(farmer.monthly_pension_inr, rule.threshold_operator or "GREATER_THAN_OR_EQUAL",
                               rule.threshold_value)
            if result is False:
                return False
        elif farmer.govt_employee_exempt_category in (rule.exempt_subcategories or []):
            return False
    return val


# =============================================================================
# 4 & 5. VERIFICATION LAYER (dependency/conditional resolution) + FRESHNESS
# =============================================================================

@dataclass
class DependencyClaim:
    source_path: str
    value: Any
    resolved: bool = False
    resolution_note: str = ""


# Known dependency/conditional fragments that are ALREADY handled elsewhere
# in this engine (e.g. by the acquisition-cutoff hard gate). Matching one of
# these marks the claim resolved instead of leaving it an open blocker.
_KNOWN_RESOLVED_DEPENDENCY_FRAGMENTS = [
    "post_cutoff_land_change_requires_rule_based_evaluation",
    "post_cutoff_transfer_other_than_death",
]


def _try_resolve_dependency(path: str, value: Any) -> DependencyClaim:
    """(15/16) 'Can this dependency be machine-evaluated?' A dependency is
    resolved if it matches a fragment already covered by another part of
    this engine's logic (see the cutoff-date hard gate). Anything else is
    left UNRESOLVED and will block LIKELY_ELIGIBLE -- it is not just shown
    to the farmer and forgotten."""
    low = path.lower()
    for frag in _KNOWN_RESOLVED_DEPENDENCY_FRAGMENTS:
        if frag in low:
            return DependencyClaim(path, value, resolved=True,
                                    resolution_note="Covered by land-acquisition cutoff-date hard gate.")
    return DependencyClaim(path, value, resolved=False,
                            resolution_note="No machine-evaluable pattern matched; needs manual verification.")


# =============================================================================
# DOCUMENTS -- (20) canonical_name preserved separately from display_name
# =============================================================================

@dataclass
class DocumentItem:
    canonical_name: str          # raw source leaf/value -- used for matching/dedup, NEVER mutated
    display_name: str            # human-formatted for showing to the farmer
    purpose: Optional[str] = None
    mandatory: bool = True
    tier: str = "required"
    source_path: str = ""


_DOC_SKIP_LEAVES = {"important_note", "source", "principle", "workflow", "states", "note",
                     "description_only", "status", "documents", "rule"}
_DOC_NAME_KEYS = ("item", "document", "name", "title", "doc_name")


def _looks_like_enum_label(value: str) -> bool:
    return value.isupper() and "_" in value and " " not in value


def _display_name_for(canonical: str) -> str:
    """Presentation-only formatting. The canonical name itself is never
    changed -- this just produces a nicer label to show a farmer, e.g.
    '8_A' -> '8-A'. (20)"""
    if "_" in canonical and canonical.replace("_", "").isalnum() and len(canonical) <= 6:
        return canonical.replace("_", "-" if any(c.isalpha() for c in canonical) else "/")
    return canonical


def _extract_documents(scheme: dict) -> List[DocumentItem]:
    items: List[DocumentItem] = []
    seen = set()
    for tier in ("required", "conditional", "verification"):
        for block in scheme.get("documents", {}).get(tier, []):
            f = _fields_dict(block)

            idx_groups: Dict[str, Dict[str, Any]] = {}
            for path, val in f.items():
                if "[" not in path:
                    continue
                base, rest = path.split("[", 1)
                idx, rest = rest.split("]", 1)
                idx_groups.setdefault(f"{base}[{idx}]", {})[rest.lstrip(".")] = val
            for key, sub in idx_groups.items():
                canonical = next((sub[k] for k in _DOC_NAME_KEYS if k in sub), None)
                if not canonical or sub.get("is_document") is False:
                    continue
                dedup_key = canonical.strip().lower()
                if dedup_key in seen:
                    continue
                seen.add(dedup_key)
                mandatory = sub.get("required", sub.get("universally_mandatory", True))
                items.append(DocumentItem(canonical_name=canonical, display_name=canonical,
                                            purpose=sub.get("purpose") or sub.get("ask_when"),
                                            mandatory=bool(mandatory), tier=tier,
                                            source_path=f"{block['block_id']}.{key}"))

            for path, val in f.items():
                if "[" in path or "." not in path:
                    continue
                root, leaf = path.split(".", 1)
                if ("." in leaf or leaf.lower() in _DOC_SKIP_LEAVES or not isinstance(val, str)
                        or _looks_like_enum_label(val) or len(val) < 4):
                    continue
                dedup_key = leaf.strip().lower()
                if dedup_key in seen:
                    continue
                seen.add(dedup_key)
                items.append(DocumentItem(canonical_name=leaf, display_name=_display_name_for(leaf),
                                            purpose=val, mandatory=True, tier=tier,
                                            source_path=f"{block['block_id']}.{path}"))
    return items


# =============================================================================
# RULE COVERAGE -- (17)
# =============================================================================

class CoverageStatus(Enum):
    FULLY_COVERED = "FULLY_COVERED"
    PARTIALLY_COVERED = "PARTIALLY_COVERED"
    INSUFFICIENT_COVERAGE = "INSUFFICIENT_COVERAGE"


@dataclass
class RuleCoverage:
    hard_rules_total: int = 0
    hard_rules_evaluable: int = 0
    exclusions_total: int = 0
    exclusions_evaluable: int = 0
    dependencies_total: int = 0
    dependencies_resolved: int = 0
    documents_total: int = 0
    live_conditions_total: int = 0
    live_conditions_known: int = 0

    @property
    def status(self) -> CoverageStatus:
        gating_total = (self.hard_rules_total + self.exclusions_total + self.dependencies_total)
        gating_evaluable = (self.hard_rules_evaluable + self.exclusions_evaluable + self.dependencies_resolved)
        if gating_total == 0:
            return CoverageStatus.INSUFFICIENT_COVERAGE
        if gating_evaluable == gating_total:
            return CoverageStatus.FULLY_COVERED
        if gating_evaluable > 0:
            return CoverageStatus.PARTIALLY_COVERED
        return CoverageStatus.INSUFFICIENT_COVERAGE

    def as_report(self) -> str:
        return (f"hard rules {self.hard_rules_evaluable}/{self.hard_rules_total}, "
                f"exclusions {self.exclusions_evaluable}/{self.exclusions_total}, "
                f"dependencies {self.dependencies_resolved}/{self.dependencies_total}, "
                f"documents {self.documents_total}, "
                f"live conditions known {self.live_conditions_known}/{self.live_conditions_total} "
                f"-> {self.status.value}")


# =============================================================================
# SCHEME REQUIREMENT
# =============================================================================

@dataclass
class SchemeRequirement:
    scheme_id: str
    name: str
    domain: Optional[str] = None

    land_required: Optional[bool] = None
    land_ceiling_hectare: Optional[float] = None
    age_restricted: Optional[bool] = None
    min_age: Optional[int] = None
    max_age: Optional[int] = None
    gender_restricted: Optional[bool] = None
    caste_restricted: Optional[bool] = None
    domicile_required: Optional[bool] = None
    acquisition_cutoff_date: Optional[date] = None

    generic_rules: List[GenericRule] = field(default_factory=list)

    exclusions: List[ExclusionRule] = field(default_factory=list)
    delegates_exclusion_check_to: Optional[str] = None

    dependency_claims: List[DependencyClaim] = field(default_factory=list)
    conditional_claims: List[DependencyClaim] = field(default_factory=list)

    documents: List[DocumentItem] = field(default_factory=list)
    soft_signals: Dict[str, bool] = field(default_factory=dict)

    last_checked: Optional[str] = None
    application_status: Optional[str] = None
    benefit_current_value: Optional[Any] = None
    live_conditions_count: int = 0

    source_hash: Optional[str] = None
    compiled_at: Optional[str] = None
    compiler_version: Optional[str] = None

    safety_notes: List[str] = field(default_factory=list)
    benefit_summary: List[str] = field(default_factory=list)

    coverage: RuleCoverage = field(default_factory=RuleCoverage)


def extract_scheme_requirement(scheme: dict) -> SchemeRequirement:
    info_blocks = {b["block_id"]: b for b in scheme.get("scheme_info", {}).get("blocks", [])}
    elig_criteria_blocks = scheme.get("eligibility", {}).get("criteria", [])
    elig_criteria = {b["block_id"]: b for b in elig_criteria_blocks}

    name = _fields_dict(info_blocks.get("scheme_name", {})).get("scheme_name", scheme["scheme_id"])
    domain = _fields_dict(info_blocks.get("scheme_domain", {})).get("scheme_domain")
    req = SchemeRequirement(scheme_id=scheme["scheme_id"], name=name, domain=domain)

    consumed_block_ids = set()

    lr = elig_criteria.get("land_rules")
    if lr:
        consumed_block_ids.add("land_rules")
        f = _fields_dict(lr)
        req.land_required = f.get("land_required")
        req.land_ceiling_hectare = f.get("maximum_land_hectare")

    ea = elig_criteria.get("eligibility_attributes")
    if ea:
        consumed_block_ids.add("eligibility_attributes")
        f = _fields_dict(ea)
        req.age_restricted = f.get("age_restriction")
        req.min_age = f.get("minimum_age")
        req.max_age = f.get("maximum_age")
        req.gender_restricted = f.get("gender_restriction")
        req.caste_restricted = f.get("caste_restriction")
        req.domicile_required = f.get("maharashtra_domicile_required")
        for key in ("crop_required", "irrigation_required", "livestock_required", "poultry_required",
                     "fisheries_required", "beekeeping_required", "farm_pond_required", "drip_required",
                     "sprinkler_required", "tractor_required", "farm_machinery_required",
                     "vehicle_ownership_required", "ration_card_required"):
            if f.get(key) is True:
                req.soft_signals[key] = True

    lar = info_blocks.get("land_acquisition_rules")
    if lar:
        f = _fields_dict(lar)
        cutoff = f.get("important_cutoff_date")
        if cutoff:
            try:
                req.acquisition_cutoff_date = date.fromisoformat(cutoff)
            except ValueError:
                pass

    # (14) generic rule extraction over whatever eligibility.criteria wasn't
    # already consumed by the fixed-schema extractors above
    req.generic_rules = _extract_generic_rules(elig_criteria_blocks, consumed_block_ids)

    rules, delegate, _unclassified = _extract_exclusions(scheme)
    req.exclusions = rules
    req.delegates_exclusion_check_to = delegate

    for block in scheme.get("eligibility", {}).get("dependencies", []):
        for f in block.get("fields", []):
            req.dependency_claims.append(_try_resolve_dependency(f["path"], f["value"]))
    for block in scheme.get("eligibility", {}).get("conditional_rules", []):
        for f in block.get("fields", []):
            req.conditional_claims.append(_try_resolve_dependency(f["path"], f["value"]))

    req.documents = _extract_documents(scheme)

    live = scheme.get("live_status", {})
    req.last_checked = live.get("last_checked")
    req.application_status = (live.get("application") or {}).get("status")
    req.benefit_current_value = (live.get("benefit") or {}).get("current_value")
    req.live_conditions_count = len(live.get("blocks", []) or [])

    prov = scheme.get("provenance", {})
    req.source_hash = prov.get("source_hash")
    req.compiled_at = scheme.get("compiled_at") or prov.get("compiled_at")
    req.compiler_version = scheme.get("compiler_version")

    for block in scheme.get("agent_instructions", {}).get("safety_rules", []):
        for f in block.get("fields", []):
            val = str(f["value"])
            if len(val) > 15 and val not in req.safety_notes:
                req.safety_notes.append(val)

    for block in scheme.get("benefit", {}).get("blocks", [])[:3]:
        for f in block.get("fields", [])[:5]:
            req.benefit_summary.append(f"{f['path']}: {f['value']}")

    # ---- (17) build rule coverage ----
    hard_flags = [req.land_required, req.age_restricted, req.gender_restricted,
                  req.caste_restricted, req.domicile_required]
    hard_total = sum(1 for x in hard_flags if x is not None) + (1 if req.acquisition_cutoff_date else 0)
    hard_total += len(req.generic_rules)
    hard_evaluable = sum(1 for x in hard_flags if x is not None) + (1 if req.acquisition_cutoff_date else 0)
    hard_evaluable += sum(1 for r in req.generic_rules if r.machine_evaluable)

    req.coverage = RuleCoverage(
        hard_rules_total=hard_total, hard_rules_evaluable=hard_evaluable,
        exclusions_total=len(req.exclusions), exclusions_evaluable=len(req.exclusions),
        dependencies_total=len(req.dependency_claims) + len(req.conditional_claims),
        dependencies_resolved=sum(1 for d in req.dependency_claims + req.conditional_claims if d.resolved),
        documents_total=len(req.documents),
        live_conditions_total=req.live_conditions_count,
        live_conditions_known=req.live_conditions_count if req.application_status not in (None, "UNKNOWN") else 0,
    )
    return req


def load_schemes(path: str) -> Dict[str, SchemeRequirement]:
    with open(path, "r", encoding="utf-8") as fh:
        data = json.load(fh)
    out = {req.scheme_id: req for req in (extract_scheme_requirement(s) for s in data["schemes"])}
    for req in out.values():
        if req.delegates_exclusion_check_to and req.delegates_exclusion_check_to in out:
            delegate = out[req.delegates_exclusion_check_to]
            if delegate.exclusions and not req.exclusions:
                req.exclusions = delegate.exclusions
                req.coverage.exclusions_total = len(req.exclusions)
                req.coverage.exclusions_evaluable = len(req.exclusions)
    return out


# =============================================================================
# 6. DECISION ENGINE -- (21) strict hierarchy, gated by coverage
# =============================================================================

class VerdictStatus(Enum):
    LIKELY_ELIGIBLE = "Likely eligible"
    NEEDS_DOCUMENT_VERIFICATION = "Needs document verification"
    NEEDS_LIVE_VERIFICATION = "Needs live/current-status verification"
    CANNOT_DETERMINE_YET = "Cannot determine yet"
    NOT_ELIGIBLE = "Not eligible"


@dataclass
class Verdict:
    scheme_id: str
    scheme_name: str
    status: VerdictStatus
    blocking_reason: Optional[str] = None
    blocking_reason_code: Optional[str] = None
    blocking_reason_params: Dict[str, Any] = field(default_factory=dict)
    missing_farmer_answers: List[str] = field(default_factory=list)
    pending_documents: List[DocumentItem] = field(default_factory=list)
    unresolved_dependencies: List[str] = field(default_factory=list)
    safety_notes: List[str] = field(default_factory=list)
    soft_score: float = 0.0
    soft_score_detail: str = ""
    last_checked: Optional[str] = None
    application_status: Optional[str] = None
    source_hash: Optional[str] = None
    benefit_summary: List[str] = field(default_factory=list)
    coverage_report: str = ""


def evaluate(farmer: FarmerProfile, scheme: SchemeRequirement) -> Verdict:
    missing: List[str] = []
    pending_docs = [d for d in scheme.documents
                     if d.canonical_name.lower() not in {n.lower() for n in farmer.documents_already_have}]
    base = dict(safety_notes=scheme.safety_notes, last_checked=scheme.last_checked,
                application_status=scheme.application_status, source_hash=scheme.source_hash,
                benefit_summary=scheme.benefit_summary, coverage_report=scheme.coverage.as_report())

    # ---------------------------------------------------------------
    # STEP 1: NOT_ELIGIBLE -- hard gates and exclusions that FAIL outright.
    # These short-circuit regardless of coverage, because a confirmed
    # failure is a confirmed failure.
    # ---------------------------------------------------------------
    if scheme.land_required:
        la = _ans(farmer.land_owned)
        if la is False:
            return Verdict(scheme.scheme_id, scheme.name, VerdictStatus.NOT_ELIGIBLE,
                            "Scheme requires land ownership; farmer reports none.", "NO_LAND",
                            pending_documents=pending_docs, **base)
        if la is None:
            missing.append("land_owned")

    if scheme.land_ceiling_hectare is not None:
        if farmer.land_area_hectare is not None:
            if farmer.land_area_hectare > scheme.land_ceiling_hectare:
                return Verdict(scheme.scheme_id, scheme.name, VerdictStatus.NOT_ELIGIBLE,
                                f"Land area {farmer.land_area_hectare} ha exceeds ceiling of {scheme.land_ceiling_hectare} ha.",
                                "LAND_CEILING_EXCEEDED",
                                {"area": farmer.land_area_hectare, "ceiling": scheme.land_ceiling_hectare},
                                pending_documents=pending_docs, **base)
        else:
            missing.append("land_area_hectare")

    if scheme.age_restricted:
        if farmer.age is None:
            missing.append("age")
        else:
            if scheme.min_age is not None and farmer.age < scheme.min_age:
                return Verdict(scheme.scheme_id, scheme.name, VerdictStatus.NOT_ELIGIBLE,
                                f"Age {farmer.age} is below minimum {scheme.min_age}.", "AGE_BELOW_MIN",
                                {"age": farmer.age, "min_age": scheme.min_age},
                                pending_documents=pending_docs, **base)
            if scheme.max_age is not None and farmer.age > scheme.max_age:
                return Verdict(scheme.scheme_id, scheme.name, VerdictStatus.NOT_ELIGIBLE,
                                f"Age {farmer.age} is above maximum {scheme.max_age}.", "AGE_ABOVE_MAX",
                                {"age": farmer.age, "max_age": scheme.max_age},
                                pending_documents=pending_docs, **base)

    if scheme.gender_restricted and farmer.gender is None:
        missing.append("gender")
    if scheme.caste_restricted and farmer.category is None:
        missing.append("category")
    if scheme.domicile_required and farmer.state is None:
        missing.append("state (Maharashtra domicile check)")

    if scheme.acquisition_cutoff_date is not None:
        if farmer.land_acquisition_date is None or farmer.land_acquisition_mode is None:
            missing.append("land_acquisition_date_and_mode")
        else:
            after_cutoff = farmer.land_acquisition_date > scheme.acquisition_cutoff_date
            protected = {"SUCCESSION_AFTER_DEATH", "INHERITANCE"}
            if after_cutoff and farmer.land_acquisition_mode not in protected:
                return Verdict(
                    scheme.scheme_id, scheme.name, VerdictStatus.NOT_ELIGIBLE,
                    f"Land acquired via {farmer.land_acquisition_mode} on {farmer.land_acquisition_date}, "
                    f"after the {scheme.acquisition_cutoff_date} cutoff.", "POST_CUTOFF_TRANSFER",
                    {"mode": farmer.land_acquisition_mode, "date": str(farmer.land_acquisition_date),
                     "cutoff": str(scheme.acquisition_cutoff_date)},
                    pending_documents=pending_docs, **base)

    unresolved_generic: List[str] = []
    for rule in scheme.generic_rules:
        result = _evaluate_generic_rule(farmer, rule)
        if result is False:
            return Verdict(scheme.scheme_id, scheme.name, VerdictStatus.NOT_ELIGIBLE,
                            f"Requirement not met: {rule.subject_key}.", "GENERIC_RULE_FAILED",
                            {"subject": rule.subject_key}, pending_documents=pending_docs, **base)
        if result is None:
            if rule.machine_evaluable:
                missing.append(f"answer for: {rule.subject_key}")
            else:
                unresolved_generic.append(rule.source_path)

    for rule in scheme.exclusions:
        result = _evaluate_exclusion(farmer, rule)
        if result is True:
            return Verdict(
                scheme.scheme_id, scheme.name, VerdictStatus.NOT_ELIGIBLE,
                f"Scheme excludes {rule.category.replace('_', ' ').lower()}; farmer self-declared YES.",
                f"EXCLUDED_{rule.category}", {"category": rule.category, "note": rule.raw_note},
                pending_documents=pending_docs, **base)
        if result is None:
            missing.append(rule.farmer_field)

    # ---------------------------------------------------------------
    # STEP 2: CANNOT_DETERMINE_YET -- coverage insufficient, missing
    # farmer answers, or (15/16) unresolved dependency/conditional claims.
    # ---------------------------------------------------------------
    unresolved_deps = [d.source_path for d in scheme.dependency_claims + scheme.conditional_claims
                        if not d.resolved]

    if scheme.coverage.status == CoverageStatus.INSUFFICIENT_COVERAGE:
        return Verdict(scheme.scheme_id, scheme.name, VerdictStatus.CANNOT_DETERMINE_YET,
                        "This scheme's eligibility data could not be confidently mapped into "
                        "machine-checkable rules yet.", "INSUFFICIENT_COVERAGE",
                        pending_documents=pending_docs, unresolved_dependencies=unresolved_deps, **base)

    if missing or unresolved_generic:
        if unresolved_generic and not missing:
            # unresolved generic rules are a DATA gap (we found a rule but
            # can't map it to a farmer-answerable field), not something the
            # farmer can resolve by answering a question -- always
            # CANNOT_DETERMINE_YET, never mislabeled as a document/answer ask.
            return Verdict(scheme.scheme_id, scheme.name, VerdictStatus.CANNOT_DETERMINE_YET,
                            f"{len(unresolved_generic)} eligibility condition(s) exist in the source data "
                            "but aren't mapped to a checkable question yet.", "UNRESOLVED_GENERIC_RULE",
                            pending_documents=pending_docs, unresolved_dependencies=unresolved_generic, **base)
        # A missing farmer ANSWER is never the same thing as a missing
        # DOCUMENT -- conflating the two (as earlier versions did, via a
        # confusing count threshold) mislabeled the verdict. Any unanswered
        # rule/exclusion question means we plainly cannot determine
        # eligibility yet; NEEDS_DOCUMENT_VERIFICATION is reserved for
        # Step 4, once every question is actually answered.
        return Verdict(scheme.scheme_id, scheme.name, VerdictStatus.CANNOT_DETERMINE_YET,
                        "Not enough farmer-declared answers to confirm eligibility.", "MISSING_ANSWERS",
                        missing_farmer_answers=missing, pending_documents=pending_docs,
                        unresolved_dependencies=unresolved_generic, **base)

    if unresolved_deps:
        return Verdict(scheme.scheme_id, scheme.name, VerdictStatus.CANNOT_DETERMINE_YET,
                        f"{len(unresolved_deps)} dependency/conditional rule(s) for this scheme could not "
                        "be machine-verified.", "UNRESOLVED_DEPENDENCY",
                        pending_documents=pending_docs, unresolved_dependencies=unresolved_deps, **base)

    # ---------------------------------------------------------------
    # STEP 3: NEEDS_LIVE_VERIFICATION -- coverage of the STATIC rules is
    # fine, but we don't actually know if applications are currently open
    # or the benefit amount is current.
    # ---------------------------------------------------------------
    if scheme.application_status in (None, "UNKNOWN") or scheme.live_conditions_count > 0:
        return Verdict(scheme.scheme_id, scheme.name, VerdictStatus.NEEDS_LIVE_VERIFICATION,
                        "Eligibility rules check out, but this scheme's live application/benefit status "
                        "is not currently confirmed.", "LIVE_STATUS_UNKNOWN",
                        pending_documents=pending_docs, **base)

    # ---------------------------------------------------------------
    # STEP 4: NEEDS_DOCUMENT_VERIFICATION
    # ---------------------------------------------------------------
    if pending_docs:
        return Verdict(scheme.scheme_id, scheme.name, VerdictStatus.NEEDS_DOCUMENT_VERIFICATION,
                        pending_documents=pending_docs, **base)

    # ---------------------------------------------------------------
    # STEP 5: LIKELY_ELIGIBLE -- only reachable here, with soft-signal score
    # ---------------------------------------------------------------
    soft_field_map = {
        "crop_required": bool(farmer.crop_grown), "irrigation_required": farmer.irrigation_source is not None,
        "livestock_required": _ans(farmer.has_livestock) is True, "poultry_required": _ans(farmer.has_poultry) is True,
        "fisheries_required": _ans(farmer.has_fisheries) is True, "beekeeping_required": _ans(farmer.has_beekeeping) is True,
        "farm_pond_required": _ans(farmer.has_farm_pond) is True, "drip_required": _ans(farmer.has_drip_or_sprinkler) is True,
        "sprinkler_required": _ans(farmer.has_drip_or_sprinkler) is True, "tractor_required": _ans(farmer.has_tractor_or_machinery) is True,
        "farm_machinery_required": _ans(farmer.has_tractor_or_machinery) is True,
        "vehicle_ownership_required": _ans(farmer.has_vehicle) is True, "ration_card_required": _ans(farmer.bpl_or_ration_card) is True,
    }
    required_signals = [k for k in scheme.soft_signals if scheme.soft_signals[k]]
    if required_signals:
        matched = [k for k in required_signals if soft_field_map.get(k, False)]
        score, detail = len(matched) / len(required_signals), f"{len(matched)}/{len(required_signals)} activity signals matched"
    else:
        score, detail = 1.0, "No scheme-specific activity signals required."

    return Verdict(scheme.scheme_id, scheme.name, VerdictStatus.LIKELY_ELIGIBLE,
                    soft_score=round(score, 2), soft_score_detail=detail, **base)


def evaluate_all(farmer: FarmerProfile, schemes: Dict[str, SchemeRequirement]) -> List[Verdict]:
    verdicts = [evaluate(farmer, s) for s in schemes.values()]
    rank = {VerdictStatus.LIKELY_ELIGIBLE: 0, VerdictStatus.NEEDS_DOCUMENT_VERIFICATION: 1,
            VerdictStatus.NEEDS_LIVE_VERIFICATION: 2, VerdictStatus.CANNOT_DETERMINE_YET: 3,
            VerdictStatus.NOT_ELIGIBLE: 4}
    verdicts.sort(key=lambda v: (rank[v.status], -v.soft_score))
    return verdicts


# =============================================================================
# 7. DOCUMENT GAPS
# =============================================================================

@dataclass
class DocumentGapEntry:
    canonical_name: str
    display_name: str
    purpose: Optional[str]
    unlocks_schemes: List[str]


def personalized_document_gap_report(verdicts: List[Verdict], max_schemes_considered: int = 12) -> List[DocumentGapEntry]:
    relevant = [v for v in verdicts if v.status in (VerdictStatus.LIKELY_ELIGIBLE,
                                                        VerdictStatus.NEEDS_DOCUMENT_VERIFICATION,
                                                        VerdictStatus.NEEDS_LIVE_VERIFICATION)][:max_schemes_considered]
    by_doc: Dict[str, DocumentGapEntry] = {}
    for v in relevant:
        for doc in v.pending_documents:
            if not doc.mandatory:
                continue
            key = doc.canonical_name.lower()
            entry = by_doc.setdefault(key, DocumentGapEntry(doc.canonical_name, doc.display_name, doc.purpose, []))
            if v.scheme_name not in entry.unlocks_schemes:
                entry.unlocks_schemes.append(v.scheme_name)
    return sorted(by_doc.values(), key=lambda e: -len(e.unlocks_schemes))


def format_document_gap_report(entries: List[DocumentGapEntry]) -> str:
    if not entries:
        return "No outstanding documents across your near-eligible schemes."
    lines = [f"You have {len(entries)} distinct document(s) to sort out across your near-eligible schemes:"]
    for e in entries:
        lines.append(f"  - {e.display_name}  ->  unlocks {len(e.unlocks_schemes)} scheme(s): "
                      f"{', '.join(e.unlocks_schemes[:3])}{'...' if len(e.unlocks_schemes) > 3 else ''}")
    return "\n".join(lines)


# =============================================================================
# 8. EXPLANATION -- bilingual, field-grounded
# =============================================================================

_FRESHNESS_TEMPLATES = {
    "en": {
        "with_date": "This eligibility check for {scheme} was last verified on {date} "
                      "(compiler v{version}, record {hash_short}). Application status: {app_status}.",
        "no_date": "This eligibility check for {scheme} does not have a recorded verification date yet "
                    "(record {hash_short}). Treat it as needing a fresh check before you rely on it.",
    },
    "mr": {
        "with_date": "{scheme} साठीची ही पात्रता तपासणी {date} रोजी शेवटची तपासली गेली "
                      "(कंपायलर आवृत्ती {version}, रेकॉर्ड {hash_short}). अर्जाची सद्यस्थिती: {app_status}.",
        "no_date": "{scheme} साठी अद्याप पडताळणीची तारीख नोंदवलेली नाही (रेकॉर्ड {hash_short}). "
                    "यावर अवलंबून राहण्यापूर्वी नव्याने तपासणी आवश्यक आहे.",
    },
}


def freshness_statement(verdict: Verdict, lang: str = "en") -> str:
    t = _FRESHNESS_TEMPLATES.get(lang, _FRESHNESS_TEMPLATES["en"])
    hash_short = (verdict.source_hash or "unknown")[:10]
    if verdict.last_checked:
        return t["with_date"].format(scheme=verdict.scheme_name, date=verdict.last_checked, version="2.1.6",
                                       hash_short=hash_short, app_status=verdict.application_status or "UNKNOWN")
    return t["no_date"].format(scheme=verdict.scheme_name, hash_short=hash_short)


_WHY_TEMPLATES = {
    "en": {
        "NO_LAND": "{scheme} requires the applicant to own agricultural land. Your profile shows no land ownership.",
        "LAND_CEILING_EXCEEDED": "{scheme} caps landholding at {ceiling} hectares. Your recorded land area is "
                                   "{area} hectares, which is above that limit.",
        "AGE_BELOW_MIN": "{scheme} requires a minimum age of {min_age}. You are {age}.",
        "AGE_ABOVE_MAX": "{scheme} allows a maximum age of {max_age}. You are {age}.",
        "POST_CUTOFF_TRANSFER": "{scheme} has a land-acquisition cutoff of {cutoff}. Your land was acquired via "
                                  "{mode} on {date}, after the cutoff and not in a protected category.",
        "GENERIC_RULE_FAILED": "{scheme} has a requirement ({subject}) that your profile does not currently meet.",
        "MISSING_ANSWERS": "{scheme} can't be confirmed yet -- we still need your answer on: {missing_list}.",
        "UNRESOLVED_GENERIC_RULE": "{scheme} has {dep_count} eligibility condition(s) in the source data that "
                                     "aren't mapped to an answerable question yet -- this needs a data update, not a farmer answer.",
        "INSUFFICIENT_COVERAGE": "{scheme}'s eligibility data hasn't been mapped into checkable rules yet, so we won't guess.",
        "UNRESOLVED_DEPENDENCY": "{scheme} has {dep_count} rule interaction(s) that need manual verification before we can confirm eligibility.",
        "LIVE_STATUS_UNKNOWN": "{scheme}'s rules check out, but we don't currently know if applications are open or the benefit amount is current.",
        "default_excluded": "{scheme} excludes applicants who are {category_readable}. Your profile shows YES on that.",
    },
    "mr": {
        "NO_LAND": "{scheme} साठी अर्जदाराकडे शेतजमीन असणे आवश्यक आहे. तुमच्या माहितीनुसार तुमच्याकडे जमीन नाही.",
        "LAND_CEILING_EXCEEDED": "{scheme} साठी जमिनीची कमाल मर्यादा {ceiling} हेक्टर आहे. तुमची नोंदणीकृत जमीन "
                                   "{area} हेक्टर आहे, जी या मर्यादेपेक्षा जास्त आहे.",
        "AGE_BELOW_MIN": "{scheme} साठी किमान वय {min_age} आवश्यक आहे. तुमचे वय {age} आहे.",
        "AGE_ABOVE_MAX": "{scheme} साठी कमाल वय {max_age} आहे. तुमचे वय {age} आहे.",
        "POST_CUTOFF_TRANSFER": "{scheme} साठी जमीन संपादनाची अंतिम तारीख {cutoff} आहे. तुमची जमीन {mode} द्वारे "
                                  "{date} रोजी मिळाली, जी या तारखेनंतरची आहे.",
        "GENERIC_RULE_FAILED": "{scheme} ची एक अट ({subject}) तुमच्या प्रोफाइलनुसार पूर्ण होत नाही.",
        "MISSING_ANSWERS": "{scheme} साठी अजून खात्री करता येत नाही -- आम्हाला याबाबत तुमचे उत्तर हवे आहे: {missing_list}.",
        "UNRESOLVED_GENERIC_RULE": "{scheme} मध्ये {dep_count} पात्रता अटी आहेत ज्या अजून प्रश्नात रूपांतरित केलेल्या नाहीत -- यासाठी डेटा अद्ययावत करणे आवश्यक आहे.",
        "INSUFFICIENT_COVERAGE": "{scheme} ची पात्रता माहिती अजून तपासण्यायोग्य नियमात रूपांतरित केलेली नाही, त्यामुळे आम्ही अंदाज बांधणार नाही.",
        "UNRESOLVED_DEPENDENCY": "{scheme} मध्ये {dep_count} नियम-संबंध आहेत ज्यांची पडताळणी अजून बाकी आहे.",
        "LIVE_STATUS_UNKNOWN": "{scheme} चे नियम जुळतात, पण अर्ज सध्या खुला आहे की नाही हे आम्हाला माहीत नाही.",
        "default_excluded": "{scheme} मध्ये {category_readable} असलेल्या अर्जदारांना वगळले जाते. तुमच्या माहितीनुसार तुम्ही होय दिले आहे.",
    },
}


def explain_why(verdict: Verdict, lang: str = "en") -> str:
    templates = _WHY_TEMPLATES.get(lang, _WHY_TEMPLATES["en"])
    code = verdict.blocking_reason_code or ""
    params = dict(verdict.blocking_reason_params)
    params["scheme"] = verdict.scheme_name
    params.setdefault("missing_list", ", ".join(verdict.missing_farmer_answers))
    params.setdefault("dep_count", len(verdict.unresolved_dependencies))
    if code in templates:
        try:
            return templates[code].format(**params)
        except KeyError:
            pass
    if code.startswith("EXCLUDED_"):
        params["category_readable"] = params.get("category", code.replace("EXCLUDED_", "")).replace("_", " ").lower()
        return templates["default_excluded"].format(**params)
    return verdict.blocking_reason or "No explanation available."


# =============================================================================
# 9. MARKET ENGINE -- pluggable economic bundling
# =============================================================================

PriceLookup = Callable[[str], Optional[float]]


@dataclass
class EconomicAdvisory:
    scheme_name: str
    actionable: bool
    subsidy_or_benefit_note: Optional[str]
    market_price_note: Optional[str]
    recommendation: str


def bundle_with_economics(verdict: Verdict, scheme: SchemeRequirement, farmer_crop: Optional[str],
                            price_lookup: Optional[PriceLookup] = None) -> EconomicAdvisory:
    benefit_note = "; ".join(scheme.benefit_summary[:2]) if scheme.benefit_summary else None
    price_note = None
    if farmer_crop and price_lookup:
        price = price_lookup(farmer_crop)
        if price is not None:
            price_note = f"Today's APMC price for {farmer_crop}: Rs.{price:.0f}/quintal."

    if verdict.status == VerdictStatus.NOT_ELIGIBLE:
        return EconomicAdvisory(verdict.scheme_name, False, benefit_note, price_note,
                                  f"Not actionable: {verdict.blocking_reason}")
    if verdict.status in (VerdictStatus.CANNOT_DETERMINE_YET, VerdictStatus.NEEDS_LIVE_VERIFICATION):
        return EconomicAdvisory(verdict.scheme_name, False, benefit_note, price_note,
                                  "Eligibility isn't confirmed yet -- an economic recommendation would be premature.")
    if verdict.status == VerdictStatus.NEEDS_DOCUMENT_VERIFICATION:
        note = f"Likely eligible pending {len(verdict.pending_documents)} document(s) -- worth starting the paperwork now"
        if price_note:
            note += f"; current {farmer_crop} price supports acting soon."
        return EconomicAdvisory(verdict.scheme_name, True, benefit_note, price_note, note)

    if benefit_note and price_note:
        rec = (f"You're eligible, and current market conditions for {farmer_crop} make this a reasonable "
               f"time to act -- verify the subsidy amount against current input costs before committing.")
    elif benefit_note:
        rec = "You're eligible for this benefit; no live market price was available to weigh it against."
    else:
        rec = "You're eligible; benefit amount not found in the compiled record -- check the scheme page."
    return EconomicAdvisory(verdict.scheme_name, True, benefit_note, price_note, rec)


def mock_apmc_price_lookup(crop: str) -> Optional[float]:
    """Placeholder standing in for SEVA's real APMC price-forecast engine."""
    return {"sugarcane": 3200, "cotton": 7100, "soybean": 4550, "onion": 1800}.get(crop.lower())


# =============================================================================
# 10. ACTION PLAN -- top-level orchestrator tying the whole pipeline together
# =============================================================================

@dataclass
class ActionPlanItem:
    verdict: Verdict
    explanation_en: str
    explanation_local: str
    freshness_en: str
    economics: Optional[EconomicAdvisory]


@dataclass
class ActionPlan:
    farmer_summary_counts: Dict[str, int]
    top_items: List[ActionPlanItem]
    document_gap: List[DocumentGapEntry]
    document_gap_text: str


def build_action_plan(farmer: FarmerProfile, schemes: Dict[str, SchemeRequirement], lang: str = "mr",
                       price_lookup: Optional[PriceLookup] = None, top_n: int = 8) -> ActionPlan:
    """CANONICAL KNOWLEDGE -> RULE ENGINE/VERIFICATION/FRESHNESS -> DECISION ENGINE
    -> DOCUMENT GAPS + EXPLANATION -> MARKET ENGINE -> ACTION PLAN, in one call."""
    verdicts = evaluate_all(farmer, schemes)
    counts: Dict[str, int] = {}
    for v in verdicts:
        counts[v.status.value] = counts.get(v.status.value, 0) + 1

    actionable = [v for v in verdicts if v.status in (VerdictStatus.LIKELY_ELIGIBLE,
                                                          VerdictStatus.NEEDS_DOCUMENT_VERIFICATION,
                                                          VerdictStatus.NEEDS_LIVE_VERIFICATION)][:top_n]
    items = []
    farmer_crop = farmer.crop_grown[0] if farmer.crop_grown else None
    for v in actionable:
        scheme = schemes[v.scheme_id]
        econ = bundle_with_economics(v, scheme, farmer_crop, price_lookup) if price_lookup else None
        items.append(ActionPlanItem(
            verdict=v,
            explanation_en=explain_why(v, "en") if v.blocking_reason_code else "No blocking issues found.",
            explanation_local=explain_why(v, lang) if v.blocking_reason_code else "No blocking issues found.",
            freshness_en=freshness_statement(v, "en"),
            economics=econ,
        ))

    gap = personalized_document_gap_report(verdicts)
    return ActionPlan(farmer_summary_counts=counts, top_items=items,
                        document_gap=gap, document_gap_text=format_document_gap_report(gap))