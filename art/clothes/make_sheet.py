"""Joins an outfit's renders into <prefix>_sheet.png (front / three-quarter / back) and, when
the side and top renders exist, <prefix>_check.png (side / top, used to check coverage).
The individual renders are removed. Usage: python make_sheet.py F3_Brawler"""

import sys
from pathlib import Path

from PIL import Image

folder = Path(__file__).resolve().parent
prefix = sys.argv[1]


def join(names, out_name):
    paths = [folder / f"_{prefix}_{n}.png" for n in names]
    paths = [p for p in paths if p.exists()]
    if not paths:
        return
    images = [Image.open(p).convert("RGB") for p in paths]
    sheet = Image.new("RGB", (sum(i.width for i in images), images[0].height))
    x = 0
    for image in images:
        sheet.paste(image, (x, 0))
        x += image.width
    sheet.save(folder / out_name)
    for p in paths:
        p.unlink()
    print("saved", folder / out_name)


join(("front", "three_quarter", "back"), f"{prefix}_sheet.png")
join(("side", "top"), f"{prefix}_check.png")
