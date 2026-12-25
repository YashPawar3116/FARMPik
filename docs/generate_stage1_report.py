from __future__ import annotations

from dataclasses import dataclass
import os
from pathlib import Path
from xml.sax.saxutils import escape

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_JUSTIFY, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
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
from reportlab.platypus.tableofcontents import TableOfContents


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "docs" / "FARMPik_BE_Stage_I_Project_Report.pdf"
FOOTER = "MESWCOE, Department of Computer Engineering 2025-26"
GREEN = colors.HexColor("#205C43")
PALE_GREEN = colors.HexColor("#EAF2EC")
INK = colors.HexColor("#202020")
MID_GREY = colors.HexColor("#666666")
LINE = colors.HexColor("#818181")
CURRENT_BODY_START_PAGE: int | None = None


def register_report_fonts() -> tuple[str, str, str]:
    windows_fonts = Path(os.environ.get("WINDIR", "C:/Windows")) / "Fonts"
    font_files = {
        "ReportSerif": windows_fonts / "times.ttf",
        "ReportSerif-Bold": windows_fonts / "timesbd.ttf",
        "ReportSerif-Italic": windows_fonts / "timesi.ttf",
        "ReportSerif-BoldItalic": windows_fonts / "timesbi.ttf",
    }
    if all(path.is_file() for path in font_files.values()):
        for name, path in font_files.items():
            pdfmetrics.registerFont(TTFont(name, str(path)))
        pdfmetrics.registerFontFamily(
            "ReportSerif",
            normal="ReportSerif",
            bold="ReportSerif-Bold",
            italic="ReportSerif-Italic",
            boldItalic="ReportSerif-BoldItalic",
        )
        return "ReportSerif", "ReportSerif-Bold", "ReportSerif-Italic"
    return "Times-Roman", "Times-Bold", "Times-Italic"


FONT, FONT_BOLD, FONT_ITALIC = register_report_fonts()


@dataclass(frozen=True)
class SectionPage:
    section: str
    title: str
    paragraphs: tuple[str, ...] = ()
    bullets: tuple[str, ...] = ()
    table: tuple[tuple[str, ...], ...] = ()
    diagram: str | None = None


class Diagram(Flowable):
    def __init__(self, kind: str, width: float = 425, height: float = 205):
        super().__init__()
        self.kind = kind
        self.width = width
        self.height = height

    def wrap(self, avail_width: float, avail_height: float) -> tuple[float, float]:
        self.width = min(avail_width, 425)
        return self.width, self.height

    def draw(self) -> None:
        c = self.canv
        c.saveState()
        c.setStrokeColor(LINE)
        c.setFillColor(colors.white)
        c.setLineWidth(0.8)
        w, h = self.width, self.height

        def box(x: float, y: float, bw: float, bh: float, text: str, bold=False):
            c.setFillColor(PALE_GREEN if bold else colors.white)
            c.roundRect(x, y, bw, bh, 5, fill=1, stroke=1)
            c.setFillColor(INK)
            c.setFont(FONT_BOLD if bold else FONT, 9)
            lines = text.split("\n")
            line_h = 11
            start_y = y + (bh + (len(lines) - 1) * line_h) / 2 - 3
            for idx, line in enumerate(lines):
                c.drawCentredString(x + bw / 2, start_y - idx * line_h, line)

        def arrow(x1: float, y1: float, x2: float, y2: float, label: str = ""):
            c.setStrokeColor(MID_GREY)
            c.setFillColor(MID_GREY)
            c.line(x1, y1, x2, y2)
            angle = __import__("math").atan2(y2 - y1, x2 - x1)
            size = 5
            left = (x2 - size * __import__("math").cos(angle - 0.45),
                    y2 - size * __import__("math").sin(angle - 0.45))
            right = (x2 - size * __import__("math").cos(angle + 0.45),
                     y2 - size * __import__("math").sin(angle + 0.45))
            path = c.beginPath()
            path.moveTo(x2, y2)
            path.lineTo(*left)
            path.lineTo(*right)
            path.close()
            c.drawPath(path, fill=1, stroke=0)
            if label:
                c.setFont(FONT_ITALIC, 8)
                c.drawCentredString((x1 + x2) / 2, (y1 + y2) / 2 + 5, label)

        if self.kind == "architecture":
            box(8, 126, 112, 50, "Farmer / user", True)
            box(153, 126, 130, 50, "Flutter app\nDart · REST client", True)
            box(317, 126, 100, 50, "FastAPI\nPython", True)
            arrow(120, 151, 153, 151, "inputs")
            arrow(283, 151, 317, 151, "HTTPS / JSON")
            box(90, 37, 115, 48, "MSAMB prices\nAPMC Excel", False)
            box(226, 37, 115, 48, "OSRM estimates\nValhalla routes", False)
            arrow(355, 126, 205, 85, "prices / locations")
            arrow(355, 126, 341, 85, "route services")
            c.setFont(FONT_ITALIC, 8)
            c.drawCentredString(w / 2, 15, "No shared application database or account service is connected.")
        elif self.kind == "workflow":
            labels = ["Select crop,\nquantity", "Set farm\nlocation", "Enter vehicle\nand cost", "Request live\ncomparison", "Review market,\nprice and cost", "Open route /\nmake decision"]
            bw, gap, y = 60, 9, 100
            start = (w - (len(labels) * bw + (len(labels) - 1) * gap)) / 2
            for i, label in enumerate(labels):
                x = start + i * (bw + gap)
                box(x, y, bw, 56, label, i in (0, 3, 5))
                if i < len(labels) - 1:
                    arrow(x + bw, y + 28, x + bw + gap, y + 28)
            c.setFont(FONT, 9)
            c.drawCentredString(w / 2, 54, "Result is advisory; farmer independently verifies current price, costs and market conditions.")
        elif self.kind == "dfd0":
            box(12, 80, 95, 55, "Farmer", True)
            box(154, 80, 120, 55, "FARMPik\nMarket decision system", True)
            box(320, 80, 95, 55, "MSAMB / routing\nproviders", False)
            arrow(107, 112, 154, 112, "crop, quantity, location")
            arrow(154, 94, 107, 94, "ranked comparisons")
            arrow(274, 112, 320, 112, "price / route requests")
            arrow(320, 94, 274, 94, "market / route response")
        elif self.kind == "dfd1":
            box(3, 82, 70, 50, "Farmer", True)
            box(92, 82, 80, 50, "1. Capture\ninputs", False)
            box(190, 82, 88, 50, "2. Find APMC\ncandidates", False)
            box(297, 82, 76, 50, "3. Fetch\nprices", False)
            box(383, 82, 40, 50, "Results", True)
            for a, b in ((73, 92), (172, 190), (278, 297), (373, 383)):
                arrow(a, 107, b, 107)
            box(194, 15, 80, 38, "APMC Excel", False)
            box(297, 15, 80, 38, "MSAMB", False)
            arrow(230, 82, 234, 53, "coordinates")
            arrow(335, 82, 335, 53, "crop")
            c.setFont(FONT_ITALIC, 8)
            c.drawCentredString(w / 2, 1, "Route geometry is an optional additional provider call.")
        elif self.kind == "dfd2":
            box(5, 92, 72, 50, "Compare\nrequest", True)
            box(92, 92, 90, 50, "Validate\ninputs", False)
            box(199, 92, 95, 50, "Find and rank\nAPMCs", False)
            box(312, 92, 104, 50, "Price × quantity\n− transport", False)
            arrow(77, 117, 92, 117)
            arrow(182, 117, 199, 117)
            arrow(294, 117, 312, 117)
            box(126, 20, 92, 40, "Road distance\nor fallback", False)
            box(254, 20, 92, 40, "MSAMB modal\nprice/date", False)
            arrow(243, 92, 172, 60)
            arrow(358, 92, 300, 60)
            c.setFont(FONT_ITALIC, 8)
            c.drawCentredString(w / 2, 2, "Transport range uses round-trip distance and location-confidence margins.")
        elif self.kind == "usecase":
            box(8, 70, 92, 68, "Farmer\n(primary actor)", True)
            box(138, 155, 110, 40, "Select crop and quantity", False)
            box(264, 155, 142, 40, "Set / validate location", False)
            box(138, 101, 110, 40, "Enter vehicle costs", False)
            box(264, 101, 142, 40, "Compare markets", True)
            box(138, 47, 110, 40, "Review profit range", False)
            box(264, 47, 142, 40, "View / open route", False)
            for y in (175, 121, 67):
                arrow(100, 104, 138, y)
            arrow(248, 121, 264, 121)
            arrow(248, 67, 264, 67)
        elif self.kind == "sequence":
            actors = [("Farmer", 35), ("Flutter UI", 118), ("FastAPI", 212), ("MSAMB / OSRM", 322)]
            for label, x in actors:
                box(x - 35, 162, 70, 27, label, True)
                c.setDash(2, 3)
                c.line(x, 162, x, 12)
                c.setDash()
            steps = [
                (35, 118, "1. choose crop / vehicle"),
                (118, 212, "2. POST compare request"),
                (212, 322, "3. request price / distance"),
                (322, 212, "4. return source data"),
                (212, 118, "5. return ranked JSON"),
                (118, 35, "6. display options"),
            ]
            for i, (x1, x2, label) in enumerate(steps):
                y = 139 - i * 22
                arrow(x1, y, x2, y, label)
        elif self.kind == "er":
            box(8, 107, 90, 60, "FarmLocation\n(latitude, longitude,\nsource)", True)
            box(128, 107, 90, 60, "CompareRequest\n(crop, quantity,\nvehicle inputs)", True)
            box(248, 107, 90, 60, "MarketQuote\n(price, distance,\nnet proceeds)", True)
            box(368, 107, 50, 60, "Route\n(points)", False)
            arrow(98, 137, 128, 137, "input")
            arrow(218, 137, 248, 137, "1 request → N quotes")
            arrow(338, 137, 368, 137, "optional")
            c.setFont(FONT_ITALIC, 8)
            c.drawCentredString(w / 2, 78, "Conceptual data model only: current app keeps these values in request / screen memory.")
            c.drawCentredString(w / 2, 63, "No SQL tables, account records, persistence, or server-side order entities currently exist.")
        elif self.kind == "classes":
            box(7, 117, 96, 57, "ProfitLossApiService\nHTTP / JSON", True)
            box(116, 117, 92, 57, "MarketSearchResult\nMarketQuote", False)
            box(221, 117, 92, 57, "LocationService\nFarmLocation", False)
            box(326, 117, 92, 57, "RouteService\nRouteModel", False)
            arrow(103, 145, 116, 145)
            arrow(208, 145, 221, 145, "location")
            arrow(313, 145, 326, 145, "route")
            box(69, 35, 100, 48, "FastAPI API\nCompareRequest", True)
            box(247, 35, 120, 48, "ProfitLoss engine\nmarket + travel modules", False)
            arrow(165, 117, 119, 83, "REST")
            arrow(307, 117, 307, 83)
        elif self.kind == "component":
            boxes = [
                (5, 118, 90, 47, "Flutter screens"),
                (111, 118, 90, 47, "Dart services"),
                (217, 118, 90, 47, "FastAPI routes"),
                (323, 118, 95, 47, "Python engine"),
            ]
            for x, y, bw, bh, label in boxes:
                box(x, y, bw, bh, label, True)
            arrow(95, 141, 111, 141, "calls")
            arrow(201, 141, 217, 141, "HTTPS")
            arrow(307, 141, 323, 141, "internal")
            box(86, 35, 108, 48, "MSAMB + APMC\nworkbook", False)
            box(236, 35, 108, 48, "OSRM / Valhalla\nmap tiles", False)
            arrow(365, 118, 194, 83)
            arrow(365, 118, 290, 83)
        elif self.kind == "deployment":
            box(8, 107, 105, 59, "Android device\nFlutter application", True)
            box(158, 107, 110, 59, "Render web service\nFastAPI / Python", True)
            box(313, 107, 105, 59, "External systems\nMSAMB · OSRM · map", False)
            arrow(113, 137, 158, 137, "HTTPS REST")
            arrow(268, 137, 313, 137, "outbound requests")
            c.setFont("Times-Italic", 8)
            c.drawCentredString(w / 2, 76, "Configured production API: farmpik.onrender.com (free plan may sleep while idle).")
            c.drawCentredString(w / 2, 60, "Interactive routes require separately configured Valhalla; no application database is deployed.")
        elif self.kind == "state":
            box(8, 113, 77, 45, "Idle", True)
            box(103, 113, 90, 45, "Input\nvalidation", False)
            box(211, 113, 90, 45, "Loading\ncomparison", False)
            box(320, 148, 95, 40, "Results", True)
            box(320, 75, 95, 40, "Error / no data", False)
            arrow(85, 135, 103, 135, "start")
            arrow(193, 135, 211, 135, "valid")
            arrow(301, 137, 320, 168, "200 + data")
            arrow(301, 124, 320, 95, "failure")
            arrow(367, 148, 85, 113, "new search")
            arrow(320, 75, 85, 113, "retry")
        elif self.kind == "sdlc":
            labels = ["Requirements", "Design", "Build", "Test", "Pilot", "Feedback"]
            bw, gap, y = 58, 10, 105
            start = (w - (len(labels) * bw + (len(labels) - 1) * gap)) / 2
            for i, label in enumerate(labels):
                x = start + i * (bw + gap)
                box(x, y, bw, 45, label, i == 4)
                if i < len(labels) - 1:
                    arrow(x + bw, y + 22, x + bw + gap, y + 22)
            arrow(w - 26, 87, 30, 87, "prioritised iteration")
        c.restoreState()


