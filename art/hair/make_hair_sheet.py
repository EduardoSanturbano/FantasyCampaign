"""Combines a hairstyle's renders into <prefix>_sheet.png (two rows) and removes the temporaries.

    python art/hair/make_hair_sheet.py H_F1
"""

import sys
from pathlib import Path

from PIL import Image

prefix = sys.argv[1]
here = Path(__file__).parent
rows = [["front", "three_quarter", "side", "back"], ["closeup", "front_Black", "front_Blond", "front_Ash"]]
imgs = [[Image.open(here / f"_{prefix}_{n}.png") for n in row] for row in rows]
w = max(sum(i.width for i in row) for row in imgs)
h = sum(row[0].height for row in imgs)
sheet = Image.new("RGB", (w, h), (120, 120, 120))
y = 0
for row in imgs:
    x = 0
    for im in row:
        sheet.paste(im, (x, y))
        x += im.width
    y += row[0].height
sheet.thumbnail((2400, 2400))
sheet.save(here / f"{prefix}_sheet.png")
for row in rows:
    for n in row:
        (here / f"_{prefix}_{n}.png").unlink()
print("saved", here / f"{prefix}_sheet.png")
