"""Race emblems for the race screen: white line art on transparent background (the UI tints
them, dim bronze when idle and gold when chosen). Renders SVG -> PNG with headless Edge,
like art/faces/generate_faces.py, plus a preview sheet on the game's dark background.

Run:  python art/races/symbols.py
Out:  art/races/symbols/svg/*.svg, art/races/export/symbols/*.png (upload folder),
      art/races/symbols/preview.png
"""

from __future__ import annotations

import math
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent
SVG_DIR = ROOT / "symbols" / "svg"
PNG_DIR = ROOT / "export" / "symbols"
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
SIZE = 256
W = "#ffffff"
STROKE = 10


def svg(body: str, defs: str = "") -> str:
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE}" height="{SIZE}" viewBox="0 0 256 256">'
            f"<defs>{defs}</defs>{body}</svg>")


def leaf(cx, cy, length, width, angle_deg, fill=W):
    """Pointed leaf centered at (cx, cy), long axis along angle."""
    a = math.radians(angle_deg)
    dx, dy = math.cos(a) * length / 2, math.sin(a) * length / 2
    nx, ny = -math.sin(a) * width, math.cos(a) * width
    x0, y0, x1, y1 = cx - dx, cy - dy, cx + dx, cy + dy
    return (f'<path d="M {x0:.1f} {y0:.1f} Q {cx + nx:.1f} {cy + ny:.1f} {x1:.1f} {y1:.1f} '
            f'Q {cx - nx:.1f} {cy - ny:.1f} {x0:.1f} {y0:.1f} Z" fill="{fill}"/>')


def laurel_branch(side):
    """A branch arcing from the bottom center up one side, leaves pointing up the arc."""
    parts = []
    cx, cy, r = 128, 132, 92
    pts = []
    for i in range(9):
        t = math.radians(100 + i * 13) if side < 0 else math.radians(80 - i * 13)
        pts.append((cx + r * math.cos(t), cy + r * math.sin(t)))
    d = "M " + " L ".join(f"{x:.1f} {y:.1f}" for x, y in pts)
    parts.append(f'<path d="{d}" fill="none" stroke="{W}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>')
    for i, (x, y) in enumerate(pts[1:], 1):
        t = math.atan2(y - cy, x - cx)
        tangent = math.degrees(t) + (-90 if side > 0 else 90)  # up along the arc
        for k in (-1, 1):
            off = math.radians(math.degrees(t))
            ox, oy = 11 * k * math.cos(off), 11 * k * math.sin(off)
            parts.append(leaf(x + ox, y + oy, 30 - i * 1.2, 7, tangent + k * 28 * (1 if side > 0 else -1)))
    return "".join(parts)


def human():
    sword = (
        f'<path d="M 128 22 L 141 48 L 141 164 L 115 164 L 115 48 Z" fill="{W}"/>'
        f'<rect x="84" y="164" width="88" height="14" rx="7" fill="{W}"/>'
        f'<rect x="121" y="178" width="14" height="34" fill="{W}"/>'
        f'<circle cx="128" cy="222" r="11" fill="{W}"/>'
    )
    # a dark line down the blade (fuller) cut with a mask
    defs = ('<mask id="m"><rect width="256" height="256" fill="white"/>'
            '<path d="M 128 52 L 128 156" stroke="black" stroke-width="5" stroke-linecap="round"/>'
            '<path d="M 70 158 L 186 158 L 186 222 L 70 222 Z" fill="black"/></mask>'
            '<mask id="b"><rect width="256" height="256" fill="white"/>'
            '<path d="M 128 52 L 128 156" stroke="black" stroke-width="5" stroke-linecap="round"/></mask>')
    wreath = f'<g mask="url(#m)">{laurel_branch(-1)}{laurel_branch(1)}</g>'
    return svg(f'{wreath}<g mask="url(#b)">{sword}</g>', defs)