class ReportDoc(BaseDocTemplate):
    def __init__(self, filename: str):
        super().__init__(
            filename,
            pagesize=A4,
            leftMargin=37 * mm,
            rightMargin=23.4 * mm,
            topMargin=23.4 * mm,
            bottomMargin=32 * mm,
            title="FARMPik BE Project Stage-I Report",
            author="Department of Computer Engineering, MES Wadia College of Engineering",
        )
        frame = Frame(
            self.leftMargin,
            self.bottomMargin,
            self.width,
            self.height,
            id="normal",
            leftPadding=0,
            rightPadding=0,
            topPadding=0,
            bottomPadding=0,
        )
        self.addPageTemplates(
            [PageTemplate(id="report", frames=[frame], onPage=self._draw_page)]
        )
        self.body_start_page: int | None = None

    def _draw_page(self, canvas, doc):
        return

    def afterFlowable(self, flowable):
        global CURRENT_BODY_START_PAGE
        if not isinstance(flowable, Paragraph):
            return
        text = flowable.getPlainText()
        style = flowable.style.name
        if style == "ChapterTitle":
            if text.startswith("CHAPTER 1"):
                self.body_start_page = self.page
                CURRENT_BODY_START_PAGE = self.page
            key = "chapter-%d" % self.page
            self.canv.bookmarkPage(key)
            self.canv.addOutlineEntry(text, key, level=0, closed=False)
            self.notify("TOCEntry", (0, text, self.page, key))
        elif style == "SectionTitle":
            key = "section-%d-%d" % (self.page, len(text))
            self.canv.bookmarkPage(key)
            self.notify("TOCEntry", (1, text, self.page, key))
        elif style in ("FigureCaption", "TableCaption"):
            key = "%s-%d-%d" % (style.lower(), self.page, len(text))
            self.canv.bookmarkPage(key)
            kind = "FigureEntry" if style == "FigureCaption" else "TableEntry"
            self.notify(kind, (0, text, self.page, key))


def _roman(number: int) -> str:
    values = ((1000, "M"), (900, "CM"), (500, "D"), (400, "CD"),
              (100, "C"), (90, "XC"), (50, "L"), (40, "XL"),
              (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I"))
    result = ""
    for value, numeral in values:
        while number >= value:
            result += numeral
            number -= value
    return result.lower()


styles = getSampleStyleSheet()
styles.add(ParagraphStyle(
    name="BodyReport", fontName=FONT, fontSize=12, leading=18,
    alignment=TA_JUSTIFY, textColor=INK, firstLineIndent=25, spaceAfter=12,
))
styles.add(ParagraphStyle(
    name="NoIndent", parent=styles["BodyReport"], firstLineIndent=0,
))
styles.add(ParagraphStyle(
    name="ChapterTitle", fontName=FONT_BOLD, fontSize=14, leading=19,
    alignment=TA_CENTER, textColor=INK, spaceBefore=4, spaceAfter=22,
    keepWithNext=True,
))
styles.add(ParagraphStyle(
    name="SectionTitle", fontName=FONT_BOLD, fontSize=12, leading=16,
    alignment=TA_LEFT, textColor=INK, spaceBefore=8, spaceAfter=14,
    keepWithNext=True,
))
styles.add(ParagraphStyle(
    name="SubsectionTitle", fontName=FONT_BOLD, fontSize=12, leading=16,
    alignment=TA_LEFT, textColor=INK, spaceBefore=7, spaceAfter=8,
    keepWithNext=True,
))
styles.add(ParagraphStyle(
    name="Caption", fontName=FONT, fontSize=12, leading=15,
    alignment=TA_CENTER, textColor=INK, spaceBefore=6, spaceAfter=2,
))
styles.add(ParagraphStyle(
    name="FigureCaption", parent=styles["Caption"],
))
styles.add(ParagraphStyle(
    name="TableCaption", parent=styles["Caption"],
    alignment=TA_LEFT, spaceBefore=10, spaceAfter=5,
))
styles.add(ParagraphStyle(
    name="Legend", fontName=FONT, fontSize=10, leading=12,
    alignment=TA_CENTER, textColor=MID_GREY, spaceAfter=12,
))
styles.add(ParagraphStyle(
    name="TableText", fontName=FONT, fontSize=9.4, leading=12,
    alignment=TA_LEFT, textColor=INK,
))
styles.add(ParagraphStyle(
    name="TableHead", fontName=FONT_BOLD, fontSize=9.4, leading=12,
    alignment=TA_CENTER, textColor=INK,
))
styles.add(ParagraphStyle(
    name="FrontTitle", fontName=FONT_BOLD, fontSize=20, leading=27,
    alignment=TA_CENTER, textColor=GREEN,
))
styles.add(ParagraphStyle(
    name="FrontSmall", fontName=FONT, fontSize=13, leading=19,
    alignment=TA_CENTER, textColor=INK,
))
styles.add(ParagraphStyle(
    name="TOCHeading1", fontName=FONT_BOLD, fontSize=11, leading=15,
    leftIndent=0, firstLineIndent=0, spaceBefore=5,
))
styles.add(ParagraphStyle(
    name="TOCHeading2", fontName=FONT, fontSize=10, leading=13,
    leftIndent=18, firstLineIndent=0,
))


def p(text: str, style: str = "BodyReport") -> Paragraph:
    return Paragraph(text, styles[style])


def make_table(rows: tuple[tuple[str, ...], ...], widths=None) -> Table:
    converted = []
    for row_index, row in enumerate(rows):
        cell_style = "TableHead" if row_index == 0 else "TableText"
        converted.append([Paragraph(escape(str(cell)), styles[cell_style]) for cell in row])
    table = Table(converted, colWidths=widths, repeatRows=1, hAlign="LEFT")
    table.setStyle(TableStyle([
        ("GRID", (0, 0), (-1, -1), 0.55, LINE),
        ("BACKGROUND", (0, 0), (-1, 0), PALE_GREEN),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 5),
        ("RIGHTPADDING", (0, 0), (-1, -1), 5),
        ("TOPPADDING", (0, 0), (-1, -1), 5),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 5),
    ]))
    return table


def add_figure(story, number: str, title: str, kind: str, legend: str = ""):
    story.append(Diagram(kind))
    figure_titles = {
        "1.1": "FARMPik logical system architecture",
        "1.6": "Farmer market-comparison workflow",
        "3.5": "Iterative project development lifecycle",
        "4.1": "System architecture and external interfaces",
        "4.2": "DFD Level 0 — system context",
        "4.3": "DFD Level 1 — market comparison data flow",
        "4.4": "DFD Level 2 — comparison calculation",
        "4.5": "Conceptual ER model (not a deployed database)",
        "4.6": "Primary farmer use cases",
        "4.7": "Market comparison sequence",
        "4.8": "Current mobile and backend class relationships",
        "4.9": "Software component boundaries",
        "4.10": "Current deployment topology",
        "4.11": "Market comparison state machine",
    }
    story.append(p(f"Figure {number}: {escape(figure_titles.get(number, title))}", "FigureCaption"))
    if legend:
        story.append(p(escape(legend), "Legend"))


def chapter_story(chapter: str, title: str, pages: tuple[SectionPage, ...], story):
    for index, page in enumerate(pages):
        if index == 0 and chapter != "1":
            story.append(PageBreak())
        if index == 0:
            story.append(p(f"CHAPTER {chapter}  {title.upper()}", "ChapterTitle"))
        story.append(p(f"{page.section}  {page.title.upper()}", "SectionTitle"))
        for paragraph in page.paragraphs:
            story.append(p(paragraph))
        if page.bullets:
            for item in page.bullets:
                story.append(p(f"•  {item}", "NoIndent"))
        if page.table:
            table_titles = {
                "1.3": ("1.1", "Problem elements and current response"),
                "2.3": ("2.1", "Market-information approaches and limitations"),
                "3.1": ("3.1", "Requirement status definitions"),
                "3.2": ("3.2", "External API interfaces"),
                "3.3": ("3.3", "Proposed quality acceptance measures"),
                "3.4": ("3.4", "Current system and data-store requirements"),
                "3.6": ("3.5", "Relative implementation plan"),
                "4.12": ("4.1", "Calculation data dictionary"),
                "5.4": ("5.1", "Feasibility assessment"),
                "5.6": ("5.2", "Scalability and operational risks"),
            }
            table_number, table_title = table_titles[page.section]
            story.append(KeepTogether([
                p(f"Table {table_number}: {escape(table_title)}", "TableCaption"),
                make_table(page.table),
                Spacer(1, 8),
            ]))
        if page.diagram:
            add_figure(
                story,
                page.section,
                page.title,
                page.diagram,
                "Source: FARMPik project design and current repository implementation.",
            )


