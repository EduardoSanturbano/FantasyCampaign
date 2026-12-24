"""Packs art/icons/out/*.png (rendered by actions.py) into the atlas art/icons/export/ActionIcons.png
(8 columns of 128 px cells, ids in alphabetical order) and prints the CELLS table for
src/shared/ActionIcons.luau."""
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent
CELL, COLS = 128, 8
icons = sorted(p for p in (HERE / "out").glob("*.png") if not p.name.startswith("_"))
rows = (len(icons) + COLS - 1) // COLS
atlas = Image.new("RGBA", (CELL * COLS, CELL * rows), (0, 0, 0, 0))
lines = []
for i, p in enumerate(icons):
    x, y = (i % COLS) * CELL, (i // COLS) * CELL
    atlas.paste(Image.open(p).convert("RGBA").resize((CELL, CELL), Image.LANCZOS), (x, y))
    lines.append(f"\t{p.stem} = {{ {x}, {y} }},")
atlas.save(HERE / "export" / "ActionIcons.png")
(HERE / "export" / "atlas_positions.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
print(f"{len(icons)} icons, {COLS}x{rows}")
print("\n".join(lines))
