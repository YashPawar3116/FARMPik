from __future__ import annotations

from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_JUSTIFY, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import mm
from reportlab.platypus import (
    BaseDocTemplate,
    Flowable,
    Frame,
    KeepTogether,
    PageBreak,
    PageTemplate,
    Paragraph,
    Spacer,
    Table,
    TableStyle,
)

from generate_stage1_report import (
    Diagram,
    FONT,
    FONT_BOLD,
    FONT_ITALIC,
    GREEN,
    INK,
    LINE,
    MID_GREY,
    PALE_GREEN,
)


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "docs" / "FARMPik_Project_Explainer_and_Opportunity_Brief.pdf"
CONTENT_WIDTH = A4[0] - 40 * mm


styles = {
    "cover_kicker": ParagraphStyle(
        "BriefCoverKicker", fontName=FONT_BOLD, fontSize=13, leading=19,
        alignment=TA_CENTER, textColor=GREEN, spaceAfter=12,
    ),
    "cover_title": ParagraphStyle(
        "BriefCoverTitle", fontName=FONT_BOLD, fontSize=27, leading=34,
        alignment=TA_CENTER, textColor=GREEN, spaceAfter=16,
    ),
    "cover_subtitle": ParagraphStyle(
        "BriefCoverSubtitle", fontName=FONT, fontSize=15, leading=22,
        alignment=TA_CENTER, textColor=INK, spaceAfter=14,
    ),
    "cover_small": ParagraphStyle(
        "BriefCoverSmall", fontName=FONT, fontSize=11, leading=17,
        alignment=TA_CENTER, textColor=MID_GREY,
    ),
    "eyebrow": ParagraphStyle(
        "BriefEyebrow", fontName=FONT_BOLD, fontSize=9, leading=12,
        textColor=GREEN, spaceAfter=6,
    ),
    "page_title": ParagraphStyle(
        "BriefPageTitle", fontName=FONT_BOLD, fontSize=19, leading=24,
        textColor=GREEN, spaceAfter=12, keepWithNext=True,
    ),
    "section": ParagraphStyle(
        "BriefSection", fontName=FONT_BOLD, fontSize=12, leading=16,
        textColor=INK, spaceBefore=8, spaceAfter=6, keepWithNext=True,
    ),
    "body": ParagraphStyle(
        "BriefBody", fontName=FONT, fontSize=10.6, leading=15,
        alignment=TA_JUSTIFY, textColor=INK, spaceAfter=8,
    ),
    "body_left": ParagraphStyle(
        "BriefBodyLeft", parent=None, fontName=FONT, fontSize=10.6, leading=15,
        alignment=TA_LEFT, textColor=INK, spaceAfter=6,
    ),
    "bullet": ParagraphStyle(
        "BriefBullet", fontName=FONT, fontSize=10.3, leading=14.5,
        leftIndent=13, firstLineIndent=-9, textColor=INK, spaceAfter=4,
    ),
    "caption": ParagraphStyle(
        "BriefCaption", fontName=FONT_ITALIC, fontSize=9, leading=12,
        alignment=TA_CENTER, textColor=MID_GREY, spaceBefore=3, spaceAfter=7,
    ),
    "table_body": ParagraphStyle(
        "BriefTableBody", fontName=FONT, fontSize=8.7, leading=11.4,
        textColor=INK,
    ),
    "table_header": ParagraphStyle(
        "BriefTableHeader", fontName=FONT_BOLD, fontSize=8.8, leading=11.4,
        alignment=TA_CENTER, textColor=INK,
    ),
    "callout": ParagraphStyle(
        "BriefCallout", fontName=FONT_BOLD, fontSize=11, leading=16,
        alignment=TA_LEFT, textColor=GREEN, spaceAfter=3,
    ),
}


def para(text: str, kind: str = "body") -> Paragraph:
    return Paragraph(text, styles[kind])


def grid(rows, widths, font_size=8.7):
    data = []
    for row_index, row in enumerate(rows):
        style = styles["table_header"] if row_index == 0 else styles["table_body"]
        data.append([Paragraph(str(cell), style) for cell in row])
    table = Table(data, colWidths=widths, repeatRows=1, hAlign="LEFT")
    table.setStyle(TableStyle([
        ("GRID", (0, 0), (-1, -1), 0.45, LINE),
        ("BACKGROUND", (0, 0), (-1, 0), PALE_GREEN),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, colors.HexColor("#F7F9F7")]),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 5),
        ("RIGHTPADDING", (0, 0), (-1, -1), 5),
        ("TOPPADDING", (0, 0), (-1, -1), 4),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
    ]))
    return table


def bullets(items):
    return [para("•  " + item, "bullet") for item in items]


class SupplyChainDiagram(Flowable):
    def __init__(self, width: float, height: float = 152):
        super().__init__()
        self.width = width
        self.height = height

    def wrap(self, avail_width, avail_height):
        self.width = min(self.width, avail_width)
        return self.width, self.height

    def draw(self):
        canvas = self.canv
        stages = (
            "Farm lot\nprepared",
            "FPO\naggregate /\ngrade",
            "Storage\nhold / release",
            "Buyer\nmatch / offer",
            "Transport\npickup / move",
            "Delivery\naccept / settle",
        )
        box_width = 67
        gap = (self.width - len(stages) * box_width) / (len(stages) - 1)
        box_height = 54
        y = 81
        start = 0
        for index, label in enumerate(stages):
            x = start + index * (box_width + gap)
            canvas.setFillColor(PALE_GREEN if index in (0, 3, 5) else colors.white)
            canvas.setStrokeColor(GREEN if index in (0, 3, 5) else LINE)
            canvas.roundRect(x, y, box_width, box_height, 5, fill=1, stroke=1)
            canvas.setFillColor(INK)
            canvas.setFont(FONT_BOLD, 8.6)
            lines = label.split("\n")
            line_height = 10
            first_y = y + (box_height + (len(lines) - 1) * line_height) / 2 - 3
            for line_index, text in enumerate(lines):
                canvas.drawCentredString(
                    x + box_width / 2,
                    first_y - line_index * line_height,
                    text,
                )
            if index < len(stages) - 1:
                x1 = x + box_width
                x2 = x + box_width + gap - 3
                center_y = y + box_height / 2
                canvas.setStrokeColor(MID_GREY)
                canvas.line(x1 + 1, center_y, x2, center_y)
                path = canvas.beginPath()
                path.moveTo(x2, center_y)
                path.lineTo(x2 - 5, center_y + 3)
                path.lineTo(x2 - 5, center_y - 3)
                path.close()
                canvas.setFillColor(MID_GREY)
                canvas.drawPath(path, fill=1, stroke=0)
        canvas.setFillColor(MID_GREY)
        canvas.setFont(FONT_ITALIC, 8.5)
        canvas.drawCentredString(
            self.width / 2,
            48,
            "Physical flow: produce and custody    |    Information flow: lot, terms and evidence",
        )
        canvas.setFont(FONT_BOLD, 8.5)
        canvas.setFillColor(GREEN)
        canvas.drawCentredString(
            self.width / 2,
            30,
            "Future supply-chain modules; current app is a market-comparison prototype.",
        )