CHAPTERS = [
    ("1", "Introduction", (
        SectionPage("1.1", "Introduction", (
            "FARMPik is a mobile-first agricultural market intelligence and transport-cost decision-support project. Its primary implemented use case is to help a farmer compare nearby Agricultural Produce Market Committee (APMC) markets for a selected crop using live market-price information, farm location, sale quantity, and an estimated cost of transporting produce. The intended output is a ranked list of market options with modal price, road-distance estimate, estimated round-trip transport cost, and an indicative sale return after that transport cost.",
            "The application is built with Flutter and Dart [1]. A Python FastAPI service [2] wraps the market and travel calculation modules and obtains commodity price information from the Maharashtra State Agricultural Marketing Board (MSAMB) website [3]. The Flutter client communicates with this API over HTTP using JSON. MapLibre displays map layers [6]; the market-comparison API uses OSRM for route distance where available [4], while the separate interactive turn-by-turn route screen requires a configured Valhalla endpoint [7]. These are distinct route paths and should not be conflated.",
            "The present repository contains a working market-comparison slice alongside additional interface prototypes for farmer and buyer profiles, produce-lot preparation, supply-chain information, and transport requests. The latter features are not connected to user accounts, a shared database, a listing service, live transporter inventory, orders, or payments. This report therefore separates the current, verifiable implementation from the proposed full farm-to-market platform.",
        ), diagram="architecture"),
        SectionPage("1.2", "Background and Motivation", (
            "Farmers make selling decisions with incomplete and time-sensitive information. A market with a higher quoted commodity price may not be the best destination once the distance, vehicle type, ownership, fuel or rental rate, and the farmer's available quantity are considered. Checking several markets manually can require visiting multiple information sources and estimating transport costs without a consistent comparison.",
            "FARMPik is motivated by the need to place comparable information in a simple mobile workflow: select a crop, enter quantity and farm location, describe the vehicle cost model, and compare currently returned prices with estimated delivery cost. The project aims to make the reasoning behind an option visible rather than outputting an unsupported single recommendation. Showing the market, date, distance and a transport-cost range helps a farmer assess uncertainty and make the final decision independently.",
            "A second motivation is to design a pathway toward better coordination between growers, buyers, farmer organisations and transport providers. Current screens show how produce-lot, profile and logistics data could be collected. Connecting these screens responsibly requires verified accounts, reliable persistence, consent, moderation, data quality controls, and operational partners; those services are future work rather than claims about the present release.",
        )),
        SectionPage("1.3", "Problem Definition", (
            "A farmer seeking an appropriate APMC for a crop may need to compare price information across markets, understand how far each market is from the farm, and estimate the cost of moving a particular lot. If these facts are considered separately, the farmer can overlook that a higher price may be offset by a longer or more expensive journey. Prices may also be stale, missing for a particular crop-market pair, or recorded using market-specific names and codes.",
            "The project addresses this bounded problem by retrieving current available MSAMB price records for a crop, selecting nearby markets with usable prices, estimating transport expenditure from location and vehicle inputs, and sorting candidates by an indicative return after estimated transport cost. It is a decision-support calculation, not a guaranteed sale price, binding offer, or complete farm-profit accounting system.",
        ), table=(
            ("Problem element", "Current response", "Boundary"),
            ("Scattered market comparison", "One request returns multiple priced APMCs", "Only markets with returned live price data"),
            ("Unknown transport burden", "Vehicle/fuel or rent input and round-trip estimate", "Excludes non-transport expenses"),
            ("Location uncertainty", "GPS or manual coordinate and APMC location check", "Coverage is Maharashtra APMC workbook"),
            ("Uncertain price freshness", "MSAMB price date/history returned when available", "External provider availability and timestamps apply"),
        )),
        SectionPage("1.4", "Aim, Objectives and Outcomes", (
            "The aim is to design and implement a mobile decision-support prototype that enables a farmer to compare market choices using crop price, location and transport-cost estimates, while establishing a technically credible foundation for a broader agricultural supply-chain service.",
            "The Stage-I outcome is a documented problem, requirements baseline, architecture, interface and integration design, implementation plan, feasibility assessment, and an explicit inventory of features that are implemented versus prototyped. Final project claims should be backed by test results and demonstrations from the submitted build, not only by this specification.",
        ), bullets=(
            "Provide a farmer-oriented mobile interface for crop, quantity, location and vehicle-cost inputs.",
            "Validate the comparison request and obtain market results through a documented REST API.",
            "Use MSAMB-provided market prices and preserve the returned price date/history where available.",
            "Estimate transport costs for owned or rented vehicles and show an uncertainty range.",
            "Rank available APMC choices by the calculated indicative return after transport expense.",
            "Present map markers and route options where the required route services are configured.",
            "Communicate empty results, unsupported locations, invalid inputs, timeouts and provider failures clearly.",
            "Design future farmer, buyer, FPO and transporter workflows without representing prototype data as a published transaction.",
        )),
        SectionPage("1.5", "Project Scope", (
            "The current functional scope includes a Flutter Android-oriented mobile UI; crop selection; quantity input; manual or GPS-based farm coordinates; location coverage validation; vehicle selection (tractor, pickup, tempo or truck); owned-vehicle mileage and fuel type or rented-vehicle rate; a backend market comparison request; a result list sorted by average estimated net return; map visualization and optional route navigation; and error handling for absent live market data. The current backend provides health endpoints and the location-check and market-compare endpoints.",
            "The source tree also includes UI flows to prepare produce-lot details, attach photos/video, collect farmer and buyer profile information, create local transport requests, add vehicle and quote details, and display supply-chain features. These inputs are held in screen memory; publishing, account creation, marketplace matching, order creation, payments, settlement and trip tracking are not connected. They are in the prototype/interface scope only.",
            "The product is currently focused on Maharashtra APMC market data and coordinates. It does not claim nationwide coverage, guaranteed APMC operation hours, real-time buyer demand, minimum-support-price eligibility, crop-quality certification, a completed sale, or a full farm profitability forecast. Production expansion depends on provider permissions, data quality, service reliability, field validation and user research.",
        ), bullets=(
            "In scope now: market-price lookup, estimated logistics cost, comparison, route/map support and user-facing forms.",
            "Out of scope now: persistent accounts, cloud database, authentication/authorization, listing publication, verified buyer discovery, orders, payment collection, dispute handling and live vehicle matching.",
        )),
        SectionPage("1.6", "Target Users and Role Workflows", (
            "The primary target is a Maharashtra farmer with a smartphone, crop and sale quantity; GPS or manual coordinates supply the location, and coordinates more than 180 km from supported APMC coverage are rejected. Results are advisory. Secondary users include buyers (wholesalers, processors, retailers and institutional/HORECA teams), transport providers, FPOs/cooperatives, and data stewards. The buyer form collects business, contact, location and crop interests locally. Only Farmer and Buyer role screens are enabled; transporter and FPO options are disabled.",
            "Role workflows: the farmer (live) selects crop and quantity, sets location and vehicle costs, compares APMCs, then optionally opens a route. The buyer (prototype) enters a profile and sourcing preferences and reviews a local preview; it cannot publish demand or reveal live lots. A transporter (future) would verify identity/vehicle, define area and capacity, receive a load request, quote, accept a booking and update delivery; no transporter service exists. An FPO (future) would enrol consenting members, aggregate a lot, compare destinations and coordinate pickup/dispatch; its role and persistence are absent. These are planned workflows, not deployed transactions.",
        ), diagram="workflow"),
        SectionPage("1.7", "Benefits and Expected Social Value", (
            "Potential farmer benefits include faster access to comparable market information, a clearer view of transport cost, more transparent trade-offs between a nearby lower-price market and a farther higher-price market, and a structured starting point for sale planning. A future verified listing-and-matching service could reduce coordination effort and help buyers source produce from more growers. FPOs could aggregate small lots and coordinate logistics, while transport providers could receive better-specified loads and pickup requirements.",
            "These are intended benefits, not measured outcomes. The current implementation has no field-trial evidence proving higher farmer income, reduced intermediaries, reduced food loss or guaranteed buyer access. Such claims require a controlled pilot with opt-in participants, baseline and follow-up measurement, transparent consent, and analysis of net realized revenue after all deductions. Accessibility, local-language support, low-bandwidth operation, user training and grievance channels are important to ensure benefits are inclusive.",
        )),
    )),
    ("2", "Literature Survey", (
        SectionPage("2.1", "Agricultural Market Information", (
            "Agricultural price information is useful when it is timely, attributable to a market and commodity, and presented with the date and unit that make it interpretable. FARMPik uses market price information exposed by MSAMB as an external source. The backend parses MSAMB APMC price pages and maps crop names to commodity codes and market names to APMC codes. This makes source availability and HTML structure a material dependency: a source redesign, blocking policy or data correction may affect requests.",
            "The application does not operate a proprietary price exchange or guarantee that the reported modal price will be the price a particular farmer receives. Actual settlement can vary by grade, variety, quantity, arrival, negotiation, deductions and market conditions. The report therefore treats the market quote as an observed reference and the resulting amount as an estimate that should be verified before dispatch.",
            "A production-grade information service should display source attribution, the specific observation date, supported market coverage, missing-data behavior and a refresh timestamp. It should retain provider-specific terms and avoid implying that a cached observation is instantaneous. FARMPik includes a 15-minute in-process price cache in the backend and returns a fetched-at timestamp for each comparison response.",
        )),
        SectionPage("2.2", "Digital Marketplaces and Logistics Context", (
            "Digital agricultural platforms commonly combine several distinct capabilities: price discovery, produce listing, buyer search, communication, logistics coordination, transaction records, payment reconciliation and advisory information. These capabilities are often mistaken for one feature, but each requires different participants, data, verification, operational controls and failure handling. A screen that collects a lot description does not itself create an accessible listing or buyer network.",
            "For FARMPik, the most defensible first release is a narrow decision-support pilot: validate MSAMB data freshness and coverage, verify the cost model with farmers, measure comparison usefulness, and assess mobile usability in representative connectivity conditions. In parallel, prototype forms can be evaluated without storing sensitive identity details. Marketplace commitments should follow user research, provider partnerships and legal review rather than precede them.",
            "A useful comparison is multi-sided: farmers need trustworthy prices and control of their data; buyers need reliable quantity, variety, grade, availability and collection location; transporters need a load, route, schedule, vehicle capacity and agreed terms; and FPOs need aggregation and member consent. The interface already sketches some of these data categories, but an operational matching service is not present.",
        )),
        SectionPage("2.3", "Existing Tools and Comparative Position", (
            "FARMPik is not intended to replace MSAMB, APMCs, e-NAM, government market services, commercial procurement platforms or navigation providers. Its current differentiating idea is to combine available market prices with a farmer-provided transport cost model and rank nearby markets using the same calculation path. Route visualisation is a supporting capability rather than a substitute for a verified sale quote.",
            "Common alternatives include checking market information manually, asking local traders or farmer groups, comparing a small number of locations by phone, or using a mapping application separately from a price source. Such approaches may remain preferable when data connectivity is poor, the displayed price is stale, a crop variety is not covered, or local expertise gives more accurate cost and quality information. FARMPik should complement local knowledge and clearly state when it cannot produce a reliable comparison.",
        ), table=(
            ("Approach", "Strength", "Gap addressed by FARMPik", "Remaining FARMPik gap"),
            ("Manual calls / visits", "Local context and direct discussion", "Presents multiple returned prices in one screen", "Does not replace local confirmation"),
            ("Market information site", "Primary published observations", "Adds distance and entered transport assumptions", "Dependent on source and crop coverage"),
            ("Navigation application", "Road guidance", "Connects a market option to location and sale context", "Separate routing configuration; not cost authority"),
            ("FARMPik current build", "Market comparison + advisory cost estimate", "Joins crop, location, quantity and vehicle costs", "No persistent marketplace, buyer match or transaction"),
        )),
        SectionPage("2.4", "Research Gap and Project Rationale", (
            "The project gap is not a lack of market data or mapping tools in isolation. It is the practical decision of whether a market price remains attractive after a farmer's own estimated transport expenditure, and how to expose that comparison in a mobile interface with a clear evidence trail. FARMPik addresses this narrow problem by integrating market-price retrieval, APMC coordinates, vehicle input and return calculation.",
            "The current calculation is deliberately bounded. The backend computes revenue as modal price multiplied by quantity and subtracts estimated round-trip transport cost. It does not subtract farm production expense, commission, market fees, loading, packaging, labour, spoilage, insurance, tax or financing. Therefore the term “net profit” used by the app should be explained to evaluators as a transport-adjusted indicative sale return, not as accounting profit.",
            "Further study should validate the road-distance approximation, actual fuel prices and mileage assumptions, MSAMB data mapping and user comprehension. The separate market-trend analysis script is not called by the FastAPI endpoints and is not part of the current in-app feature set. Any trend recommendations derived from that script must not be presented as a deployed production forecast.",
        )),
    )),
    ("3", "Software Requirements Specification", (
        SectionPage("3.1", "Introduction and Product Perspective", (
            "This Software Requirements Specification (SRS) records the current Stage-I product boundary and testable expectations for FARMPik. The system consists of a Flutter client, a FastAPI backend and external data/routing services. The Android app is distributed as a mobile application; market comparison is performed online. There is no account service or shared application database in the current repository.",
            "The SRS identifies requirements by FR (functional requirement) and NFR (non-functional requirement). “Implemented” means evidence is present in the repository; “prototype” means an interface or local in-memory interaction exists but is not connected to a service; “future” denotes an item that needs design and implementation. Acceptance thresholds stated below are proposed targets and must be measured during testing; they are not results already achieved.",
        ), table=(
            ("Requirement status", "Meaning in this report"),
            ("Implemented", "Present in the current code path and connected as described"),
            ("Prototype", "UI collects or displays information locally; no shared service or persistence"),
            ("Future", "Proposed capability requiring implementation and verification"),
        )),
        SectionPage("3.1.1", "Project Scope", (
            "The primary requirement is to compare supported Maharashtra APMC markets for one selected crop and quantity from one farm location under a selected vehicle-cost assumption. The backend validates coordinate and quantity ranges, loads local APMC coordinates from an Excel workbook, computes nearby candidates, fetches available price records and returns market results. The client presents results and can display selected route information.",
            "The intended future platform could support farmer and buyer onboarding, verified lots, buyer demand, FPO aggregation, transport matching and order settlement. Those are not current FRs for acceptance of the live comparison slice. Any later extension must define authentication, authorization, privacy, record ownership, retention, moderation, dispute and payment requirements before production use.",
        ), bullets=(
            "Geographic coverage: Maharashtra APMC dataset currently shipped with the backend.",
            "Client: Flutter application with Android as the documented release target; other Flutter platforms are not hereby certified.",
            "Network: required for live comparison, live map tiles and route service; manual coordinates can substitute for GPS but not for live price API access.",
            "Output: advisory comparison using returned price and estimated transport cost, not a sale guarantee.",
        )),
        SectionPage("3.1.2", "User Classes and Characteristics", (
            "Farmer (primary): provides crop, quantity, farm location and vehicle costs; should be able to understand rupees per quintal, total quantity and distance. Inputs should be simple, with visible validation and understandable error recovery. GPS permission is optional if coordinates are entered manually.",
            "Buyer (secondary / prototype): the current form can collect business name, buyer type, contact fields, registered and procurement locations, crop interests and preferred Maharashtra regions, and perform a format-only GSTIN check. The profile preview explicitly says data is not sent to a service. Buyer requirement and offer views are also preview-only.",
            "Transport provider and FPO/cooperative (future): require identity verification, operating area, capacity, availability, service terms and permissions. The role chooser currently disables these options. Administrator/data steward (future): would manage APMC mappings, source health, support and audit access; no admin console currently exists.",
        )),
        SectionPage("3.1.3", "Assumptions and Dependencies", (
            "The user supplies a crop name understood by the backend, a positive quantity in quintals, valid coordinates, and a correct mileage or rent value. Crop catalog names in the client and the backend crop-to-commodity map must remain aligned. The location workbook must be present and have valid APMC code, name, coordinates and confidence fields. Market data is available only if MSAMB responds with parseable records for that crop.",
            "External services (MSAMB, OSRM, OpenFreeMap tile/style service and optionally Valhalla) may be unavailable, rate-limited or change. Market comparison defaults to the deployed Render API; the free hosting plan may sleep while idle. Interactive routing requires a separately configured Valhalla route endpoint. The app must report errors and must not invent a price when the market service fails.",
            "Device GPS depends on location services and user-granted permission; Android guidance recommends requesting access only when needed and explaining its use [8]. The initial Pune coordinate is explicitly sample data until the user supplies manual or GPS coordinates. Fuel-cost defaults of ₹95/L for diesel and ₹75/L for CNG are assumptions in current code, not guaranteed live fuel prices.",
        )),
        SectionPage("3.2", "External Interface Requirements", (
            "User interface: home dashboard, bottom navigation, crop selection, market comparison inputs, results with trend/compare/details views, market route map and route details, location selection, profile prototypes and supply-chain/logistics screens. The UI should identify sample coordinates, show location source and expose price dates where available. Loading, no-results and failure states must be distinguishable.",
            "Hardware interface: Android-compatible smartphone with touchscreen, internet access and optional GPS receiver. No specialized sensors, farm machinery interfaces or external hardware are required. Photo/video selection uses the device media picker in the local listing prototype; selected media are not uploaded.",
            "Software interface: Flutter/Dart client [1], Python 3 [9] backend, FastAPI + Uvicorn [2], Pandas [10] + OpenPyXL, Requests + BeautifulSoup, OSRM [4] and MSAMB [3] HTTP interfaces, MapLibre map rendering [6], OpenFreeMap Liberty style and optional Valhalla [7]. JSON over HTTP is used between client and API; production should use HTTPS.",
            "Communication interface: GET health checks and POST JSON requests. The market API currently allows cross-origin requests from any origin. That configuration is broad and should be restricted to approved origins if browser clients or a more controlled production perimeter are introduced.",
        ), table=(
            ("Interface", "Operation", "Purpose"),
            ("GET /health", "Health response", "Render health check"),
            ("GET /api/health", "Service health response", "API health visibility"),
            ("POST /api/v1/markets/location-check", "Coordinates → nearest APMC / coverage", "Validate device/manual location"),
            ("POST /api/v1/markets/compare", "Crop, quantity, location, vehicle → markets", "Market comparison and return estimates"),
            ("Valhalla /route", "Origin, destination, costing auto", "Optional separate route alternatives and instructions"),
        )),
        SectionPage("3.2.1", "FR-1: Crop, Quantity and Location Input", (
            "The client shall allow the user to select a crop from its crop catalog, enter a quantity in quintals, and provide farm coordinates manually or through device location. It shall validate positive numeric quantity and valid latitude/longitude ranges before submission. The comparison API accepts quantities greater than zero and at most 10,000 quintals and coordinates within geographic coordinate bounds.",
            "The user shall be able to inspect the location source. Device-derived coordinates shall be checked against the supported APMC data; if the nearest APMC is more than 180 km away, the service returns an unsupported-region response and the previous farm location is kept. The current comparison screen starts with a sample Pune location, which must not be described as a live GPS reading.",
        ), bullets=(
            "Acceptance: invalid quantity or malformed coordinates do not produce a comparison request.",
            "Acceptance: GPS denial, disabled device location and out-of-coverage location produce visible explanations.",
            "Acceptance: manual coordinate selection remains possible without granting GPS permission.",
        )),
        SectionPage("3.2.2", "FR-2: Vehicle and Transport-Cost Input", (
            "The client shall support tractor, pickup, tempo and truck selection, and own-versus-rented ownership. For an owned vehicle, mileage in kilometres per litre is required; fuel selection is shown for non-tractor vehicles and the current tractor path uses diesel. For a rented vehicle, a positive rental amount per kilometre is required. The selected values are sent to the backend with the market comparison request.",
            "The backend calculates a per-kilometre cost using the entered fuel price divided by mileage for an owned vehicle, or entered rent per kilometre for a rented vehicle. Current defaults are ₹95/litre diesel and ₹75/litre CNG. The code warns about unusual vehicle mileage/rent ranges but accepts the input; these values and cost assumptions require field validation and configurable update mechanisms before commercial use.",
        ), bullets=(
            "Acceptance: required fields depend on ownership mode and are not silently substituted.",
            "Acceptance: fuel-type selection is not required for a tractor; a non-tractor owned vehicle requires fuel type.",
            "Acceptance: the results disclose that the transport estimate is based on user input and defaults.",
        )),
        SectionPage("3.2.3", "FR-3: Live Market Comparison", (
            "On request, the client shall send a POST request to /api/v1/markets/compare with the crop, quantity_quintals, latitude, longitude, vehicle_type, ownership, and applicable mileage_kmpl, fuel_type or rent_per_km. The API validates the input, invokes the calculation engine off the async event loop, finds candidate APMCs, fetches MSAMB price records, calculates transport and indicative return, and orders markets by average estimated return descending.",
            "The response contains a markets array and fetched_at timestamp. Each returned market may include APMC name/code, district, coordinates, distance, route duration, route path/stops, confidence, price per quintal, price history, transport-cost minimum/maximum/average and indicative return minimum/average/maximum. Missing route geometry must not be misrepresented as a navigable road route.",
            "The app shall show live service errors and no-market-data states rather than fabricated fallback prices. Candidate APMC search widens through configured radius/candidate stages up to 180 km, but only priced markets are returned. The output is a recommendation aid and shall leave the final selling decision with the user.",
        )),
        SectionPage("3.2.4", "FR-4: Result Inspection and Route Support", (
            "The client shall display market results with the source-provided price date/history where returned, district, distance, transport-cost range and the calculated indicative return range. Result ordering shall follow the response ordering by average estimate. The user shall be able to compare market entries and see route geometry when the comparison response contains it.",
            "The route-map screen can request up to three route alternatives from Valhalla, display the market and origin on a MapLibre map, show maneuver instructions, recalculate a fuel-cost estimate from the selected route and vehicle details, and open the destination in an external map/navigation application. Valhalla is not configured by default. Without VALHALLA_API_URL, the map can still show markers and an explicit routing-configuration message.",
            "The backend's market-comparison distance uses OSRM separately and may use a documented approximate fallback when OSRM is unavailable. The UI route service is a separate Valhalla integration. Route duration and distance from these two services may therefore differ; labels and explanatory notes should preserve this distinction.",
        )),
        SectionPage("3.2.5", "FR-5: Produce-Lot Form (Prototype)", (
            "The current Create Lot form supports crop/category and variety selection, quantity and unit, lot/batch number, ready-to-sell date, quality grade, size/calibre, packaging, notes, farm location, up to four photos and an optional video. It validates required local fields and displays a review preview. Its completion dialog states that a produce-listing service is not connected and that the lot has not been published or sent.",
            "The implemented behavior is a local interface prototype, not a listing-management service. The user's media and entered details are not uploaded, discoverable by buyers or durably saved. A production requirement must include consent and media handling, content moderation, listing status, expiry, edit/delete, storage access, location precision controls and role-based ownership.",
        )),
        SectionPage("3.2.6", "FR-6: Farmer and Buyer Profile Forms (Prototype)", (
            "The farmer profile prototype collects personal and location information, district/taluka, farm size, cultivation details, crops and farm capabilities such as FPO membership and storage; it has draft/review/publish interface states. The buyer profile prototype collects organization identity, buyer type, contact and location data, crop interests and preferred sourcing regions. The GSTIN check verifies the string format only and explicitly does not connect to government verification.",
            "Profile data are currently local to the active screen/session. The buyer review text says details are not sent to a service; farmer publish behavior likewise states the profile service is not connected. “Save draft” is not durable storage. The UI should not be used to collect real sensitive identity information in a live pilot until privacy, security, retention, access and deletion controls are implemented.",
        )),
        SectionPage("3.2.7", "FR-7: Transport and Supply-Chain Screens (Prototype)", (
            "The transport screen prototype allows a user to enter a transport request, add vehicle and compliance-document details, and compare manually entered provider quotes. Created requests, vehicles and quotes are stored in screen-level in-memory lists and are lost when the screen is discarded. Contact buttons can invoke an external phone or WhatsApp handler for a quote entered by the user. No provider directory, matching engine, live rates or provider verification is connected.",
            "Trip tracking shows an empty state because no accepted request or tracking feed exists. The supply-chain screen presents explanatory cards for farmer groups, schemes, buyers, order tracking, payments/settlement and FPO services. Except Create Lot and Book Transport navigation, these are informational preview interactions rather than functioning transaction modules. Role options for transporter and FPO are disabled.",
        )),
        SectionPage("3.3", "Non-Functional Requirements", (
            "Performance: proposed pilot target is to render the comparison screen promptly, and to return a warm-backend market comparison within 8 seconds at the 95th percentile under an agreed test network and source availability. This is a target, not a measured result; cold-start and external source latency must be reported separately. The client uses a 30-second API timeout. Route service requests have longer limits and should show progress and cancellation/retry paths.",
            "Reliability and availability: malformed input, missing price data, service timeouts and invalid provider responses shall produce actionable errors. No silent price substitution is permitted. Proposed pilot availability objective is 99.5% monthly for the application API, excluding agreed maintenance and upstream provider failures; provider dependencies should be monitored separately.",
            "Usability and accessibility: use readable text, clear units, large touch targets, local language support as a future validated requirement, and explain jargon such as APMC, modal price, quintal and confidence. User testing should include farmers with varied digital literacy and screen sizes. Error messages should preserve entered values.",
            "Maintainability and portability: separate UI, services, models, backend adapters and calculation modules; keep API URL and Valhalla URL configurable; document build/deploy steps; version the API; and automate analysis and tests. Interoperability must use explicit units and typed JSON schemas.",
        ), table=(
            ("Quality attribute", "Proposed acceptance measure"),
            ("Performance", "Warm API comparison p95 ≤ 8 s under agreed test conditions; report upstream latency"),
            ("Availability", "Pilot API objective 99.5% monthly; separate upstream outages"),
            ("Correctness", "Unit tests for cost, round trip, bounds and ranking; reconciliation against hand-calculated cases"),
            ("Resilience", "Clear no-data/timeout/provider error states; never fabricate current prices"),
            ("Accessibility", "Manual review of contrast, touch targets, text scaling and screen reader labels"),
            ("Maintainability", "Static analysis and automated API/client tests pass in CI"),
        )),
        SectionPage("3.3.1", "Security and Privacy Requirements", (
            "Current implementation does not have user authentication or authorization, and the profile/listing/transport interfaces are local prototypes. The market API accepts anonymous requests and configures permissive CORS. This may be acceptable for a limited academic demonstration but is not a completed security design for a public multi-user marketplace. No payment credentials or account passwords should be collected in the current prototype.",
            "Before real-user deployment, use HTTPS only, restrict CORS where relevant, add request rate limits and abuse monitoring, protect secrets in deployment configuration, validate and bound all input, pin and update dependencies, and add security logging that excludes unnecessary personal data. Introduce authentication and role-based access before persisting profiles or transactions. Define data minimization, explicit consent, retention, deletion, incident response and privacy notices.",
            "Location and media can be sensitive. Request GPS only when needed, explain the purpose, provide manual alternatives, avoid exposing precise farm coordinates to buyers by default, control who may access uploaded images, and provide revocation/deletion. GSTIN format validation must not be described as identity verification.",
        )),
        SectionPage("3.3.2", "Safety and Software Quality Attributes", (
            "The application is a commercial decision aid, not a safety-critical controller. Nevertheless, inaccurate market data or overconfident transport estimates can cause financial harm. Present source dates and assumptions; distinguish price observation from guaranteed offer; disclose when the distance is an approximation; allow users to verify the result independently; and avoid automated dispatch or irreversible actions without explicit confirmation.",
            "Quality attributes include functional suitability, reliability, usability, performance efficiency, maintainability, compatibility and security. Proposed tests include schema validation, boundary tests, stale/missing price handling, network failure injection, screen reader checks, manual location verification, geographic coverage tests, vehicle cost calculations and route-data validation. Real production decisions require a human review path and clear correction channel.",
        )),
        SectionPage("3.4", "System Requirements and Database Requirements", (
            "Client software: Flutter SDK and Dart SDK compatible with pubspec.yaml [1]; the project manifest specifies Dart SDK constraint ^3.13.7. Direct Flutter dependencies include http, geolocator, maplibre_gl, url_launcher and image_picker, in addition to Flutter and Cupertino icons. Testing and linting use flutter_test and flutter_lints. Android application ID is com.farmpik.app and repository version is 1.0.0+1.",
            "Backend software: Python 3.12.8 is configured for the Render deployment [11]. Dependencies listed in backend/requirements.txt are FastAPI, Uvicorn, Pandas, OpenPyXL, Requests and BeautifulSoup4. The backend reads the bundled APMC workbook. It does not use a SQL database, Firebase, Supabase or a persistent object store in the current implementation. In-process caches are volatile and are lost on service restart.",
            "Hardware: a touchscreen Android smartphone with network connectivity is required for live prices and map services; GNSS/location capability is optional when the user enters coordinates manually. Developers require Flutter/Dart and Python tooling. A minimum Android API level, minimum RAM and supported device matrix must be confirmed from the actual Gradle/plugin configuration and release testing before publication; this report does not invent an unverified minimum.",
        ), table=(
            ("Category", "Current project requirement / status"),
            ("Application data store", "None connected; profile and prototype workflow data are not persisted"),
            ("Reference geography", "backend/ProfitLoss/apmc_locations_patched.xlsx"),
            ("Price cache", "In-process memory, 15-minute TTL per commodity"),
            ("Route cache", "In-process memory, 30-minute TTL"),
            ("Future persistence", "Recommended managed relational database with migrations and access controls; not installed today"),
        )),
        SectionPage("3.5", "Analysis Model: SDLC and Verification", (
            "An iterative, incremental Software Development Life Cycle (SDLC) is appropriate. Stage I establishes problem definition, literature/context, requirements, data boundaries, feasibility and architecture. Stage II should prioritize the connected market-comparison slice, add test coverage and perform usability testing. Marketplace features should be delivered as later increments only after authentication, storage, policy and operational design are approved.",
            "Each iteration should proceed through requirements refinement, interface and API design, implementation, automated/static tests, integration with controlled external-service mocks, field or usability feedback, and a reviewed release. Use versioned API contracts and data migration discipline when persistent services are introduced. A small end-to-end feature with verifiable data is preferable to a broad set of screens that imply unavailable functionality.",
        ), diagram="sdlc"),
        SectionPage("3.6", "System Implementation Plan", (
            "The following plan is a proposed academic implementation sequence. It is expressed in relative weeks because no approved calendar, team assignments or institutional milestone dates were supplied. The project guide and team should replace the estimates with the actual term schedule and evidence before submission.",
        ), table=(
            ("Work package", "Weeks", "Deliverables / exit evidence"),
            ("Requirements & validation", "1–2", "Approved SRS, role interviews, data-source and scope statement"),
            ("Architecture & interface", "2–3", "DFD/UML, API contract, screens and failure-state review"),
            ("Market API hardening", "3–4", "Input checks, deterministic calculations, source/error logging, tests"),
            ("Flutter comparison flow", "4–5", "Crop/location/vehicle input, results and accessibility review"),
            ("Map and route integration", "5–6", "MapLibre markers; configured route provider; tested fallback messaging"),
            ("Prototype boundary review", "6–7", "Local-only profile/listing/logistics labels, privacy review"),
            ("System verification", "7–8", "Integration, device, usability and performance evidence"),
            ("Documentation & presentation", "8", "Final report, plagiarism report, demo and release checklist"),
        )),
    )),
    ("4", "System Design", (
        SectionPage("4.1", "System Architecture", (
            "The architecture has a mobile presentation layer, a market-comparison API layer and external data/routing integrations. Flutter screens collect and validate inputs; Dart service classes serialize requests, map JSON into typed result models, and surface network/provider failures. FastAPI exposes health, location-check and market-compare endpoints. The Python calculation engine combines APMC coordinates, MSAMB price observations and transport-cost estimates. The implementation and configuration evidence is in the project source and README [12].",
            "The architecture is request/response rather than event-stream based: the mobile app requests live comparison when the user submits; no continuous price polling or real-time market stream is implemented. The backend uses in-process caches for market prices and travel estimates. There is no shared application database, user identity provider, or durable transaction store. Map tile/style service and route providers are independent dependencies.",
        ), diagram="architecture"),
        SectionPage("4.2", "Data Flow Diagram — Level 0 (Context)", (
            "At context level, the farmer supplies crop, quantity, farm coordinates and vehicle-cost inputs to FARMPik. The system returns market options, reference prices and dates when available, distance and estimated transport expense, and any route or availability messages. MSAMB is the source of commodity market-price observations; OSRM supports backend distance estimates; Valhalla can provide separate interactive routes; OpenFreeMap serves map style/tiles.",
            "The DFD deliberately does not show a database actor because no shared application database is present. The APMC workbook is a deployed reference file and the two caches are process memory; neither is a durable store of user profiles, listings or transactions.",
        ), diagram="dfd0"),
        SectionPage("4.3", "Data Flow Diagram — Level 1", (
            "The level-1 decomposition begins with input capture and validation, followed by nearby APMC selection, market-price retrieval and calculation of transport-adjusted sale returns. The backend may retrieve road distances for candidates and adds geometry for selected results. The client renders the response and lets the user inspect a map or route. Errors from upstream systems are returned to the user as an explicit failure or no-data result rather than being converted to a fabricated market price.",
            "The location-check endpoint compares device coordinates against the APMC reference data using haversine distance and enforces a 180 km nearest-market coverage threshold. The comparison engine broadens the candidate search in stages (up to 180 km) until it finds priced markets or exhausts the search. Up to three result paths may be requested for map display by the API.",
        ), diagram="dfd1"),
        SectionPage("4.4", "Data Flow Diagram — Level 2: Market Comparison", (
            "The detailed comparison flow validates crop and vehicle parameters; reads and filters APMC records; prefilters candidates using straight-line haversine distance; requests OSRM route/table data; estimates road distance and duration; obtains MSAMB prices for the selected crop; merges prices with candidate APMCs; removes records without usable modal prices; computes round-trip transport-cost bounds; calculates revenue and return bounds; sorts the result; serializes finite JSON values; and sends the response.",
            "If OSRM is unavailable, the current calculation module falls back to aerial distance multiplied by a 1.3 road factor and returns a simple two-point path. The estimate is explicitly less reliable than a road route and may not correspond to a drivable route. Confidence in APMC coordinates also affects the transport-distance error margin: the code applies ±2 km midpoint for high confidence and ±4 km for lower confidence before doubling for a round trip.",
        ), diagram="dfd2"),
        SectionPage("4.5", "Entity Relationship Model (Conceptual)", (
            "The conceptual model identifies the records that a future persistent platform would need, not tables that exist in the current software. A FarmLocation is associated with a farmer identity in a future account service; CompareRequest contains the crop, quantity, location and vehicle assumptions; one CompareRequest can produce multiple MarketQuote observations; each market quote may carry price history and a route; future ProduceLot, BuyerRequirement, TransportRequest, Order and Settlement entities would require ownership, lifecycle and audit fields.",
            "Current Flutter types such as FarmLocation, Vehicle, MarketQuote, MarketLocation, RouteModel and SellingPlan are in-memory models used by screens and services. Server-side CompareRequest is a Pydantic request object, not a persisted entity. The following diagram is a documentation aid for future design and must not be interpreted as a deployed ER/database schema.",
        ), diagram="er"),
        SectionPage("4.6", "UML Use-Case and Sequence Diagrams", (
            "The primary actor is a farmer. The use case includes crop and quantity selection, location setting, vehicle cost entry, market comparison, inspection of returned market values, and optional route viewing. A buyer can interact with the local profile and requirement previews, but cannot currently receive a listing or submit an offer through a server. Transporter and FPO roles are future actors.",
            "The sequence diagram shows a user action travelling through Flutter UI and a Dart API service to FastAPI. The backend invokes the calculation engine, which queries MSAMB and route-distance providers. A validated response returns to the client and is displayed. The route-map interaction is a separate sequence that calls configured Valhalla from the mobile service and is not required to obtain market prices.",
        ), diagram="usecase"),
        SectionPage("4.7", "UML Sequence Diagram", (
            "The sequence ordering is important for traceability. The mobile app first validates locally and serializes the inputs. FastAPI validates request bounds, runs the blocking calculation in a worker thread, and calls market and routing functions. The API converts results to JSON-safe values and stamps fetched_at. The client decodes the JSON into MarketSearchResult and MarketQuote objects. Any non-200 response, timeout, malformed body or empty market array is surfaced as a typed or user-visible error.",
            "The route screen initiates its own request to Valhalla for the selected market, parses route geometry and instructions, and then renders alternative route models. It must handle an unset endpoint, invalid response, no drivable route, timeout and network failure. The route model and map rendering are renderer-independent at the service boundary.",
        ), diagram="sequence"),
        SectionPage("4.8", "UML Class Diagram and Component Diagram", (
            "The mobile domain layer uses models for crop, market, market location, selling plan, vehicle, route, route instruction and route coordinate. Service contracts abstract market, location and route operations. ProfitLossApiService owns HTTP encoding, timeout and response parsing; GeolocatorFarmLocationService manages permissions and GPS; ValhallaRoutingService manages route endpoint configuration and response parsing; VehicleCostService performs a client-side fuel estimate for route detail presentation.",
            "The backend components are the FastAPI adapter, Pydantic request schemas, profit-loss calculation module, market-rate module, travel-expense module and APMC workbook. This component arrangement separates web protocol handling from calculations but still relies on external source behavior and process-local caches. The current prototype screens are not backend components.",
        ), diagram="classes"),
        SectionPage("4.9", "Component Diagram", (
            "The component diagram emphasizes the service boundaries and providers. The app calls a configurable base API URL, with the deployed default documented as https://farmpik.onrender.com. The market API then retrieves external market data and travel estimates. Map rendering consumes the OpenFreeMap Liberty style and map data with required OpenStreetMap/OpenMapTiles attribution [5]. The optional route-details flow calls the configured Valhalla service separately [7].",
            "Operational readiness should include endpoint health checks, bounded timeouts, retry and backoff policies, provider monitoring, request correlation identifiers and an explicit API version strategy. Credentials, if later needed for a provider, belong in deployment secret management and must not be embedded in the mobile binary.",
        ), diagram="component"),
        SectionPage("4.10", "Deployment Diagram", (
            "The current deployment has a Flutter Android application on the user's device and a Python FastAPI service on Render. The backend deployment is defined in render.yaml, uses Python 3.12.8, installs backend/requirements.txt and serves Uvicorn behind the platform-provided port. The health path is /health. The free hosting plan may suspend during idle time, affecting cold-start latency.",
            "The service has no attached SQL database. The location workbook is packaged with the backend; the in-memory price and route caches are per process and volatile. Market data and maps depend on external providers. Interactive Valhalla routing is not hosted/configured in this repository. A production deployment should separate staging and production, define backup and recovery for any future persistent store, and test deployment health and rollback.",
        ), diagram="deployment"),
        SectionPage("4.11", "UML State-Machine Diagram", (
            "The main comparison state machine starts at Idle, collects user input, validates the request, and enters Loading while the market service runs. A successful response with at least one priced market enters Results. Empty price data, invalid/out-of-region input, provider failure, malformed response or timeout enters an Error/No-data state with a retry or correction path. Returning from results or changing inputs starts a new comparison.",
            "A location permission denial should not trap the user: the flow offers manual coordinates. An unset route provider should preserve the map markers while explaining that routing configuration is missing. In the future marketplace, lot and order states must be designed separately and must not reuse this UI-only state machine as a transaction record.",
        ), diagram="state"),
        SectionPage("4.12", "Calculation Design and Data Dictionary", (
            "For a selected market, estimated gross revenue is modal price per quintal multiplied by quantity in quintals. For an owned vehicle, estimated operating cost per kilometre is fuel price per litre divided by vehicle mileage in kilometres per litre. For a rented vehicle, the input rent per kilometre is used. Estimated transport expenditure applies to a round trip. The returned low/high transport bounds use a location-confidence road-distance margin; the indicative return bounds reverse the transport-cost bounds, while the average uses their midpoint.",
            "This calculation does not include any other cost or deduction and should be relabelled or clarified in user-facing content as “estimated sale return after transport” unless the project adds verified production and market charges. The computed values are estimates, not accounting advice. The separate route screen fuel estimate uses its selected route length and the same fuel-price defaults; it is not necessarily identical to the round-trip cost used to rank markets.",
        ), table=(
            ("Field", "Meaning / unit", "Source"),
            ("crop", "Commodity key/name", "User input mapped to backend crop master"),
            ("quantity_quintals", "Sale amount, quintals", "User input"),
            ("price_per_quintal_rs", "Modal price, rupees/quintal", "MSAMB observation"),
            ("distance_km", "Estimated one-way road distance, kilometres", "OSRM or fallback"),
            ("transport_cost_min/max_rs", "Estimated round-trip cost range, rupees", "Vehicle inputs + distance uncertainty"),
            ("net_profit_avg_rs", "Revenue less average transport estimate, rupees", "Calculated; excludes other costs"),
            ("fetched_at", "Response generation timestamp", "Backend UTC clock"),
        )),
    )),
    ("5", "Other Specifications", (
        SectionPage("5.1", "Advantages", (
            "The most important advantage is a single workflow that combines market-price observations and farmer-specific transport assumptions rather than presenting price alone. The result can rank markets by an indicative transport-adjusted return and disclose distance, cost range and source history. This can make comparison more consistent and reduce the arithmetic burden for a farmer with multiple possible destinations.",
            "The client-server boundary allows market-source integration to evolve separately from the Flutter UI. Typed Dart models, FastAPI request models and explicit error responses provide a foundation for testing. Route maps and location selection make spatial context visible. The interface is organized around agricultural categories and vehicle types, while the prototype forms explore the fields needed for future lot, buyer and transporter workflows.",
            "A further project benefit is extensibility: a properly governed backend can later add user accounts, regional data adapters, FPO aggregation, buyer demand and logistics coordination. Such scaling depends on demonstrated demand, reliable data rights, operational partners and user trust; it is not automatic from adding screens.",
        )),
        SectionPage("5.2", "Limitations", (
            "Market coverage is constrained to the available Maharashtra APMC dataset and returned MSAMB records. The price source is parsed from web content and can change. A 15-minute in-process cache can return an observation that is not the newest available, and cache state is not shared across instances. Candidate discovery and route calls depend on external network services. Render's free tier may sleep while idle.",
            "Transport costs are estimates based on fixed fuel-price defaults, user mileage or rent, round-trip assumption, approximate location-confidence margins, and a road fallback factor if OSRM is unavailable. They omit many real expenses. A market's modal price is not a guaranteed offer. The app does not verify crop quality, quantity, market opening, buyer demand, vehicle capacity, fees or settlement.",
            "There are no accounts, roles enforced by a server, shared data storage, published produce listings, live buyer matching, transaction orders, payment rails, settlement, dispute resolution or operational customer support. Profiles, lots and logistics entries are prototypes or session-only data. The interface and market service depend on internet access; current code has limited offline capability.",
        )),
        SectionPage("5.3", "Applications", (
            "Current application: farmer-facing market comparison and transport-cost planning for supported Maharashtra crop/market/location combinations. An academic demonstration can show input validation, provider integration, market ranking, route visualization and error handling using controlled test cases and clearly labelled data dates.",
            "Potential future applications, after the corresponding services exist, include FPO aggregation and lot preparation, buyer procurement requirements, transport quote comparison and shipment coordination, historical market analysis, regional market coverage, and a controlled marketplace pilot. Government and cooperative stakeholders could use aggregate trends only if data provenance, consent and privacy are addressed.",
            "The program does not currently implement agricultural scheme eligibility, weather forecasts, crop disease diagnosis, farm input sales, credit, insurance, certification or payments. These topics may be displayed as informational concepts but should not be described as active FARMPik services.",
        )),
        SectionPage("5.4", "Feasibility Study", (
            "Technical feasibility is high for the current market-comparison function: the mobile client, API adapter, price-source parser, APMC reference workbook and calculation flow exist. The remaining risks are data-source stability, price/market mapping correctness, route estimate accuracy, external provider limits and user comprehension. Technical feasibility of a complete transaction marketplace is moderate and depends on substantial new backend, data, security and operations work.",
            "Economic feasibility for an academic pilot is favorable because the stack is open-source and the current hosted API can use a low-cost deployment. Production costs will include dependable hosting, database and object storage, monitoring, data/provider agreements, support, verification, security testing, user training and payment/settlement operations if added. A free-tier prototype is not a production cost model.",
            "Operational feasibility is moderate: farmers may benefit from reduced calculation effort, but adoption requires local-language usability, field validation, source freshness, support processes and trust. Legal and compliance feasibility remains subject to review of MSAMB data use, mapping attribution, privacy and consumer/trade rules, and any future payment or marketplace obligations. This report is not legal advice.",
        ), table=(
            ("Feasibility dimension", "Assessment", "Evidence / condition"),
            ("Technical - current scope", "Feasible", "Flutter + FastAPI + MSAMB/APMC + transport estimate implemented"),
            ("Technical - marketplace", "Conditional", "Requires auth, persistent data, matching, lifecycle and security"),
            ("Economic - academic pilot", "Favorable", "Open-source stack and limited user cohort"),
            ("Economic - production", "Needs costing", "Reliable hosting, storage, operations, data rights, support"),
            ("Operational", "Moderate", "Requires farmer co-design, local language and data trust"),
            ("Legal/compliance", "Unverified", "Review data-source terms, privacy and transaction obligations"),
        )),
        SectionPage("5.5", "Business Approach and Sustainability", (
            "The appropriate initial business approach is a measured, partner-led pilot rather than a commission-driven marketplace. Begin with farmer groups/FPOs and a small set of supported markets; validate data quality and farmer decision value; provide the comparison tool without making income guarantees; and collect only the minimum feedback data required. Build partnerships with market authorities, farmer organisations and logistics providers before promising supply or demand liquidity.",
            "Potential long-term models for evaluation include a free farmer-facing comparison tool supported by institutional/FPO sponsorship; a buyer or logistics business subscription for verified procurement workflow tools; or optional, transparent fees for value-added transaction services after genuine matching and settlement are operational. Any fees must be disclosed before commitment, avoid disadvantaging small farmers, and be validated through user research. Do not monetize or share precise farm location/profile data without clear informed consent and safeguards.",
            "Key success measures should include successful live-price coverage by crop and district, data freshness, comparison completion rate, time to decision, estimate-versus-actual transport deviation, farmer-reported usefulness, repeat use, buyer response rate in a future pilot, completed deliveries and net realized returns after all deductions. A financial model should estimate cost per active user and support burden before expansion.",
        )),
        SectionPage("5.6", "Scalability and Risk Management", (
            "The Flutter client can be distributed across more devices with the same API contract. The stateless comparison endpoint can scale horizontally, but current process-local caches are duplicated across instances and the upstream MSAMB/OSRM services can become bottlenecks. A production design should use a shared cache with freshness metadata, bounded concurrency, request quotas, backoff/circuit breakers, asynchronous provider tasks where appropriate, and a provider data adapter that is resilient to source changes.",
            "Geographic scale requires verified market coordinates, crop/code mapping and provider coverage for each region. Data freshness and provider terms need monitoring. Persistent profiles, media and transactions require a managed database, object storage, backups, access controls, retention policies and migrations. Marketplace expansion also has a network-effect and trust challenge: acquisition of farmers, buyers and transporters must be balanced in each operating region.",
            "Principal risks are stale or mismapped prices, inaccurate cost assumptions, external provider outage, insecure handling of identity/location/media, false expectations created by prototype screens, and insufficient market liquidity. Mitigations include source/date disclosure, regression fixtures, conservative labels, staged feature flags, external service contracts, privacy-by-design, incident procedures and pilot gates. Expand one region/crop group at a time against measured service and user outcomes.",
        ), table=(
            ("Risk", "Impact", "Mitigation / control"),
            ("MSAMB page or mapping changes", "Wrong/missing comparisons", "Monitor parser, maintain fixtures, validate source and fail visibly"),
            ("OSRM / route provider outage", "Distance/route uncertainty", "Disclose fallback, bounded retry, alternate configured provider"),
            ("Stale price or cache", "Poor sale decision", "Show observed date, TTL, source, freshness monitoring"),
            ("Prototype mistaken for live transaction", "User trust / financial harm", "Label demo states; no success-shaped publish/order messages"),
            ("Personal location/media exposure", "Privacy harm", "Consent, minimization, access controls, deletion and no default sharing"),
            ("Scale increases upstream load", "Latency or provider blocking", "Shared caching, quotas, monitoring and approved data access"),
        )),
    )),
    ("6", "Conclusions and Future Work", (
        SectionPage("6.1", "Conclusion", (
            "FARMPik demonstrates a focused agricultural market decision-support workflow. The implemented mobile and backend components accept crop, quantity, location and vehicle-cost assumptions; retrieve available MSAMB market-price records; estimate transportation expenditure; and rank supported APMC markets by a transport-adjusted indicative return. Map and route components provide geographic context when their external services are available.",
            "The project is feasible as an academic prototype and a regionally constrained pilot, subject to reliable price-source access, validation of transport assumptions and usability testing. Its key limitation is important: the return calculation subtracts estimated transport only and is not a full farm-profit figure. It cannot guarantee the observed modal price as an offer or sale outcome.",
            "The repository also contains profile, lot, buyer and logistics interfaces that show a possible future supply-chain direction. These interactions are not backed by a shared database or transaction services, and must remain identified as prototypes. A credible Stage-I report and demonstration should make this boundary explicit, supply verified student/guide details, and append the institution's actual plagiarism-check report.",
        )),
        SectionPage("6.2", "Future Work and Roadmap", (
            "Near-term work should first improve correctness and evidence: create deterministic calculation tests, maintain fixtures for provider parsing, verify APMC/crop mappings with domain reviewers, confirm API limits and response schema, measure latency under warm and cold service conditions, and test GPS/manual location and error flows on supported devices. Update labels to distinguish estimated return from accounting profit and improve price freshness and route-fallback disclosure.",
            "The next product stage can conduct co-design sessions with farmers and FPOs; add multilingual and low-bandwidth usability; and run a consent-based pilot with no payments or binding marketplace claims. Before any profile or listing is persisted, implement secure sign-in, role and ownership enforcement, a managed relational store, secure image storage, privacy notices, data export/deletion and moderation workflows.",
            "Later stages may add buyer requirements and verified matching; transport-provider onboarding, capacity and quote workflows; order state and delivery proof; notifications; payment and settlement through a regulated provider; dispute and support processes; and regional expansion. Each stage requires a separate acceptance specification, partner validation, legal review and measurable go/no-go criteria.",
        ), bullets=(
            "Phase 1: stabilize price and transport calculations; validate data, interfaces and test coverage.",
            "Phase 2: farmer/FPO usability pilot with consent, localization and support; measure estimate accuracy.",
            "Phase 3: build secure, persistent profiles and verified produce listings after governance approval.",
            "Phase 4: add buyer and transporter matching with auditable offers, acceptance and delivery state.",
            "Phase 5: evaluate optional settlement/payment integration and scale only after regional service metrics pass.",
        )),
    )),
]