def elf():
    defs = ('<mask id="moon"><rect width="256" height="256" fill="black"/>'
            '<circle cx="118" cy="128" r="100" fill="white"/>'
            '<circle cx="158" cy="112" r="88" fill="black"/></mask>'
            '<mask id="rib"><rect width="256" height="256" fill="white"/>'
            '<path d="M 112 186 Q 146 132 180 76" stroke="black" stroke-width="5" fill="none" stroke-linecap="round"/>'
            + "".join(f'<path d="M {112 + 68 * t:.1f} {186 - 110 * t:.1f} l {s * 18:.1f} {-14 if s > 0 else -6}" '
                      f'stroke="black" stroke-width="4" stroke-linecap="round"/>'
                      for t in (0.3, 0.48, 0.66) for s in (1, -1)) +
            '</mask>')
    moon = f'<rect width="256" height="256" fill="{W}" mask="url(#moon)"/>'
    leaf_shape = (f'<g mask="url(#rib)"><path d="M 104 198 Q 112 120 186 64 Q 196 150 104 198 Z" fill="{W}"/>'
                  f'<path d="M 104 198 L 94 214" stroke="{W}" stroke-width="6" stroke-linecap="round"/></g>')
    return svg(moon + leaf_shape, defs)


def dwarf():
    hammer = (f'<path d="M 78 40 L 178 40 L 186 50 L 186 78 L 178 88 L 78 88 L 70 78 L 70 50 Z" fill="{W}"/>'
              f'<rect x="120" y="88" width="16" height="140" rx="4" fill="{W}"/>'
              f'<rect x="114" y="200" width="28" height="10" rx="3" fill="{W}"/>')
    defs = ('<mask id="m"><rect width="256" height="256" fill="white"/>'
            '<path d="M 78 40 L 178 40 L 186 50 L 186 78 L 178 88 L 78 88 L 70 78 L 70 50 Z" fill="black" stroke="black" stroke-width="16"/>'
            '<rect x="120" y="88" width="16" height="140" fill="black" stroke="black" stroke-width="16"/></mask>'
            '<mask id="h"><rect width="256" height="256" fill="white"/>'
            '<path d="M 128 48 L 128 80" stroke="black" stroke-width="4"/>'
            '<path d="M 84 52 L 84 76 M 172 52 L 172 76" stroke="black" stroke-width="4" stroke-linecap="round"/></mask>')
    mountains = (f'<path d="M 18 222 L 84 122 L 112 156 L 150 98 L 238 222 Z" fill="none" stroke="{W}" '
                 f'stroke-width="{STROKE}" stroke-linejoin="round"/>'
                 f'<path d="M 66 150 L 84 122 L 100 142 L 90 136 L 80 146 Z" fill="{W}"/>'
                 f'<path d="M 130 128 L 150 98 L 174 134 L 160 124 L 148 134 L 140 124 Z" fill="{W}"/>')
    return svg(f'<g mask="url(#m)">{mountains}</g><g mask="url(#h)">{hammer}</g>', defs)


def dragonborn():
    defs = ('<mask id="iris"><rect width="256" height="256" fill="black"/>'
            '<circle cx="128" cy="140" r="40" fill="white"/>'
            '<path d="M 128 104 Q 142 140 128 176 Q 114 140 128 104 Z" fill="black"/></mask>')
    eye = (f'<path d="M 22 140 Q 128 50 234 140 Q 128 222 22 140 Z" fill="none" stroke="{W}" '
           f'stroke-width="{STROKE}" stroke-linejoin="round"/>'
           f'<rect width="256" height="256" fill="{W}" mask="url(#iris)"/>')
    # four straight spikes over the brow, symmetric, each standing square on the lid's curve
    # (isosceles, along the lid's outward normal), the middle two taller
    p0, c, p2 = (22, 140), (128, 50), (234, 140)
    spikes = ""
    for t, height in ((0.2, 30), (0.4, 44), (0.6, 44), (0.8, 30)):
        x = (1 - t) ** 2 * p0[0] + 2 * t * (1 - t) * c[0] + t * t * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * t * (1 - t) * c[1] + t * t * p2[1]
        dx = 2 * (1 - t) * (c[0] - p0[0]) + 2 * t * (p2[0] - c[0])
        dy = 2 * (1 - t) * (c[1] - p0[1]) + 2 * t * (p2[1] - c[1])
        n = math.hypot(dx, dy)
        tx, ty = dx / n, dy / n          # along the lid
        nx, ny = ty, -tx                 # outward (up)
        bx, by = x + nx * 9, y + ny * 9  # base sits just off the lid's stroke
        half = 12
        spikes += (f'<path d="M {bx - tx * half:.1f} {by - ty * half:.1f} L {bx + nx * height:.1f} {by + ny * height:.1f} '
                   f'L {bx + tx * half:.1f} {by + ty * half:.1f} Z" fill="{W}"/>')
    scales = "".join(f'<path d="M {x - 16} {y} Q {x} {y + 18} {x + 16} {y}" fill="none" stroke="{W}" stroke-width="6" stroke-linecap="round"/>'
                     for x, y in ((96, 206), (128, 214), (160, 206), (112, 230), (144, 230)))
    return svg(eye + spikes + scales, defs)