def status_table():
    return grid((
        ("LIVE / CONNECTED TODAY", "PROTOTYPE / FUTURE"),
        ("Crop and quantity input; GPS/manual farm location; vehicle assumptions; location check; live market comparison API; returned APMC prices; transport estimate; result ranking; map markers; route workflow when a Valhalla endpoint is configured.", "Profiles are not stored; lots are not published; buyer demand is not matched; transporter/FPO accounts are unavailable; trip tracking, orders, payments, settlement and disputes are not connected."),
    ), [CONTENT_WIDTH * .5, CONTENT_WIDTH * .5])


PAGES = [
    {
        "number": "01",
        "title": "The project in one minute",
        "subtitle": "A practical market-and-logistics decision aid, with a staged path toward supply-chain coordination.",
        "paragraphs": [
            "FARMPik is a mobile-first agricultural market comparison app. A farmer enters a crop, quantity, farm location and vehicle-cost assumptions. The connected service retrieves available Maharashtra APMC price observations, estimates the transport cost to candidate markets, and returns a ranked comparison. The farmer sees evidence for a decision; FARMPik does not promise a buyer, a sale price or a guaranteed profit.",
            "The strongest, evidence-backed product proposition today is narrow and useful: <b>bring market price, distance and a farmer-specific transport assumption into one mobile decision flow.</b> This is the right foundation for a broader farm-to-market product, but a full marketplace is a future stage that needs persistent accounts, verified participants, matching operations and transaction controls.",
        ],
        "table": (
            ("Item", "Project position"),
            ("Purpose", "Compare supported APMC choices using available market price and estimated transport cost."),
            ("Primary user", "Farmer in Maharashtra planning where to sell a crop lot."),
            ("Current delivery", "Flutter mobile app + FastAPI/Python service + external data and routing providers."),
            ("Commercial stage", "Prototype / pilot-ready concept; demand, costs and willingness to pay still need validation."),
            ("Important boundary", "No shared user database, published listings, live buyer matching, orders or payments."),
        ),
        "callout": "A concise introduction: “FARMPik helps a farmer compare nearby markets after an estimate of the journey cost—not just compare headline prices.”",
    },
    {
        "number": "02",
        "title": "The problem and the opportunity",
        "paragraphs": [
            "A market can show a higher modal price and still be a poor destination if the extra journey cost consumes the price advantage. Farmers may have to check market information separately from routes, ask for local estimates and repeat calculations for each possible destination. The resulting comparison can be slow, inconsistent or based on incomplete information.",
            "FARMPik tackles this specific decision friction. It joins available commodity market data with a farm location, sale quantity and the farmer’s own vehicle-cost inputs, then makes the trade-off visible. The opportunity is to improve the quality and convenience of an existing decision—not to claim the app removes traders, guarantees higher income or replaces the farmer’s local knowledge.",
            "The wider concept is a sequence, not a feature claim: first help a farmer decide where a sale may make sense; then, if users and partners validate the need, help prepare a lot, connect interested buyers, coordinate transport and record delivery. Each later step adds operational and trust obligations.",
        ],
        "diagram": "workflow",
        "diagram_caption": "Current farmer journey through the live market-comparison flow.",
        "bullets": [
            "Farmer value hypothesis: less manual comparison and a clearer estimate of the transport trade-off.",
            "Buyer value hypothesis: a future structured lot with crop, quantity, location and availability details.",
            "FPO value hypothesis: a future way to aggregate member lots and coordinate a market/logistics decision.",
            "Transport value hypothesis: a future, better-specified load request with route and timing context.",
        ],
    },
    {
        "number": "03",
        "title": "What works today—and what does not",
        "paragraphs": [
            "The current working slice starts in the Flutter app. The farmer selects a crop and quantity, chooses GPS or a manually entered location, selects a vehicle and ownership type, and supplies mileage/fuel or a rental rate. The app checks market coverage, sends the comparison request to the API, and displays the returned market options and estimated values.",
            "The market backend uses a bundled Maharashtra APMC-location workbook and MSAMB price data. It computes candidate market comparisons and asks OSRM for backend road-distance estimates where available. If route distance is unavailable, the calculation may use an aerial-distance approximation; that must be treated as lower-confidence. The separate route screen can request up to three Valhalla alternatives, decode geometry and directions, and estimate fuel cost for the selected route. Valhalla must be configured; the app correctly reports when it is not.",
        ],
        "table": (
            ("Capability", "Status", "What a presenter should say"),
            ("Market comparison", "Connected", "Uses returned MSAMB observations and supported APMC data; availability depends on the source."),
            ("Transport estimate", "Connected estimate", "Based on entered mileage/rent, fuel assumptions and distance; not a complete cost of sale."),
            ("Map and route", "Partly configuration-dependent", "Map/markers are separate from routing; interactive Valhalla routing needs an endpoint."),
            ("Profile / listing forms", "UI prototype", "Forms do not publish or persist a profile or lot."),
            ("Buyer / transporter / FPO matching", "Not connected", "No live matching service or shared records exist."),
            ("Orders / payments / trip tracking", "Not implemented", "Do not demonstrate these as completed capabilities."),
        ),
        "callout": "Use the status distinction in every demo: working feature, local preview, or proposed future service.",
    },
    {
        "number": "04",
        "title": "A farmer’s workflow and the estimate",
        "paragraphs": [
            "1) Select crop and sale quantity. 2) Set the farm location using the device or manual coordinates; the initial Pune point is sample data until replaced. 3) Choose tractor, pickup, tempo or truck and own/rent. 4) Enter mileage and fuel assumptions for an owned vehicle, or a rental rate per kilometre. 5) Request a comparison. 6) Review returned APMC prices, date/history where available, distance and estimated cost range. 7) Open a market map or route when the route service is configured, then independently verify price, road and local conditions before dispatch.",
            "The comparison’s core arithmetic is intentionally simple: estimated gross sale = modal price per quintal × quantity in quintals. For an owned vehicle, estimated fuel cost per kilometre = configured fuel price per litre ÷ entered mileage. For a rented vehicle, the entered rental rate per kilometre is used. The market ranking subtracts an estimated round-trip transport cost and uses a distance-confidence range.",
        ],
        "table": (
            ("Illustrative arithmetic only", "Amount"),
            ("Example price and quantity (assumed, not a live quote)", "₹2,500/quintal × 10 quintals = ₹25,000 gross"),
            ("Assumed diesel / mileage", "₹95/L ÷ 5 km/L = ₹19/km"),
            ("Assumed one-way road distance", "40 km; round trip = 80 km"),
            ("Simple transport estimate before location margin", "80 km × ₹19/km = ₹1,520"),
            ("Indicative amount after this transport estimate", "₹25,000 − ₹1,520 = ₹23,480"),
        ),
        "callout": "This is not accounting profit. It excludes production, commission, market fees, loading, packaging, labour, spoilage, taxes and other costs. Example inputs are illustrative, not market data.",
    },
    {
        "number": "05",
        "title": "Target people, roles and workflows",
        "paragraphs": [
            "The first design partner should be the person who makes or supports the market-destination decision. Keep other roles in the product story, but describe their readiness honestly. Role-based screens and a multi-sided marketplace are not the same thing as a working service.",
        ],
        "table": (
            ("Role / target", "Workflow now", "Potential workflow after validation"),
            ("Farmer — primary", "Choose crop/quantity, set location, enter vehicle costs, compare returned markets, inspect route.", "Prepare a verified lot, record handling/storage needs, receive relevant buyer interest, agree terms and coordinate delivery."),
            ("Buyer — secondary", "Local profile and sourcing-preference preview; a requirement preview is not published.", "Create a procurement requirement, review suitable verified lots, request information and make an offer."),
            ("Transport provider", "No transporter role or live provider directory; requests, vehicle details and quotes are local UI entries.", "Verify provider/vehicle, define area and capacity, quote on a load, accept booking and update delivery."),
            ("FPO / cooperative", "Farmer can mark association yes/no; role option is disabled and no member/aggregation records persist.", "Obtain member consent, aggregate and grade lots, coordinate shared storage/transport, compare destinations."),
            ("Storage / warehouse operator", "No operator role, facility directory, capacity availability or storage booking.", "Publish verified capacity, commodity/condition limits, rates, intake/outturn and lot custody events."),
            ("Market / data steward", "APMC reference workbook and external MSAMB source support comparisons.", "Validate mappings, freshness, corrections and source-health procedures."),
            ("Admin / support", "No operations console or support workflow.", "Manage access, listings, reports, support, audit events and service-quality escalation."),
        ),
        "callout": "Buyer, transporter, FPO and administrator workflows are future product requirements—not current live features.",
    },
    {
        "number": "06",
        "title": "Technology stack and why it is used",
        "paragraphs": [
            "The stack separates the mobile experience from the market calculation and from external market/map services. This supports an iterative pilot: the team can improve the Flutter screens without placing all business logic in the handset, and can evolve source adapters on the API side. It also creates dependencies on network connectivity, external provider availability and correct source mapping.",
        ],
        "diagram": "architecture",
        "diagram_caption": "Current logical architecture. It has no application database or account service.",
        "table": (
            ("Technology", "Purpose in FARMPik"),
            ("Flutter + Dart", "Cross-platform mobile UI, input flow, result views and typed client models."),
            ("FastAPI + Python", "REST endpoints, request validation and orchestration of comparison calculations."),
            ("Pandas + OpenPyXL", "Market result processing and reading the bundled APMC location workbook."),
            ("Requests + BeautifulSoup", "HTTP retrieval and parsing of MSAMB price pages."),
            ("MSAMB + APMC workbook", "External price observations and local APMC code/location reference."),
            ("OSRM", "Backend market-distance/road route estimates; an approximate fallback is possible."),
            ("MapLibre + OpenFreeMap / OSM data", "Map display, markers and geographic context; attribution is required."),
            ("Valhalla (optional endpoint)", "Separate driving alternatives, route geometry and maneuver instructions."),
            ("Geolocator / Render", "Device location where permission is granted; hosted Python API service."),
            ("In-process caches", "Short-lived per-process price/travel caching; not persistent or shared between instances."),
        ),
    },
    {
        "number": "07",
        "title": "Feasibility: what is feasible now",
        "paragraphs": [
            "Technical feasibility is strong for the bounded comparison use case: the mobile form, API, market-price integration, APMC reference data, cost calculation, result presentation and route-service client exist. The focused routing test file exercises route alternatives, URL normalization, geometry decoding, invalid/unconfigured responses, vehicle fuel-cost calculation and route selection; all six tests passed during preparation of this brief. This is evidence of component behavior, not proof of production uptime or the accuracy of every external data record.",
            "Operational feasibility is conditional. Farmers need understandable units, local-language usability, network support, trusted dates and a way to challenge inaccurate data. Economic feasibility is favorable for an academic proof-of-concept because the core stack is open source and the current service is small; production introduces dependable hosting, monitoring, storage, support, verification, security and partner costs. Commercial viability is not established until users and payers are tested.",
            "Legal and compliance feasibility requires review before launch: provider terms and attribution, privacy and precise farm-location handling, user consent, marketplace responsibilities, consumer/trade requirements and payment obligations if payments are ever introduced. This brief is product planning, not legal advice.",
        ],
        "table": (
            ("Dimension", "Preliminary view", "Gate before expansion"),
            ("Technical — market comparison", "Feasible / implemented", "Validate calculations, price mapping, source health and device experience."),
            ("Technical — full marketplace", "Possible, not built", "Authentication, database, listing lifecycle, matching, moderation and audit."),
            ("Economic", "Low-cost prototype; production cost unknown", "Cost a pilot, provider use, support and cloud operations."),
            ("Operational", "Conditional", "Co-design with farmers/FPOs; train and support participants."),
            ("Commercial viability", "Unproven", "Measure repeated use, buyer response, payer and willingness to pay."),
            ("Legal / privacy", "Requires review", "Data terms, consent, retention, access and transaction obligations."),
        ),
    },
    {
        "number": "08",
        "title": "Scalability: from one district to a service",
        "paragraphs": [
            "The app/API split gives a reasonable starting point for regional expansion. The comparison endpoint is request/response and calculations are delegated away from the async event loop; route calls are bounded in parallel in the API. A single stateless API can be replicated, but the current price and travel caches are process-local. Replicas would duplicate cache entries, and all instances would still depend on upstream MSAMB and routing providers.",
            "Growth should be staged by geography and crop rather than by a broad national claim. Each new region needs verified APMC coordinates, crop/commodity mappings, coverage tests and a dependable price source. Before meaningful user scale, add monitoring, quotas, timeouts, retry/backoff policies, provider-health dashboards, shared caching with freshness labels, deployment separation and a documented incident process.",
            "Before profiles, photos or orders become real, add a managed database, migrations, secure object storage, backups, role/ownership enforcement, privacy controls and data retention/deletion. Marketplace scalability is also operational: enough verified farmers, buyers and transport capacity must exist in the same geography for matching to feel useful.",
        ],
        "table": (
            ("Scale layer", "Current constraint", "Scale-ready direction"),
            ("Geography/data", "Maharashtra APMC workbook and current source mappings.", "Add verified region adapters and data-quality ownership."),
            ("API/runtime", "Render service may sleep on free tier; external latency dominates.", "Reliable hosting, health/latency monitoring, horizontal capacity."),
            ("Cache/provider", "Per-process TTL cache; upstream availability and limits.", "Shared cache, quotas, backoff, approved access and stale-data policy."),
            ("Accounts/data", "No persistent app database or user identity.", "Managed relational DB, secure media, backup, access and deletion."),
            ("Marketplace", "No live supply-demand matching or service operations.", "Pilot by cluster, validate liquidity, support and dispute handling."),
        ),
    },
    {
        "number": "09",
        "title": "Business opportunities and business-model options",
        "paragraphs": [
            "The most credible first opportunity is a sponsored, measured pilot with a farmer organisation or FPO in a limited crop/market cluster. It tests decision value before the team takes on the cost and risk of operating a transaction marketplace. FARMPik could initially be a farmer-facing comparison tool supported by an institutional partner, with optional workflow modules built only when participant feedback justifies them.",
            "Potential longer-term models should be tested separately. They are hypotheses, not current revenue streams or signed partnerships:",
        ],
        "table": (
            ("Opportunity", "Possible payer / partner", "Value proposition and condition"),
            ("FPO / cooperative decision-support subscription", "FPO, cooperative, NGO or program sponsor", "Member lot and destination workflow; requires persistence, training and verified data."),
            ("Buyer procurement workspace", "Wholesaler, processor, retailer or institutional buyer", "Structured sourcing requirements and verified lot discovery; needs real supplier liquidity."),
            ("Logistics coordination tools", "Transport network, fleet operator or service partner", "Better-specified load and quote coordination; requires provider onboarding and service quality."),
            ("Storage capacity / booking service", "Warehouse, packhouse, cold-store or FPO partner", "Verified availability and lot handling; requires facility inspection, conditions, rates and custody records."),
            ("Sponsored farmer access", "CSR, development program, public or private sponsor", "Low/no farmer fee during pilot; requires transparent outcomes and support funding."),
            ("Optional transaction service fee", "Buyer or mutually agreed participants", "Only after real matching, delivery and dispute controls; disclose fee before acceptance."),
        ),
        "callout": "Avoid relying on farmer commissions, sale-price claims or data resale until user benefit, consent, legal basis and commercial economics are demonstrated.",
    },
    {
        "number": "10",
        "title": "Who to approach and how to enter the market",
        "paragraphs": [
            "FARMPik is most likely to validate through a local ecosystem rather than a broad app-store launch. A small cluster creates a chance to check source coverage, speak with users and coordinate enough supply, demand and transport to learn something measurable.",
        ],
        "table": (
            ("Target body", "Why engage", "Practical first engagement"),
            ("Farmers / farmer groups", "Validate decision pain, language, inputs and trust.", "Short interviews and usability sessions; opt-in demonstration with sample data."),
            ("FPOs / cooperatives", "Aggregate participants and coordinate a regional pilot.", "Choose one crop/market cluster; appoint a data and field contact."),
            ("Buyers / processors / traders", "Test whether structured lots and sourcing requirements save time.", "Interview procurement teams; obtain non-binding workflow feedback."),
            ("Transporters / fleet operators", "Check cost assumptions, capacity and quote workflow.", "Compare app estimates with consented actual journeys and quotes."),
            ("APMC / MSAMB / agriculture institutions", "Data definitions, source freshness and coverage validation.", "Request clarification/permission; do not imply an existing partnership."),
            ("Universities / NGOs / incubators / CSR", "Research, field access, evaluation and pilot sponsorship.", "Propose a limited, measurable pilot with an explicit data-protection plan."),
        ),
        "callout": "No partnership is claimed in this document. Approach each body to validate interest, permission and operating responsibilities.",
    },
    {
        "number": "11",
        "title": "Benefits, outcomes and impact measurement",
        "paragraphs": [
            "Potential benefits to people are hypotheses to test. Farmers may spend less time comparing markets and better understand transport trade-offs. FPOs may structure aggregation discussions. Buyers may receive clearer lot information in a future service. Transporters may see better-defined loads. Public or research partners may benefit from a transparent, consent-based pilot evaluation. None of these outcomes has been proven by the current software alone.",
            "Measure the decision-support tool first, not an unsupported promise of income uplift. Collect the minimum data needed and report sample size, geography, crop, provider freshness and missing observations. If a transaction pilot is later run, compare realized proceeds after all costs and deductions against an appropriate baseline; do not equate modal market price with the price received by a farmer.",
        ],
        "table": (
            ("Metric", "What it tests"),
            ("Live-price coverage by crop/market/date", "Whether the underlying data is useful and current enough."),
            ("Comparison completion and repeat use", "Whether farmers can complete and return to the workflow."),
            ("Estimate vs actual journey cost", "Whether the vehicle/distance model is credible."),
            ("Time to decision / reported usefulness", "Whether the tool reduces effort or improves clarity."),
            ("Future buyer response and completed delivery", "Whether a marketplace has real liquidity and operational value."),
            ("Net realized return after all deductions", "Whether a later pilot creates measurable economic benefit."),
            ("Support incidents, errors and opt-outs", "Whether the product is trustworthy and manageable."),
        ),
    },
    {
        "number": "12",
        "title": "Risks and responsible mitigations",
        "paragraphs": [
            "A responsible product story acknowledges that a wrong or stale price and an overconfident cost estimate can affect a farmer’s money. Explain data dates, route uncertainty and excluded costs. Allow the user to verify independently, and do not automatically dispatch produce or represent the result as a guaranteed offer.",
        ],
        "table": (
            ("Risk", "Potential effect", "Practical mitigation"),
            ("Price parsing, mapping or freshness error", "Misleading market comparison.", "Show source/date, test mappings, monitor failures and fail visibly."),
            ("Distance fallback misunderstood as a road route", "Under/over-estimated travel cost.", "Label approximation and confidence; let user verify a route."),
            ("Fuel/mileage/rent assumptions are inaccurate", "Cost estimate differs from real trip.", "Expose assumptions; compare against observed trip records in a pilot."),
            ("Prototype screen mistaken for a live listing", "Trust and expectation harm.", "Label preview clearly; do not show success-shaped publish/order states."),
            ("Precise farm location or identity exposure", "Privacy or safety harm.", "Collect minimally, obtain consent, limit access and allow deletion."),
            ("External provider outage or limits", "Slow/empty comparison.", "Timeouts, health monitoring, quota/backoff and clear recovery."),
            ("Marketplace has too few active participants", "No buyer/transport match.", "Pilot one cluster, secure participation, measure liquidity before expansion."),
        ),
    },
    {
        "number": "13",
        "title": "A staged roadmap and pilot decision",
        "paragraphs": [
            "Phase A — prove the comparison (0–3 months): validate crop/APMC mappings and price dates with domain reviewers; test cost calculations against hand-worked cases; improve input/error comprehension; define an approved pilot cohort and privacy notice. Confirm hosting and external-service constraints.",
            "Phase B — run a bounded field pilot (3–6 months): work with one farmer group/FPO and a limited crop/market set. Train participants, collect opt-in feedback, compare estimates with actual routes and costs, and report missing prices, latency and user outcomes. Keep transactions outside the app unless a separately governed service is ready.",
            "Phase C — test persistence and a second role (6–12 months, only if Phase B passes): add secure accounts and database; validate a buyer requirement/lot workflow with real participants; add moderation, support and audit trails. Do not add payments or transport dispatch until obligations, provider reliability, dispute handling and regulatory review are ready.",
        ],
        "table": (
            ("Go / no-go question", "Evidence to require"),
            ("Is the comparison data trustworthy?", "Coverage/freshness, verified mappings, error rates and clear source attribution."),
            ("Does the estimate help a real decision?", "User studies and estimate-vs-actual transport evidence."),
            ("Can the pilot operate safely?", "Consent, support owner, escalation path and privacy controls."),
            ("Is there a sustainable payer?", "Partner commitment or tested willingness-to-pay and delivery cost."),
            ("Is there local marketplace liquidity?", "Active farmers, buyers and transport options in the same cluster."),
        ),
    },
    {
        "number": "14",
        "title": "Supply-chain management: end-to-end model",
        "paragraphs": [
            "The complete FARMPik concept is a managed movement of produce and information from farm readiness to buyer acceptance and settlement. It connects a physical flow (produce, storage, vehicle, delivery) with an information flow (lot description, quality, buyer need, offer, order events and proof). A digital screen alone cannot guarantee this movement; each stage needs a responsible actor, verified data and a fallback when a participant or service fails.",
            "The live software currently supports market comparison and transport-cost decision support. Create Lot and Book Transport open user-interface workflows; the rest of the supply-chain tiles are information previews. The end-to-end model below is therefore the proposed system design, not an assertion that orders, storage bookings or settlement already run in the app.",
        ],
        "diagram": "supply_chain",
        "diagram_caption": "Proposed farm-to-buyer process. Digital transaction stages are future modules.",
        "table": (
            ("Stage", "Operational outcome", "Primary owner"),
            ("1. Prepare lot", "Crop, quantity, harvest/availability, grade, packaging and location recorded.", "Farmer"),
            ("2. Aggregate and verify", "Consented lots grouped, weighed, graded and assigned traceable IDs.", "FPO / collection centre"),
            ("3. Hold or dispatch", "Storage need and availability checked; handling and custody recorded.", "Farmer / warehouse / FPO"),
            ("4. Match demand", "Buyer requirement compared with crop, volume, grade, place and date.", "Buyer / marketplace operator"),
            ("5. Agree and move", "Offer accepted; vehicle, pickup, route and delivery window confirmed.", "Buyer, farmer and transporter"),
            ("6. Receive and settle", "Weight/quality checked, delivery evidenced, deductions reconciled, payment recorded.", "Buyer / FPO / finance partner"),
        ),
    },
    {
        "number": "15",
        "title": "Produce lots, quality and traceability",
        "paragraphs": [
            "A produce lot is the unit that links a farmer's harvest to aggregation, storage, buyer matching and delivery. A robust lot record should identify its owner and source farm; crop, variety and harvest/ready date; quantity with a standardized unit; grade and measurable quality attributes; packaging; location; handling/storage needs; photos or inspection evidence; and availability status. Every change in quantity, custody or quality should be recorded against the same lot identifier.",
            "The current Create Lot form already sketches useful fields: crop category, crop and variety, quantity/unit, lot or batch reference, ready-to-sell date, quality grade, size/calibre, packaging, notes on freshness/handling/storage, farm location, up to four photos and an optional video. It validates and reviews this information on the device. Its completion message explicitly says the listing service is not connected and the lot was not published or sent.",
            "For a future operational flow, use controlled vocabularies and units, record who asserted each value, time-stamp edits, and separate farmer-declared attributes from independently inspected attributes. Photos help communicate appearance but do not alone certify grade, food safety or weight.",
        ],
        "table": (
            ("Current UI evidence", "Required future record / control"),
            ("Crop, variety, quantity and unit", "Canonical crop/variety code, quantity history, unit conversion and weighed quantity."),
            ("Grade, size, packaging and notes", "Grade standard, inspection result, pack type and declaration/inspector provenance."),
            ("Lot number and ready date", "Unique immutable lot ID, harvest/availability/expiry dates and lifecycle history."),
            ("Farm location and media", "Consent, location precision rules, private media access and deletion controls."),
            ("Storage available: yes/no on farmer profile", "Facility identity, capacity, commodity/condition limits, availability and stock movements."),
        ),
        "callout": "The app's current profile only asks whether the farmer has storage access. It does not locate a warehouse, reserve space, monitor temperature or track inventory.",
    },
    {
        "number": "16",
        "title": "Storage, warehousing and post-harvest handling",
        "paragraphs": [
            "Storage is a supply-chain control point, not just a profile checkbox. A future module should help an FPO or farmer determine whether a lot can be held safely until pickup or sale, and whether the facility's capacity and conditions suit that commodity. Different crops and grades require different handling; FARMPik currently has no commodity-specific storage standards or sensor integration, so these must be supplied and reviewed by domain experts.",
            "A facility directory would need an operator identity, verified address and location, facility type (collection centre, dry warehouse, packhouse or cold store), commodity eligibility, usable capacity, current available capacity, intake/outturn hours, rates and minimum duration, handling services, operating conditions, safety/insurance declarations and contact/escalation details. A reservation must be confirmed by the operator; availability cannot be inferred from a static listing.",
            "At intake, record lot ID, received weight, packaging, time, condition, inspection exceptions and storage location. During holding, record stock moves and material condition checks. At release, record outgoing quantity, quality, recipient and transport handover. For perishable goods, FIFO/FEFO policies may be appropriate only when agreed with the operator and relevant crop practices; they are proposed controls, not current app behavior.",
        ],
        "table": (
            ("Storage workflow", "Minimum data / control"),
            ("Find a facility", "Location, facility type, commodity suitability, verified operator and distance."),
            ("Check and reserve", "Available capacity, dates, rate, service terms and operator confirmation."),
            ("Receive a lot", "Lot ID, inbound quantity, condition, timestamp, photo/inspection and custody."),
            ("Monitor and manage", "Stock balance, location/bin, condition observations, loss/damage and access log."),
            ("Release to transport", "Released quantity, destination, receiver, vehicle, seal/condition and handover proof."),
        ),
    },
    {
        "number": "17",
        "title": "FPO and cooperative operating model",
        "paragraphs": [
            "A Farmer Producer Organisation or cooperative can coordinate many small lots that are individually difficult to market or transport efficiently. In the proposed model, the FPO is an authorised service organiser, not the owner of every member's produce by default. Members should explicitly consent to aggregation, destination decisions, buyer disclosure and any service charge. Each member's quantity, quality, price allocation and payment reconciliation must remain traceable.",
            "A future FPO workflow could enrol and verify the organisation and authorised staff; invite members and capture consent; collect crop/harvest forecasts; group suitable lots; schedule collection; weigh, grade and package produce; decide whether to use a collection centre or storage; compare market options; publish an approved consolidated lot; solicit buyer offers; schedule a shared vehicle; record dispatch and delivery; and reconcile each member's proceeds and costs.",
            "The current app records a farmer's answer to “FPO / Cooperative association” as Yes/No in a local profile. The FPO/Cooperative role choice is disabled, and the FPO Services tile shows explanatory information rather than an organisation workspace. There is no member registry, aggregation ledger, FPO inventory, authorisation or settlement record in the backend.",
        ],
        "table": (
            ("FPO responsibility", "Information / safeguard"),
            ("Member coordination", "Verified member identity, consent scope, farm/lot ownership and authorised representatives."),
            ("Aggregation and grading", "Individual lot IDs, weighed quantities, grade evidence, sorting and consolidated lot traceability."),
            ("Storage and logistics", "Collection schedules, facility capacity, handling needs, vehicle capacity and shared route plan."),
            ("Buyer and price decision", "Offer terms, member approval rules, destination rationale and transparent fees/deductions."),
            ("Settlement and accountability", "Member-wise gross value, costs, deductions, payout status, receipt and audit trail."),
        ),
    },
    {
        "number": "18",
        "title": "Buyer sourcing and procurement workflow",
        "paragraphs": [
            "The buyer side should convert procurement intent into a structured requirement that can be compared with real lots. A buyer requirement should specify commodity/variety, required quantity and unit, grade/quality tolerance, packaging and handling conditions, delivery location, required-by window, inspection terms and contact/offer process. Matching needs more than crop name: quantity, grade, timing, location, storage condition and delivery cost all affect suitability.",
            "The current Buyer Profile flow collects business/organisation identity and buyer type, contact person, email and phone, optional GSTIN string, registered address and a procurement location, crops usually sourced and preferred Maharashtra districts. Its GSTIN check is format-only, not government verification. Buyer Requirement UI allows crop/category, quantity/unit, grade, delivery district/city, required-by date and an optional handling summary. The profile and requirement are local previews; the UI states the requirement has not been published.",
            "A future procurement workflow must verify buyer authority and contact details, publish a requirement with expiry and allowed visibility, rank eligible lots, disclose source and freshness, enable questions and offers, record counter-offers and acceptance, then create an order linked to the exact lot, delivery terms and responsible parties. Buyers should not receive precise farm/member data until the farmer or authorised FPO permits disclosure.",
        ],
        "table": (
            ("Buyer lifecycle step", "Future system behavior"),
            ("Onboard and verify", "Business/contact verification, role permissions, approved procurement locations."),
            ("Create requirement", "Commodity, variety, volume, grade, packaging, handling, destination and date window."),
            ("Discover and shortlist", "Match against available, consented lots; show distance, date, quality evidence and caveats."),
            ("Offer and negotiate", "Record amount, unit, deductions, delivery responsibility, expiry and revisions."),
            ("Confirm order", "Lock accepted terms, lot quantity, delivery plan, cancellation rules and status history."),
            ("Receive and inspect", "Record received weight, acceptance/quality variance, exceptions and dispute window."),
        ),
    },
    {
        "number": "19",
        "title": "Logistics, transport and delivery operations",
        "paragraphs": [
            "The current market-comparison calculator estimates transport expense from vehicle mileage/fuel or a rental rate and a round-trip distance estimate. That estimate helps compare destinations; it is not a transporter quote, booking or dispatch instruction. The separate route UI can request Valhalla driving alternatives when configured. The transport-management screen is a local prototype.",
            "In that prototype, a farmer can create a request containing crop, load quantity/unit, pickup and delivery place, and pickup date; add a vehicle type, registration number, capacity/unit and optional RC/insurance references; and enter a provider name, quoted price and optional phone. These entries stay in screen memory. The app does not broadcast the request, verify documents, load provider rates or track a trip. A quote is manually entered; phone/WhatsApp actions open an external app. The trips panel currently shows no active trips.",
            "A real logistics service needs capacity-aware matching, vehicle and operator verification, service area, availability calendar, commodity-specific vehicle suitability, rate basis, loading/unloading responsibilities, toll/other charge disclosure, pickup slot, route, driver contact and cancellation terms. Once accepted, record pickup proof, custody changes, in-transit exceptions, delivery proof, delivered weight/condition and recipient acceptance. GPS tracking requires driver consent, device support, retention rules and a clear off switch.",
        ],
        "table": (
            ("Transport status", "Minimum event to record"),
            ("Request drafted / published", "Load, unit, origin, destination, pickup window, handling and request owner."),
            ("Quote received / accepted", "Provider, vehicle, total and rate basis, inclusions, expiry and acceptance."),
            ("Vehicle assigned / pickup", "Verified vehicle/capacity, driver, arrival, loaded weight, time and handover proof."),
            ("In transit", "Optional consented location, event timestamps, delay/damage exceptions and escalation."),
            ("Delivered / closed", "Received quantity, condition, proof of delivery, acceptance/dispute and final transport charge."),
        ),
    },
    {
        "number": "20",
        "title": "Order lifecycle, payments and settlement",
        "paragraphs": [
            "Orders and payments are not live FARMPik capabilities. The Supply Chain screen has cards for Track Orders and Payments & Settlement; those cards display explanatory content. The transport trips area has an empty state. There is no order database, payment gateway, payout integration, escrow, receipt ledger or dispute workflow.",
            "If implemented later, an order should link a buyer, one or more farmer-owned lots, any FPO aggregation record, accepted offer, storage reservation (if used), transporter booking, delivery evidence and settlement. A controlled lifecycle could be: draft; offered; accepted; storage/collection arranged; pickup scheduled; dispatched; in transit; delivered pending inspection; accepted or disputed; settlement due; settled; closed. Expired and cancelled paths need explicit reasons and reversal of reserved quantities.",
            "Settlement should reconcile the agreed gross value with recorded accepted weight, quality adjustments, agreed commission/service fees, storage and handling, transport responsibility, lawful deductions and the net payable. Each deduction must be disclosed and attributable to an authorised party. Payment handling should use an appropriately reviewed provider; do not store card/bank credentials in the app. A receipt and correction/dispute process are essential.",
        ],
        "table": (
            ("Settlement record", "Why it matters"),
            ("Accepted quantity and agreed unit price", "Reproducible gross amount and reconciliation against delivery."),
            ("Quality/weight adjustment", "Evidence, party approving it, calculation and dispute window."),
            ("Transport / storage / service charges", "Agreed basis, provider, invoice or receipt and responsible payer."),
            ("Deductions and net payable", "Itemised, consented/contracted, auditable calculation."),
            ("Payment state and receipt", "Initiated, pending, paid, failed, reversed or disputed with timestamp and reference."),
        ),
        "callout": "This lifecycle is a proposed design only. FARMPik currently does not create an order or move money.",
    },
    {
        "number": "21",
        "title": "Roles, records and system responsibilities",
        "paragraphs": [
            "A supply-chain platform needs a controlled record model so that an event has an owner, an accountable actor and an evidence trail. The following entities are design concepts for a future database. They are not existing SQL tables: the current backend has no persistent application database, and profile, listing and logistics objects are not stored across users or devices.",
        ],
        "table": (
            ("Proposed record", "Links / responsibility", "Important controls"),
            ("User / Organisation / Membership", "Farmer, buyer, FPO, transporter, facility operator or support admin.", "Verified identity, role, consent, organisation authority and least privilege."),
            ("Farm / ProduceLot / LotEvent", "Owner farm, crop, harvest, quantity, quality, media, status and custody.", "Farmer ownership, unit history, disclosure permission and immutable event history."),
            ("BuyerRequirement / Offer", "Buyer need linked to matching lots and revisions.", "Expiry, visibility, negotiation history and explicit acceptance."),
            ("StorageFacility / Reservation / StockMovement", "Facility capacity and a lot's inbound, stored and released quantity.", "Verified suitability, availability confirmation, condition and custody records."),
            ("TransportRequest / Vehicle / TripEvent", "Accepted order/load linked to a carrier and delivery evidence.", "Capacity, document review, price basis, consented tracking and proof of delivery."),
            ("Order / Inspection / Settlement", "Accepted commercial terms, receipt, adjustments and payment record.", "Audit, dispute/correction path, itemised charges and transaction permissions."),
        ),
    },
    {
        "number": "22",
        "title": "Operational requirements for the complete supply chain",
        "paragraphs": [
            "The product becomes operational only when participant responsibilities and service levels exist behind the interfaces. A listing must have a freshness/expiry rule and an owner. Storage availability must be confirmed by a facility operator. A transport quote must specify what is included. An order needs a named support path for quality disputes, shortages, late delivery and cancellation. A payment status must come from a trusted payment/reconciliation source, not a local success message.",
            "Before pilot launch, define which organisation verifies buyers, transporters and storage facilities; who approves grade/weight evidence; who sees exact farm location; who pays for inspection, storage and transport; how the FPO obtains member consent; how long identity/location/media records are retained; how inaccurate price records are corrected; and which party handles complaints. These are product requirements and governance decisions, not merely additional screens.",
        ],
        "table": (
            ("Control area", "Minimum operating rule"),
            ("Data quality", "Identify source, observation time, mapping owner, correction route and stale-data behavior."),
            ("Participant verification", "Document what is checked, by whom, evidence expiry and suspension path."),
            ("Consent and disclosure", "Purpose-specific consent; default to minimal location and identity disclosure."),
            ("Quality and quantity", "Agree grade/weight method, inspection evidence, tolerances and dispute process before order."),
            ("Facility and vehicle readiness", "Verify capacity, suitability, availability, rates and responsibilities before booking."),
            ("Support and incidents", "Contact owner, response target, cancellation/refund handling and escalation log."),
        ),
        "callout": "Do not launch a live storage, buyer-matching or delivery promise until its service owner and exception handling are defined.",
    },
    {
        "number": "23",
        "title": "Evidence notes and terms",
        "paragraphs": [
            "This document describes the FARMPik repository as reviewed on 8 December 2026. A feature is called current only when a connected app/API path or implemented local workflow is evidenced. Local previews are identified as such; planned supply-chain modules are conceptual requirements. The proposed workflows should be validated with farmers, FPOs, buyers, transport providers and storage operators before implementation.",
            "Useful technical sources: Flutter documentation (docs.flutter.dev); FastAPI documentation (fastapi.tiangolo.com); Maharashtra State Agricultural Marketing Board (msamb.com); OSRM API documentation (project-osrm.org/docs); MapLibre documentation (maplibre.org); Valhalla documentation (valhalla.github.io/valhalla); OpenStreetMap attribution policy (openstreetmap.org/copyright). Verify provider access, terms, freshness and data permissions for each deployment.",
        ],
        "table": (
            ("Term", "Meaning in this document"),
            ("APMC", "Agricultural Produce Market Committee / market location used in the comparison."),
            ("FPO", "Farmer Producer Organisation; a potential member-coordination and aggregation actor."),
            ("Modal price", "Reported market price observation; it is not a binding buyer offer."),
            ("Indicative return", "Sale value less estimated transport cost only; it excludes other costs."),
            ("Lot", "Traceable quantity of produce from a stated source, with defined crop, grade and availability."),
            ("Commercial viability", "Evidence that adoption and a payer can support delivery and operations sustainably."),
        ),
        "callout": "Storage booking, FPO aggregation, buyer matching, orders, trip tracking, settlement and payments are proposed future services unless explicitly described as a local UI preview.",
    },
]