def front_matter(story):
    story.append(Spacer(1, 15 * mm))
    story.append(p("SAVITRIBAI PHULE PUNE UNIVERSITY", "FrontTitle"))
    story.append(Spacer(1, 13 * mm))
    story.append(p("A PRELIMINARY PROJECT REPORT", "FrontTitle"))
    story.append(p("ON", "FrontSmall"))
    story.append(Spacer(1, 4 * mm))
    story.append(p("FARMPik: A MOBILE-BASED AGRICULTURAL MARKET COMPARISON AND FARM-TO-MARKET LOGISTICS DECISION-SUPPORT SYSTEM", "FrontTitle"))
    story.append(Spacer(1, 12 * mm))
    story.append(p("Submitted by", "FrontSmall"))
    story.append(p("Student Name 1 — Seat No. __________<br/>Student Name 2 — Seat No. __________<br/>Student Name 3 — Seat No. __________<br/>Student Name 4 — Seat No. __________", "FrontSmall"))
    story.append(Spacer(1, 7 * mm))
    story.append(p("Under the guidance of<br/>Prof. ______________________________", "FrontSmall"))
    story.append(Spacer(1, 12 * mm))
    story.append(p("Department of Computer Engineering<br/>Modern Education Society’s Wadia College of Engineering<br/>19, Bund Garden, V. K. Joag Path, Pune–411 001<br/>Academic Year 2025–26", "FrontSmall"))
    story.append(PageBreak())

    story.append(p("CERTIFICATE", "ChapterTitle"))
    story.append(Spacer(1, 8 * mm))
    story.append(p("Modern Education Society’s Wadia College of Engineering<br/>19, Bund Garden, V. K. Joag Path, Pune–411 001", "FrontSmall"))
    story.append(Spacer(1, 14 * mm))
    story.append(p("This is to certify that the project entitled", "FrontSmall"))
    story.append(p("FARMPik: A MOBILE-BASED AGRICULTURAL MARKET COMPARISON AND FARM-TO-MARKET LOGISTICS DECISION-SUPPORT SYSTEM", "FrontTitle"))
    story.append(p("submitted by", "FrontSmall"))
    story.append(p("Student Name 1 — Exam No. __________<br/>Student Name 2 — Exam No. __________<br/>Student Name 3 — Exam No. __________<br/>Student Name 4 — Exam No. __________", "FrontSmall"))
    story.append(Spacer(1, 8 * mm))
    story.append(p("is a bonafide project work carried out under the supervision of Prof. ____________________ and submitted towards partial fulfilment of the requirements for the Bachelor of Engineering in Computer Engineering. This certificate is a draft for institutional review; signatures and approval must be completed by the college.", "BodyReport"))
    story.append(Spacer(1, 18 * mm))
    story.append(p("__________________________                         __________________________<br/>Project Guide                                                        Head of Department", "FrontSmall"))
    story.append(Spacer(1, 10 * mm))
    story.append(p("__________________________<br/>Principal", "FrontSmall"))
    story.append(Spacer(1, 10 * mm))
    story.append(p("Internal Examiner: ____________________          External Examiner: ____________________<br/>Place: Pune                                      Date: ____________________", "FrontSmall"))
    story.append(PageBreak())

    story.append(p("ACKNOWLEDGEMENT", "ChapterTitle"))
    story.append(p("We express our sincere gratitude to our project guide, Prof. ____________________, for guidance, constructive feedback and support throughout the planning and development of FARMPik. We thank the Head of the Department and the faculty of Computer Engineering at Modern Education Society’s Wadia College of Engineering for providing the academic environment and resources needed for this work.", "BodyReport"))
    story.append(p("We also acknowledge the public market information and open-source software projects referenced in this report. Their names and services are attributed in the references. The project team is responsible for validating data and complying with applicable source terms before any production deployment.", "BodyReport"))
    story.append(p("We thank farmers, farmer organisations, buyers and transport stakeholders who may contribute feedback during future user research. No field-trial outcome is claimed in this Stage-I report unless supported by evidence added to the final submission.", "BodyReport"))
    story.append(Spacer(1, 30 * mm))
    story.append(p("Student Names: __________________________________________", "FrontSmall"))
    story.append(PageBreak())

    story.append(p("ABSTRACT", "ChapterTitle"))
    story.append(p("Farmers compare agricultural markets using price, distance and transport cost, but these factors are often considered separately. FARMPik is a Flutter-based mobile decision-support prototype that combines crop and sale quantity, farm location, vehicle ownership and transport assumptions with available Maharashtra APMC price observations. A Python FastAPI backend uses MSAMB market-price information and APMC location data to calculate nearby market options and estimate round-trip transport expenditure. Results are ranked by an indicative sale return after estimated transport cost, with price dates, distance and cost ranges presented where available. MapLibre supports map display; OSRM is used for backend distance estimates, while optional interactive route alternatives require a separately configured Valhalla service.", "BodyReport"))
    story.append(p("The current system is a prototype, not a complete agricultural marketplace. It has no persistent user accounts or shared application database. Farmer and buyer profiles, produce listings, transport requests, order tracking, payment and settlement screens are local or informational prototypes and are not published to a service. The calculation excludes production, commission, market, handling, packaging, labour and other costs; therefore its output is an advisory transport-adjusted sale estimate, not guaranteed net profit. The project is technically feasible for a bounded Maharashtra market-comparison pilot. Future work should validate price-source coverage and transport assumptions, conduct farmer-centred usability trials, and add secure persistence and transaction services only after governance and operational requirements are met.", "BodyReport"))
    story.append(p("Keywords: agricultural markets, APMC, market price, transport cost, Flutter, FastAPI, farmer decision support, Maharashtra.", "NoIndent"))
    story.append(PageBreak())

    story.append(p("TABLE OF CONTENTS", "ChapterTitle"))
    toc = TableOfContents(formatter=display_page_number)
    toc.levelStyles = [styles["TOCHeading1"], styles["TOCHeading2"]]
    story.append(toc)
    story.append(PageBreak())

    story.append(p("LIST OF FIGURES", "ChapterTitle"))
    figure_index = TableOfContents(
        notifyKind="FigureEntry",
        formatter=display_page_number,
        dotsMinLevel=0,
    )
    figure_index.levelStyles = [styles["TOCHeading2"]]
    story.append(figure_index)
    story.append(PageBreak())

    story.append(p("LIST OF TABLES", "ChapterTitle"))
    table_index = TableOfContents(
        notifyKind="TableEntry",
        formatter=display_page_number,
        dotsMinLevel=0,
    )
    table_index.levelStyles = [styles["TOCHeading2"]]
    story.append(table_index)
    story.append(PageBreak())

    story.append(p("LIST OF ABBREVIATIONS", "ChapterTitle"))
    story.append(make_table((
        ("Abbreviation", "Expansion"),
        ("APMC", "Agricultural Produce Market Committee"),
        ("API", "Application Programming Interface"),
        ("CORS", "Cross-Origin Resource Sharing"),
        ("DFD", "Data Flow Diagram"),
        ("FPO", "Farmer Producer Organisation"),
        ("GPS / GNSS", "Global Positioning System / Global Navigation Satellite System"),
        ("HORECA", "Hotels, Restaurants and Catering"),
        ("HTTP / HTTPS", "Hypertext Transfer Protocol / Secure HTTP"),
        ("MSAMB", "Maharashtra State Agricultural Marketing Board"),
        ("OSRM", "Open Source Routing Machine"),
        ("REST", "Representational State Transfer"),
        ("SRS", "Software Requirements Specification"),
        ("UML", "Unified Modeling Language"),
        ("UTC", "Coordinated Universal Time"),
    )))
    story.append(PageBreak())


