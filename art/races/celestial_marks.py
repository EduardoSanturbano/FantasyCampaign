"""Celestial mana marks: a face decal layer (512x512, white on transparent, same frame as the face
decals in art/faces) drawn over any face. In game it is both the color map and the emissive mask,
so the lines glow (EmissiveTint = mana blue).

Face frame (after the faces' 1.5x feature scale around (256, 265)): eye centers at x 157 / 355,
y 216; brows near y 161; the face spans roughly y 60..440.

Run:  python art/races/celestial_marks.py
Out:  art/races/export/faces/Celestial_Marks.png and art/races/symbols/marks_preview.png
"""

from __future__ import annotations

import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "export" / "faces"
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
FACES = ROOT.parent / "faces" / "png"
W = "#ffffff"


def marks_svg(color=W) -> str:
    parts = []
    # forehead: a small four-pointed star with two thin arcs opening from it like wings
    cx, cy = 256, 92
    parts.append(f'<path d="M {cx} {cy - 22} L {cx + 7} {cy} L {cx} {cy + 22} L {cx - 7} {cy} Z" fill="{color}"/>')
    parts.append(f'<path d="M {cx - 18} {cy} L {cx} {cy - 6} L {cx + 18} {cy} L {cx} {cy + 6} Z" fill="{color}"/>')
    for s in (-1, 1):
        parts.append(f'<path d="M {cx + s * 16} {cy + 6} Q {cx + s * 52} {cy + 22} {cx + s * 84} {cy + 8}" '
                     f'fill="none" stroke="{color}" stroke-width="5" stroke-linecap="round"/>')
        parts.append(f'<circle cx="{cx + s * 96}" cy="{cy + 2}" r="4.5" fill="{color}"/>')
    # cheekbones: a thin arc of light from under the outer half of each eye up to the temple, a dot
    # at each end (a tattoo of light, not tears)
    for s in (-1, 1):
        x0, x1 = 256 + s * 96, 256 + s * 170
        parts.append(f'<path d="M {x0} 256 Q {256 + s * 150} 268 {x1} 222" fill="none" stroke="{color}" '
                     f'stroke-width="5" stroke-linecap="round"/>')
        parts.append(f'<circle cx="{x1 + s * 4}" cy="208" r="4.5" fill="{color}"/>')
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">'
            + "".join(parts) + "</svg>")


def render(src: Path, png: Path, size=(512, 512)):
    subprocess.run([EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--window-size={size[0]},{size[1]}",
                    "--default-background-color=00000000", f"--screenshot={png}", src.as_uri()],
                   check=True, capture_output=True, timeout=60)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    svg = ROOT / "symbols" / "svg" / "Celestial_Marks.svg"
    svg.write_text(marks_svg(), encoding="utf-8")
    render(svg, OUT / "Celestial_Marks.png")
    # preview: two faces on a celestial skin, marks in mana blue
    cells = []
    for i, face in enumerate(("M_Stoic", "F_Serene")):
        layers = "".join(f'<img src="{(FACES / f"{face}_{l}.png").as_uri()}" style="position:absolute;left:0;top:0;width:400px">'
                         for l in ("Base", "Iris", "Ink"))
        marks = marks_svg("#9fdcff").replace('width="512" height="512"', 'width="400" height="400"', 1)
        cells.append(f'<div style="position:absolute;left:{20 + i * 420}px;top:20px;width:400px;height:400px;'
                     f'background:#c6daf0;border-radius:60px">{layers}<div style="position:absolute;left:0;top:0">{marks}</div></div>')
    html = ROOT / "symbols" / "marks_preview.html"
    html.write_text(f'<html><body style="margin:0;background:#0c0a09">{"".join(cells)}</body></html>', encoding="utf-8")
    render(html, ROOT / "symbols" / "marks_preview.png", (860, 440))
    print("done")


if __name__ == "__main__":
    main()