class BriefDoc(BaseDocTemplate):
    def __init__(self, filename: str):
        super().__init__(
            filename,
            pagesize=A4,
            leftMargin=20 * mm,
            rightMargin=20 * mm,
            topMargin=21 * mm,
            bottomMargin=23 * mm,
            title="FARMPik Project Overview and Supply-Chain Management",
            author="FARMPik Project Team",
        )
        frame = Frame(
            self.leftMargin,
            self.bottomMargin,
            self.width,
            self.height,
            id="brief",
            leftPadding=0,
            rightPadding=0,
            topPadding=0,
            bottomPadding=0,
        )
        self.addPageTemplates([
            PageTemplate(id="brief", frames=[frame], onPage=self._draw_page),
        ])

    def _draw_page(self, canvas, doc):
        if doc.page == 1:
            return
        canvas.saveState()
        canvas.setStrokeColor(PALE_GREEN)
        canvas.setLineWidth(0.7)
        canvas.line(self.leftMargin, A4[1] - 13 * mm, A4[0] - self.rightMargin, A4[1] - 13 * mm)
        canvas.setFillColor(MID_GREY)
        canvas.setFont(FONT, 8.5)
        canvas.drawString(self.leftMargin, 12 * mm, "FARMPik  |  Detailed Project Information")
        canvas.drawRightString(A4[0] - self.rightMargin, 12 * mm, str(doc.page - 1))
        canvas.restoreState()