def add_references_and_appendix(story):
    story.append(PageBreak())
    story.append(p("CHAPTER 7  REFERENCES", "ChapterTitle"))
    references = (
        "[1] Flutter, “Flutter documentation,” https://docs.flutter.dev/ (accessed 8 December 2026).",
        "[2] FastAPI, “FastAPI documentation,” https://fastapi.tiangolo.com/ (accessed 8 December 2026).",
        "[3] Maharashtra State Agricultural Marketing Board, official website and APMC price information, https://www.msamb.com/ (accessed 8 December 2026). Price records are fetched by the project backend; source availability and terms must be verified before production use.",
        "[4] Project OSRM, “OSRM API documentation,” https://project-osrm.org/docs/ (accessed 8 December 2026). The project currently calls the public OSRM routing endpoint for market-distance estimates.",
        "[5] OpenStreetMap contributors, “Copyright and attribution,” https://www.openstreetmap.org/copyright (accessed 8 December 2026).",
        "[6] MapLibre, “MapLibre Native documentation,” https://maplibre.org/maplibre-native/ (accessed 8 December 2026).",
        "[7] Valhalla, “Valhalla routing documentation,” https://valhalla.github.io/valhalla/ (accessed 8 December 2026). Interactive routing is only available when a Valhalla endpoint is configured.",
        "[8] Android Developers, “Request location permissions,” https://developer.android.com/develop/sensors-and-location/location/permissions (accessed 8 December 2026).",
        "[9] Python Software Foundation, “Python documentation,” https://docs.python.org/3/ (accessed 8 December 2026).",
        "[10] pandas development team, “pandas documentation,” https://pandas.pydata.org/docs/ (accessed 8 December 2026).",
        "[11] Render, “Web services,” https://render.com/docs/web-services (accessed 8 December 2026). Deployment settings are defined in the project’s render.yaml.",
        "[12] FARMPik project repository, README.md, pubspec.yaml, backend/api.py, backend/ProfitLoss/ and lib/ source files (repository examined 8 December 2026). These files are the primary evidence for current implementation status and configuration.",
    )
    for reference in references:
        story.append(p(reference, "NoIndent"))
        story.append(Spacer(1, 7))
    story.append(PageBreak())
    story.append(p("APPENDIX A: PLAGIARISM CHECK REPORT", "ChapterTitle"))
    story.append(p("The institution requires the official plagiarism/similarity report to be attached to the submitted project report. No similarity-check result was provided with the repository or source material. This appendix is therefore intentionally a placeholder and is not a plagiarism certificate or a claim of a particular similarity percentage.", "BodyReport"))
    story.append(p("Insert the institution-approved originality report here before final submission. Ensure that the project title, student names, report version and generated report date match the final submission. Follow the department's rules for acceptable similarity and citation.", "BodyReport"))
    story.append(Spacer(1, 20 * mm))
    story.append(p("OFFICIAL REPORT TO BE INSERTED", "FrontTitle"))


