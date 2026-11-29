"""Joins the front / three-quarter / back renders of an outfit into <prefix>_sheet.png
and removes the individual renders. Usage: python make_sheet.py M2_Shepherd"""

import sys
from pathlib import Path

from PIL import Image

folder = Path(__file__).resolve().parent
prefix = sys.argv[1]
parts = [folder / f"_{prefix}_{name}.png" for name in ("front", "three_quarter", "back")]
images = [Image.open(p).convert("RGB") for p in parts]
sheet = Image.new("RGB", (sum(i.width for i in images), images[0].height))
x = 0
for image in images:
    sheet.paste(image, (x, 0))
    x += image.width
sheet.save(folder / f"{prefix}_sheet.png")
for p in parts:
    p.unlink()
print("saved", folder / f"{prefix}_sheet.png")
