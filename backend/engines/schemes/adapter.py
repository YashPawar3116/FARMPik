"""HTTP-facing adapter for the authoritative SchemeEligibity engine.

This module deliberately contains no eligibility rules.  It only converts the
saved wizard answer shape into ``SchemeEligibity.FarmerProfile`` and formats
the engine verdicts for the web and Android clients.
"""
from __future__ import annotations

from dataclasses import asdict
from datetime import date
from pathlib import Path
from typing import Any
import sys

ROOT = Path(__file__).resolve().parents[2]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from .SchemeEligibity import Answer, FarmerProfile, VerdictStatus, evaluate_all, explain_why, load_schemes


def _answer(value: Any) -> Answer:
    value = str(value or "unknown").strip().lower()
    return Answer.YES if value in {"yes", "true", "1", "completed", "verified"} else Answer.NO if value in {"no", "false", "0"} else Answer.UNKNOWN


def _land_hectares(profile: dict[str, Any]) -> float | None:
    try:
        raw = profile.get("land_ha", profile.get("land_area_hectare"))
        if raw is None or raw == "":
            return None
        amount = float(raw)
    except (TypeError, ValueError):
        return None
    unit = str(profile.get("land_unit") or "hectare").lower()
    return amount * ({"acre": 0.404686, "guntha": 0.010117, "hectare": 1}.get(unit, 1))


def _documents(profile: dict[str, Any]) -> list[str]:
    docs = [str(value) for value in profile.get("docs", []) if value]
    if _answer(profile.get("land_record_712_status")) == Answer.YES:
        docs.append("7_12")
    if _answer(profile.get("land_record_8a_status")) == Answer.YES:
        docs.append("8_A")
    return docs


def farmer_from_profile(profile: dict[str, Any]) -> FarmerProfile:
    ownership = str(profile.get("land_ownership") or profile.get("farmer_type") or "unknown").lower()
    livestock = {str(item).lower() for item in profile.get("livestock", [])}
    irrigation = str(profile.get("irrigation") or "")
    acquired = profile.get("land_acquisition_date")
    try:
        acquired_date = date.fromisoformat(str(acquired)) if acquired else None
    except ValueError:
        acquired_date = None
    return FarmerProfile(
        state="Maharashtra", district=profile.get("district") or None, taluka=profile.get("taluka") or None,
        village=profile.get("village") or None, category=profile.get("caste") or profile.get("category") or None,
        gender=profile.get("gender") or None, age=int(profile["age"]) if profile.get("age") is not None else None,
        land_owned=Answer.YES if ownership in {"own", "joint", "mixed", "owner_farmer", "mixed_farmer"} else Answer.NO if ownership in {"leased", "tenant_farmer", "sharecropper"} else Answer.UNKNOWN,
        land_area_hectare=_land_hectares(profile), land_record_712_8a=_answer(profile.get("land_record_712_8a") or profile.get("land_record_712_status")),
        land_acquisition_date=acquired_date, land_acquisition_mode=profile.get("land_acquisition_mode"),
        is_income_tax_filer=_answer(profile.get("is_income_tax_filer")), is_govt_employee_current_or_retired=_answer(profile.get("is_govt_employee_current_or_retired")),
        govt_employee_exempt_category=profile.get("govt_employee_exempt_category"), draws_pension_above_threshold=_answer(profile.get("draws_pension_above_threshold")),
        monthly_pension_inr=profile.get("monthly_pension_inr"), is_registered_professional_in_practice=_answer(profile.get("is_registered_professional_in_practice")),
        holds_constitutional_public_office=_answer(profile.get("holds_constitutional_public_office")), is_institutional_landholder=_answer(profile.get("is_institutional_landholder")),
        is_epfo_nps_esic_member=_answer(profile.get("is_epfo_nps_esic_member")), aadhaar_linked=_answer(profile.get("aadhaar_status")),
        aadhaar_bank_seeded=_answer(profile.get("bank_account_status")), farmer_id_registered=_answer(profile.get("farmer_id_status")),
        pm_kisan_already_registered=_answer(profile.get("pm_kisan_already_registered")), spouse_already_registered_pm_kisan=_answer(profile.get("spouse_already_registered_pm_kisan")),
        crop_registered_epeek_pahani=_answer(profile.get("crop_registered_epeek_pahani")), widow_status=_answer(profile.get("widow_status")),
        bpl_or_ration_card=_answer(profile.get("bpl_or_ration_card")), crop_grown=list(profile.get("crops") or []), irrigation_source=irrigation or None,
        has_livestock=Answer.YES if livestock - {"none"} else Answer.NO if "none" in livestock else Answer.UNKNOWN,
        has_poultry=Answer.YES if "poultry" in livestock else Answer.NO if livestock else Answer.UNKNOWN,
        has_fisheries=Answer.YES if "fishery" in livestock else Answer.NO if livestock else Answer.UNKNOWN,
        has_beekeeping=Answer.YES if "bees" in livestock else Answer.NO if livestock else Answer.UNKNOWN,
        has_farm_pond=Answer.YES if "farm_pond" in irrigation else Answer.NO if irrigation else Answer.UNKNOWN,
        has_drip_or_sprinkler=Answer.YES if any(item in irrigation for item in ("drip", "sprinkler")) else Answer.NO if irrigation else Answer.UNKNOWN,
        has_tractor_or_machinery=Answer.YES if profile.get("equipment") and "none" not in profile["equipment"] else Answer.NO if profile.get("equipment") else Answer.UNKNOWN,
        has_vehicle=_answer(profile.get("has_vehicle")), documents_already_have=_documents(profile),
    )


def _official_url(raw: dict[str, Any]) -> str:
    info = raw.get("scheme_info", {}).get("blocks", [])
    for block in info:
        for field in block.get("fields", []):
            if field.get("path") in {"official_scheme_page", "official_portal", "website"} and field.get("value"):
                return str(field["value"])
    application = raw.get("application") or {}
    return str(application.get("official_url") or application.get("url") or "")


def evaluate_profile(profile: dict[str, Any], schemes_path: str | Path) -> dict[str, Any]:
    requirements = load_schemes(str(schemes_path))
    raw_schemes = __import__("json").loads(Path(schemes_path).read_text(encoding="utf-8"))["schemes"]
    raw_by_id = {item["scheme_id"]: item for item in raw_schemes}
    verdicts = evaluate_all(farmer_from_profile(profile), requirements)
    results = []
    for verdict in verdicts:
        raw = raw_by_id[verdict.scheme_id]
        explanation = explain_why(verdict, str(profile.get("preferred_language") or "en")) if verdict.blocking_reason_code else "Your recorded farmer details meet the scheme's checked conditions."
        results.append({
            "scheme_id": verdict.scheme_id, "scheme_name": verdict.scheme_name, "status": verdict.status.value,
            "primary_reason": explanation, "reasons": [explanation], "missing_fields": verdict.missing_farmer_answers,
            "missing_documents": [item.display_name for item in verdict.pending_documents], "failed_rules": [verdict.blocking_reason] if verdict.status == VerdictStatus.NOT_ELIGIBLE and verdict.blocking_reason else [],
            "presentation": {"official_url": _official_url(raw), "benefit": verdict.benefit_summary, "application_status": verdict.application_status},
            "source": {"dataset": "canonical_schemes.json", "scheme_id": verdict.scheme_id, "last_checked": verdict.last_checked},
        })
    return {"canonical_only": True, "engine": "SchemeEligibity.py", "count": len(results), "results": results}