def build():
    story = []
    front_matter(story)
    for number, title, pages in CHAPTERS:
        chapter_story(number, title, pages, story)
    add_references_and_appendix(story)
    doc = ReportDoc(str(OUTPUT))
    doc.multiBuild(
        story,
        maxPasses=6,
        canvasmaker=lambda *args, **kwargs: NumberedCanvas(
            *args, report_doc=doc, **kwargs
        ),
    )


def display_page_number(page_number: int) -> str:
    body_start = CURRENT_BODY_START_PAGE
    if body_start and page_number >= body_start:
        return str(page_number - body_start + 1)
    return _roman(max(page_number - 1, 1))


class NumberedCanvas(__import__("reportlab.pdfgen.canvas", fromlist=["Canvas"]).Canvas):
    def __init__(self, *args, report_doc=None, **kwargs):
        super().__init__(*args, **kwargs)
        self._saved_page_states = []
        self._report_doc = report_doc

    def showPage(self):
        self._saved_page_states.append(dict(self.__dict__))
        self._startPage()

    def save(self):
        page_count = len(self._saved_page_states)
        for state in self._saved_page_states:
            self.__dict__.update(state)
            page_number = self._pageNumber
            if page_number > 1:
                self.saveState()
                self.setFillColor(MID_GREY)
                self.setFont(FONT, 10)
                self.drawCentredString(A4[0] / 2, 37, FOOTER)
                body_start = getattr(self._report_doc, "body_start_page", None)
                if body_start and page_number >= body_start:
                    label = str(page_number - body_start + 1)
                else:
                    label = _roman(max(page_number - 1, 1))
                self.drawCentredString(A4[0] / 2, 19, label)
                self.restoreState()
            super().showPage()
        super().save()


if __name__ == "__main__":
    build()
