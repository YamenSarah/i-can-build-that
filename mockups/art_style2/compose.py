"""Join each style's three renders into one phone-friendly picture. Usage: compose.py <renders> <out>"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FONTS = Path("/usr/share/fonts/opentype/inter")
STYLES = {
    "day": ("D", "Realistic, morning light"),
    "night": ("E", "Realistic, night shift"),
    "blueprint": ("F", "Living blueprint"),
    "ink": ("G", "Architect's watercolor"),
}
source, out = Path(sys.argv[1]), Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
INK, PAPER = "#1d2530", "#f7f5f0"
big = ImageFont.truetype(str(FONTS / "Inter-Bold.otf"), 68)
small = ImageFont.truetype(str(FONTS / "Inter-SemiBold.otf"), 40)
for style, (letter, title) in STYLES.items():
    page = Image.new("RGB", (1440, 2376), PAPER)
    draw = ImageDraw.Draw(page)
    draw.ellipse((32, 24, 128, 120), fill=INK)
    draw.text((80, 72), letter, font=big, fill=PAPER, anchor="mm")
    draw.text((156, 72), title, font=big, fill=INK, anchor="lm")
    for view, at, size, words in [
        ("hero", (0, 144), (1440, 1560), None),
        ("close", (0, 1720), (712, 640), "Header up close"),
        ("weight", (728, 1720), (712, 640), "Weight view"),
    ]:
        shot = Image.open(source / f"{style}_{view}.png").convert("RGB")
        page.paste(shot.resize(size, Image.LANCZOS), at)
        if words:
            wide = draw.textlength(words, font=small)
            box = (at[0] + 16, at[1] + 16, at[0] + 56 + wide, at[1] + 84)
            draw.rounded_rectangle(box, 14, fill=PAPER)
            draw.text((at[0] + 36, at[1] + 50), words, font=small, fill=INK, anchor="lm")
    page.save(out / f"{letter}-{style}.jpg", quality=93)