def build_cover(story):
    story.append(Spacer(1, 27 * mm))
    story.append(para("PROJECT OVERVIEW  •  PRODUCT, TECHNOLOGY &amp; SUPPLY CHAIN", "cover_kicker"))
    story.append(Spacer(1, 10 * mm))
    story.append(para("FARMPik", "cover_title"))
    story.append(para(
        "Agricultural Market Comparison<br/>and Farm-to-Market Decision Support",
        "cover_subtitle",
    ))
    story.append(Spacer(1, 7 * mm))
    story.append(para(
        "Detailed information about the current application, intended supply-chain model, "
        "roles, technology, feasibility, scalability and business potential.",
        "cover_small",
    ))
    story.append(Spacer(1, 24 * mm))
    story.append(grid((
        ("CURRENT PRODUCT", "FUTURE OPPORTUNITY"),
        ("Mobile comparison of available Maharashtra APMC prices with estimated transport cost.", "A verified, partner-led workflow for produce discovery and logistics—only after pilot validation."),
    ), [CONTENT_WIDTH / 2, CONTENT_WIDTH / 2]))
    story.append(Spacer(1, 28 * mm))
    story.append(para("Current implementation and proposed system are distinguished throughout", "cover_small"))
    story.append(Spacer(1, 3 * mm))
    story.append(para("Evidence-based scope • No assumed partnerships • No guaranteed income claims", "cover_small"))
    story.append(Spacer(1, 3 * mm))
    story.append(para("Prepared 8 December 2026", "cover_small"))
    story.append(PageBreak())