def celestial():
    parts = [f'<ellipse cx="128" cy="44" rx="46" ry="15" fill="none" stroke="{W}" stroke-width="9"/>']
    for side in (-1, 1):
        root = (128 + side * 16, 156)
        # upswept wing: primaries fan from up-out (longest) to down-out (shortest); coverts
        # sit closer to the root in the same fan
        for count, longest, shortest, width, reach in ((7, 118, 56, 12, 8), (5, 64, 38, 11, 2)):
            for i in range(count):
                t = i / (count - 1)
                ang = 222 - t * 66                            # degrees in SVG space (y down)
                length = longest + (shortest - longest) * t
                a = math.radians(ang if side < 0 else 180 - ang)
                d = length / 2 + reach
                parts.append(leaf(root[0] + math.cos(a) * d, root[1] + math.sin(a) * d, length, width, math.degrees(a)))
    star = "".join(
        f'<path d="M 128 {150 - r} L {128 + w} 150 L 128 {150 + r} L {128 - w} 150 Z" fill="{W}"/>'
        f'<path d="M {128 - r} 150 L 128 {150 - w} L {128 + r} 150 L 128 {150 + w} Z" fill="{W}"/>'
        for r, w in ((30, 7),)
    )
    return svg("".join(parts) + star)


SYMBOLS = {"Human": human, "Elf": elf, "Dwarf": dwarf, "Dragonborn": dragonborn, "Celestial": celestial}


def render(svg_path: Path, png_path: Path, size=(SIZE, SIZE)):
    subprocess.run(
        [EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--window-size={size[0]},{size[1]}",
         "--default-background-color=00000000", f"--screenshot={png_path}", svg_path.as_uri()],
        check=True, capture_output=True, timeout=60,
    )


def main():
    SVG_DIR.mkdir(parents=True, exist_ok=True)
    PNG_DIR.mkdir(parents=True, exist_ok=True)
    for name, build in SYMBOLS.items():
        path = SVG_DIR / f"Race_{name}.svg"
        path.write_text(build(), encoding="utf-8")
        render(path, PNG_DIR / f"Race_{name}.png")
        print("rendered", name)
    # preview: dim and lit rows on the race screen's dark background
    cells = []
    for row, color in enumerate(("#6e5638", "#e0b45c")):
        for i, (name, build) in enumerate(SYMBOLS.items()):
            art = build().replace(W, color).replace(f'width="{SIZE}" height="{SIZE}"', 'width="160" height="160"', 1)
            art = art.replace('id="', f'id="{name}{row}').replace("url(#", f"url(#{name}{row}")
            cells.append(f'<div style="position:absolute;left:{20 + i * 180}px;top:{20 + row * 180}px">{art}</div>')
    html = ROOT / "symbols" / "preview.html"
    html.write_text(f'<html><body style="margin:0;background:#0c0a09">{"".join(cells)}</body></html>', encoding="utf-8")
    render(html, ROOT / "symbols" / "preview.png", (920, 380))
    print("preview", ROOT / "symbols" / "preview.png")


if __name__ == "__main__":
    main()
