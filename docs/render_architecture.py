"""Render the editable FARMPik architecture diagram to its PNG preview."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parent
image = Image.new("RGB", (1200, 920), "#101225")
draw = ImageDraw.Draw(image)
font_dir = Path(r"C:\Windows\Fonts")


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    name = "segoeuib.ttf" if bold else "segoeui.ttf"
    return ImageFont.truetype(str(font_dir / name), size)


def box(coords, fill="#1B1E36", outline="#45415F", radius=18, width=2):
    draw.rounded_rectangle(coords, radius=radius, fill=fill, outline=outline, width=width)


def label(x, y, text, size=18, color="#F6F3FF", bold=False, anchor="mm"):
    draw.text((x, y), text, font=font(size, bold), fill=color, anchor=anchor)


label(600, 48, "FARMPik SYSTEM ARCHITECTURE", 30, bold=True)
label(600, 80, "Mobile experience · backend services · data and integrations", 15, "#999BB5")
label(600, 118, "LAYER 1 · MOBILE APPLICATION", 14, "#999BB5", True)
box((220, 138, 980, 343), "#24213E", "#9875FF", 22)
label(600, 178, "FARMPik Mobile App", 24, bold=True)
label(600, 207, "Flutter + Dart", 16, "#C5B8FF")
for x, title, detail in [(246, "Screens", "Crop · market · profit"), (421, "Widgets", "Reusable UI"), (596, "User Inputs", "Farm · crop · vehicle"), (771, "Service Layer", "API · GPS · routes")]:
    box((x, 249, x + (183 if title == "Service Layer" else 158), 314), "#101225", "#39334F", 12, 1)
    label(x + (91 if title == "Service Layer" else 79), 272, title, 16)
    label(x + (91 if title == "Service Layer" else 79), 296, detail, 11, "#AAA9C1")
draw.line((600, 344, 600, 402), fill="#9875FF", width=3)
draw.polygon([(600, 344), (594, 355), (606, 355)], fill="#9875FF")
draw.polygon([(600, 402), (594, 391), (606, 391)], fill="#9875FF")
label(674, 374, "REST / HTTPS", 13, "#C5B8FF", True)
label(600, 426, "LAYER 2 · BACKEND SERVER", 14, "#999BB5", True)
box((300, 443, 900, 631), "#1B1E36", "#9875FF", 22)
label(600, 481, "FARMPik Backend", 24, bold=True)
label(600, 508, "Python + FastAPI", 16, "#C5B8FF")
for x, title in [(331, "REST APIs"), (523, "Business Logic"), (715, "Calculations")]:
    box((x, 550, x + 155, 603), "#101225", "#393B56", 11, 1)
    label(x + 77, 577, title, 16)
draw.line((463, 631, 463, 688, 317, 688, 317, 714), fill="#72D6A0", width=3)
draw.line((737, 631, 737, 688, 883, 688, 883, 714), fill="#72D6A0", width=3)
for x, y in [(317, 718), (883, 718)]:
    draw.polygon([(x, y), (x - 6, y - 11), (x + 6, y - 11)], fill="#72D6A0")
label(600, 689, "LAYER 3 · DATA & EXTERNAL INTEGRATIONS", 14, "#999BB5", True)
box((90, 718, 545, 868), "#1B2630", "#72D6A0", 20)
label(317, 756, "Database", 23, bold=True)
label(317, 793, "PostgreSQL / Supabase", 17)
label(317, 827, "Farm · crop · market · selling plan data", 13, "#AAA9C1")
box((655, 718, 1110, 868), "#1B2630", "#72D6A0", 20)
label(882, 756, "External APIs", 23, bold=True)
for x, text in [(743, "Maps"), (882, "GPS"), (1021, "Market\nprices")]:
    box((x - 56, 781, x + 56, 833), "#101225", "#393B56", 10, 1)
    if "\n" in text:
        label(x, 797, "Market", 15)
        label(x, 818, "prices", 12, "#AAA9C1")
    else:
        label(x, 807, text, 16)

image.save(ROOT / "farmpik_architecture.png", optimize=True)