def add_page(story, page):
    story.append(para("FARMPik  /  PROJECT INFORMATION", "eyebrow"))
    story.append(para(f"{page['number']}  {page['title']}", "page_title"))
    if page.get("subtitle"):
        story.append(para(page["subtitle"], "section"))
    for text in page.get("paragraphs", ()):
        story.append(para(text))
    if page.get("diagram") == "supply_chain":
        story.append(SupplyChainDiagram(CONTENT_WIDTH))
        story.append(para(page.get("diagram_caption", ""), "caption"))
    elif page.get("diagram"):
        story.append(Diagram(page["diagram"], width=CONTENT_WIDTH, height=178))
        story.append(para(page.get("diagram_caption", ""), "caption"))
    if page.get("section"):
        story.append(para(page["section"], "section"))
    if page.get("bullets"):
        story.extend(bullets(page["bullets"]))
    if page.get("table"):
        table_widths = [CONTENT_WIDTH / len(page["table"][0])] * len(page["table"][0])
        story.append(KeepTogether([
            grid(page["table"], table_widths),
            Spacer(1, 8),
        ]))
    if page.get("callout"):
        story.append(Spacer(1, 5))
        callout = Table([[para(page["callout"], "callout")]], colWidths=[CONTENT_WIDTH])
        callout.setStyle(TableStyle([
            ("BACKGROUND", (0, 0), (-1, -1), PALE_GREEN),
            ("BOX", (0, 0), (-1, -1), 0.6, GREEN),
            ("LEFTPADDING", (0, 0), (-1, -1), 9),
            ("RIGHTPADDING", (0, 0), (-1, -1), 9),
            ("TOPPADDING", (0, 0), (-1, -1), 7),
            ("BOTTOMPADDING", (0, 0), (-1, -1), 7),
        ]))
        story.append(callout)


def build():
    story = []
    build_cover(story)
    for index, page in enumerate(PAGES):
        if index:
            story.append(PageBreak())
        add_page(story, page)
    doc = BriefDoc(str(OUTPUT))
    doc.build(story)
    print(f"Created {OUTPUT}")


if __name__ == "__main__":
    build()
