"""Generates the character face decals (manga ink style) as SVG, renders them to PNG
with headless Edge, and builds a preview sheet.

Faces are 512x512 transparent decals for the front of the R6 head. Facial hair is drawn
in white on separate layers so the game can tint it with the hair color (Decal.Color3).

Run:  python art/faces/generate_faces.py
"""

from __future__ import annotations

import math
import random
import subprocess
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parent
SVG_DIR = ROOT / "svg"
PNG_DIR = ROOT / "png"
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"

SIZE = 512
FEATURE_SCALE = 1.5
INK = "#1c1411"
SCLERA = "#efe8df"
IRIS = "#2b1d16"

# ---------------------------------------------------------------- brush helpers


def catmull(points: list[tuple[float, float]], samples: int = 48) -> list[tuple[float, float]]:
    """Smooth curve through the given points (Catmull-Rom)."""
    if len(points) < 3:
        (x0, y0), (x1, y1) = points
        return [(x0 + (x1 - x0) * i / samples, y0 + (y1 - y0) * i / samples) for i in range(samples + 1)]
    pts = [points[0]] + points + [points[-1]]
    out = []
    segments = len(points) - 1
    per = max(4, samples // segments)
    for s in range(segments):
        p0, p1, p2, p3 = pts[s], pts[s + 1], pts[s + 2], pts[s + 3]
        for i in range(per):
            t = i / per
            t2, t3 = t * t, t * t * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            out.append((x, y))
    out.append(points[-1])
    return out


def stroke(points, width, taper=(0.4, 0.4), color=INK, opacity=1.0, samples=48) -> str:
    """A brush stroke: a filled shape around the curve whose width tapers at the ends.
    `width` is a number or a function of t (0..1 along the stroke)."""
    pts = catmull(points, samples)
    left, right = [], []
    last = len(pts) - 1
    for i, (x, y) in enumerate(pts):
        t = i / last
        x0, y0 = pts[max(i - 1, 0)]
        x1, y1 = pts[min(i + 1, last)]
        dx, dy = x1 - x0, y1 - y0
        length = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / length, dx / length
        w = width(t) if callable(width) else width
        a, b = taper
        f = 1.0
        if a > 0 and t < a:
            f = (t / a) ** 0.65
        if b > 0 and t > 1 - b:
            f = min(f, ((1 - t) / b) ** 0.65)
        half = max(w * f / 2, 0.25)
        left.append((x + nx * half, y + ny * half))
        right.append((x - nx * half, y - ny * half))
    outline = left + right[::-1]
    d = "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in outline) + "Z"
    return f'<path d="{d}" fill="{color}" fill-opacity="{opacity}"/>'


def lerp(a, b, t):
    return a + (b - a) * t


def point_on(points, t):
    curve = catmull(points, 60)
    return curve[min(int(t * (len(curve) - 1)), len(curve) - 1)]


# ---------------------------------------------------------------- face parts


@dataclass
class Face:
    name: str
    feminine: bool = False
    # eyes
    eye_y: float = 232
    eye_gap: float = 66  # distance from center to each eye center
    eye_w: float = 76
    lid_up: float = 13  # how open the upper lid is above the eye line
    lid_low: float = 9
    lid_tilt: float = 2  # outer corner raised (+) / dropped (-)
    heavy_lid: float = 0  # 0..1, upper lid covering the iris (tired, stoic)
    iris_r: float = 12.5
    gaze: float = 0  # iris offset in x (+ = toward viewer's right)
    # brows
    brow_y: float = 196
    brow_inner_drop: float = 6  # inner end lower = more angry
    brow_arch: float = 4
    brow_outer_drop: float = 2
    brow_w: float = 12.5
    brow_len: float = 1.0  # brow length relative to the eye
    furrow: float = 0  # 0..1 lines between the brows
    # nose: "bridge" (side line + underside), "long", "short", "button", "wide"
    nose_style: str = ""
    # mouth
    mouth_y: float = 352
    mouth_w: float = 36
    mouth_drop: float = 3  # corners lower (+) = frown
    lower_lip: bool = True
    lip_full: float = 1.0  # feminine lip tint size
    # extras
    under_eye: float = 0  # 0..1 tired lines
    cheek_lines: float = 0  # 0..1 nasolabial lines
    freckles: bool = False
    scar: bool = False
    # character traits (asymmetry and intensity)
    brow_raise_right: float = 0  # raises the viewer's right brow (skeptical, mocking)
    mouth_smirk: float = 0  # raises the viewer's right mouth corner
    pupil_scale: float = 0.45  # pupil size relative to the iris (small = cold, intense)
    lower_lid_bold: float = 1.0  # lower lid line weight
    eye_shadow: float = 0  # 0..1 dark hollow above the eyes (gloomy)
    extras: list[str] = field(default_factory=list)


def eye(f: Face, side: int) -> tuple[str, str, str]:
    """side -1 = viewer's left eye, +1 = viewer's right eye.
    Returns (base, iris, ink): the sclera, the iris drawn in white (tinted in game with
    the eye color), and everything drawn on top of the iris."""
    cx = 256 + side * f.eye_gap
    cy = f.eye_y
    outer = cx + side * f.eye_w / 2
    inner = cx - side * f.eye_w / 2
    top = f.lid_up * (1 - 0.55 * f.heavy_lid)
    upper = [
        (inner, cy + 2),
        (lerp(inner, outer, 0.32), cy - top),
        (lerp(inner, outer, 0.72), cy - top * 0.92 - f.lid_tilt * 0.4),
        (outer, cy - f.lid_tilt),
    ]
    lower = [
        (inner, cy + 2),
        (lerp(inner, outer, 0.38), cy + f.lid_low),
        (lerp(inner, outer, 0.78), cy + f.lid_low * 0.75 - f.lid_tilt * 0.3),
        (outer, cy - f.lid_tilt),
    ]
    up_curve = catmull(upper, 40)
    low_curve = catmull(lower, 40)
    shape = "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in up_curve + low_curve[::-1]) + "Z"
    clip_id = f"eye{'L' if side < 0 else 'R'}"
    iris_x = cx + f.gaze - side * 2
    iris_y = cy + 1 + f.heavy_lid * 2
    r = f.iris_r
    clip = f'<clipPath id="{clip_id}"><path d="{shape}"/></clipPath>'
    base = f'<path d="{shape}" fill="{SCLERA}"/>'
    # White iris with a darker rim so it keeps depth once tinted.
    grad_id = f"irisGrad{'L' if side < 0 else 'R'}"
    iris = (
        f'{clip}<radialGradient id="{grad_id}"><stop offset="0.45" stop-color="#ffffff"/>'
        f'<stop offset="1" stop-color="#9a9a9a"/></radialGradient>'
        f'<g clip-path="url(#{clip_id})">'
        f'<circle cx="{iris_x:.1f}" cy="{iris_y:.1f}" r="{r:.1f}" fill="url(#{grad_id})"/></g>'
    )
    parts = [
        clip,
        f'<g clip-path="url(#{clip_id})">'
        f'<circle cx="{iris_x:.1f}" cy="{iris_y:.1f}" r="{r:.1f}" fill="none" stroke="{INK}" stroke-opacity="0.7" stroke-width="1.6"/>'
        f'<circle cx="{iris_x:.1f}" cy="{iris_y:.1f}" r="{r * f.pupil_scale:.1f}" fill="#0d0908"/>'
        f'<circle cx="{iris_x - side * r * 0.35:.1f}" cy="{iris_y - r * 0.4:.1f}" r="{r * 0.2:.1f}" fill="#f4efe8"/>'
        # shadow of the upper lid on the eyeball
        f'<path d="{shape}" fill="none" stroke="{INK}" stroke-opacity="0.25" stroke-width="6"/>'
        "</g>",
    ]
    # upper lid line: thickest toward the outer corner
    lid_width = 7.0 if not f.feminine else 5.6
    parts.append(stroke(upper, lambda t: lid_width * (0.55 + 0.45 * t), taper=(0.3, 0.06)))
    # outer flick (lashes on feminine faces)
    ox, oy = outer, cy - f.lid_tilt
    if f.feminine:
        for i, (dx, dy) in enumerate([(9, -6), (11, -1), (8, 3)]):
            parts.append(stroke([(ox - side * 3, oy), (ox + side * dx * 0.6, oy + dy * 0.6), (ox + side * dx, oy + dy)], 2.6 - i * 0.4, taper=(0.1, 0.9)))
    else:
        parts.append(stroke([(ox - side * 4, oy), (ox + side * 5, oy + 3)], 2.6, taper=(0.1, 0.9)))
    # lower lid: only the outer part, thin
    low_part = [point_on(lower, t) for t in (0.45, 0.7, 0.98)]
    parts.append(stroke(low_part, (2.0 if not f.feminine else 1.6) * f.lower_lid_bold, taper=(0.6, 0.2), opacity=0.85))
    # gloomy hollow: a soft dark band between the lid and the brow
    if f.eye_shadow > 0:
        hollow = [(x, y - 7) for x, y in (point_on(upper, t) for t in (0.0, 0.35, 0.7, 1.0))]
        parts.append(stroke(hollow, 13, taper=(0.4, 0.4), opacity=0.16 * f.eye_shadow))
    # crease above the lid
    crease_offset = 9 + f.heavy_lid * -3
    crease = [(x, y - crease_offset) for x, y in (point_on(upper, t) for t in (0.25, 0.6, 0.92))]
    parts.append(stroke(crease, 1.7, taper=(0.5, 0.5), opacity=0.8))
    # heavy lid: second line closer to the eye
    if f.heavy_lid > 0.3:
        heavy = [(x, y - 4) for x, y in (point_on(upper, t) for t in (0.15, 0.55, 0.95))]
        parts.append(stroke(heavy, 2.2, taper=(0.5, 0.3), opacity=0.7))
    # tired lines under the eye
    if f.under_eye > 0:
        bags = [(x, y + 8) for x, y in (point_on(lower, t) for t in (0.3, 0.6, 0.9))]
        parts.append(stroke(bags, 1.6, taper=(0.5, 0.5), opacity=0.55 * f.under_eye + 0.2))
    return base, iris, "\n".join(parts)


def brow(f: Face, side: int) -> str:
    cx = 256 + side * f.eye_gap
    inner = cx - side * f.eye_w * 0.52 * f.brow_len
    outer = cx + side * f.eye_w * 0.62 * f.brow_len
    raise_ = f.brow_raise_right if side > 0 else 0
    y = f.brow_y - raise_
    pts = [
        (inner, y + f.brow_inner_drop + raise_ * 0.4),
        (lerp(inner, outer, 0.45), y - f.brow_arch - raise_ * 0.3),
        (outer, y + f.brow_outer_drop + f.brow_arch * 0.2),
    ]
    w = f.brow_w if not f.feminine else f.brow_w * 0.55
    parts = [stroke(pts, lambda t: w * (1 - 0.7 * t), taper=(0.08, 0.35))]
    if not f.feminine:
        # a few loose hairs for an ink-brush texture
        rnd = random.Random(f.name + str(side))
        for i in range(4):
            t = 0.1 + i * 0.12
            bx, by = point_on(pts, t)
            parts.append(stroke([(bx, by + 3), (bx + side * (6 + rnd.uniform(0, 4)), by - 4 - rnd.uniform(0, 3))], 1.4, taper=(0.2, 0.8), opacity=0.8))
    return "\n".join(parts)


def furrow(f: Face) -> str:
    if f.furrow <= 0:
        return ""
    y = f.brow_y + f.brow_inner_drop
    parts = []
    for side in (-1, 1):
        x = 256 + side * 9
        parts.append(stroke([(x + side * 2, y - 10), (x, y + 4), (x - side * 1, y + 12)], 1.8, taper=(0.4, 0.4), opacity=0.5 + 0.4 * f.furrow))
    return "\n".join(parts)


def nose(f: Face) -> str:
    style = f.nose_style or ("button" if f.feminine else "bridge")
    if style == "button":
        return "\n".join([
            stroke([(246, 268), (243, 288), (247, 300)], 1.6, taper=(0.7, 0.3), opacity=0.55),
            stroke([(243, 303), (250, 307), (257, 307)], 2.2, taper=(0.3, 0.5)),
            stroke([(266, 303), (262, 306)], 1.8, taper=(0.3, 0.5), opacity=0.8),
        ])
    if style == "short":
        return "\n".join([
            stroke([(244, 296), (250, 302), (258, 302), (264, 299)], 2.6, taper=(0.3, 0.4)),
            stroke([(247, 278), (245, 292)], 1.6, taper=(0.6, 0.3), opacity=0.5),
        ])
    if style == "long":
        return "\n".join([
            stroke([(247, 236), (243, 270), (241, 300), (246, 312)], 2.4, taper=(0.75, 0.2), opacity=0.8),
            stroke([(240, 312), (248, 318), (258, 318), (264, 315)], 2.8, taper=(0.25, 0.5)),
            stroke([(273, 308), (269, 315)], 2.2, taper=(0.3, 0.5), opacity=0.85),
        ])
    if style == "wide":
        return "\n".join([
            stroke([(243, 262), (240, 288)], 2.2, taper=(0.7, 0.3), opacity=0.6),
            stroke([(234, 296), (232, 304), (240, 309)], 2.6, taper=(0.3, 0.4)),
            stroke([(248, 310), (256, 311.5), (264, 310)], 2.6, taper=(0.4, 0.4)),
            stroke([(278, 296), (280, 304), (272, 309)], 2.6, taper=(0.3, 0.4)),
        ])
    # "bridge": side of the nose bridge, nostril and underside
    return "\n".join([
        stroke([(244, 250), (240, 278), (241, 296), (247, 304)], 2.6, taper=(0.7, 0.2), opacity=0.8),
        stroke([(238, 304), (245, 310), (256, 311), (262, 310)], 3.0, taper=(0.25, 0.5)),
        stroke([(272, 302), (268, 308)], 2.4, taper=(0.3, 0.5), opacity=0.85),
    ])


def freckles(f: Face) -> str:
    if not f.freckles:
        return ""
    rnd = random.Random(f.name + "freckles")
    dots = []
    for side in (-1, 1):
        for _ in range(16):
            x = 256 + side * rnd.uniform(28, 78)
            y = rnd.uniform(262, 292) + abs(x - 256) * 0.08
            dots.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{rnd.uniform(1.0, 1.8):.2f}" fill="#7a4a32" fill-opacity="{rnd.uniform(0.35, 0.6):.2f}"/>')
    return "\n".join(dots)


def mouth(f: Face) -> str:
    half = f.mouth_w / 2 if not f.feminine else f.mouth_w * 0.4
    y = f.mouth_y
    d = f.mouth_drop
    # A smirk lifts the viewer's right corner and drops the other a little.
    dl = d + f.mouth_smirk * 0.25
    dr = d - f.mouth_smirk
    parts = []
    if f.feminine:
        # soft lip tint
        full = f.lip_full
        parts.append(
            f'<path d="M{256 - half:.1f},{y + dl:.1f} Q256,{y - 6 * full:.1f} {256 + half:.1f},{y + dr:.1f} '
            f'Q256,{y + 14 * full:.1f} {256 - half:.1f},{y + dl:.1f}Z" fill="#a0524a" fill-opacity="0.28"/>'
        )
        parts.append(stroke([(256 - half, y + dl), (256 - half * 0.4, y - 1), (256, y + 0.5), (256 + half * 0.4, y - 1 - f.mouth_smirk * 0.3), (256 + half, y + dr)], 2.6, taper=(0.35, 0.35)))
        lip = 11 * full + 1
        parts.append(stroke([(249, y + lip), (256, y + lip + 1.5), (263, y + lip)], 1.6, taper=(0.5, 0.5), opacity=0.6))
    else:
        parts.append(stroke([(256 - half, y + dl), (256 - half * 0.35, y - 0.5), (256 + half * 0.35, y - 0.5 - f.mouth_smirk * 0.3), (256 + half, y + dr)], 3.4, taper=(0.3, 0.3)))
        if f.lower_lip:
            parts.append(stroke([(246, y + 15), (256, y + 16.5), (266, y + 15)], 2.2, taper=(0.5, 0.5), opacity=0.75))
    if f.mouth_smirk > 2:
        # small crease at the lifted corner
        cx, cy = 256 + half + 3, y + dr
        parts.append(stroke([(cx - 1, cy - 4), (cx + 2, cy), (cx, cy + 4)], 1.6, taper=(0.4, 0.4), opacity=0.7))
    return "\n".join(parts)


def cheek_lines(f: Face) -> str:
    if f.cheek_lines <= 0:
        return ""
    parts = []
    for side in (-1, 1):
        x = 256 + side * 40
        parts.append(stroke([(x, 300), (x + side * 7, 325), (x + side * 9, 345)], 1.8, taper=(0.5, 0.6), opacity=0.35 + 0.4 * f.cheek_lines))
    return "\n".join(parts)


def scar(f: Face) -> str:
    if not f.scar:
        return ""
    # pale diagonal scar crossing the viewer's left brow and cheek
    pts = [(160, 172), (183, 214), (204, 262), (214, 290)]
    parts = [
        stroke(pts, 7 if not f.feminine else 4.5, taper=(0.3, 0.3), color="#f0d8c8", opacity=0.75),
        stroke([(x + 2.5, y) for x, y in pts], 1.4, taper=(0.3, 0.3), opacity=0.55),
    ]
    return "\n".join(parts)


def wrap(body: str) -> str:
    # Features are drawn small and scaled up around the face center to fill the head front.
    group = f'<g transform="translate(256 265) scale({FEATURE_SCALE}) translate(-256 -265)">{body}</g>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE}" height="{SIZE}" viewBox="0 0 {SIZE} {SIZE}">\n{group}\n</svg>\n'


# In game the face is three decals stacked on the head, bottom to top.
FACE_LAYERS = ("Base", "Iris", "Ink")


def face_svgs(f: Face) -> dict[str, str]:
    left, right = eye(f, -1), eye(f, 1)
    ink = "\n".join([
        scar(f),
        brow(f, -1), brow(f, 1), furrow(f),
        left[2], right[2],
        freckles(f), nose(f), cheek_lines(f), mouth(f),
        *f.extras,
    ])
    return {
        "Base": wrap(left[0] + right[0]),
        "Iris": wrap(left[1] + right[1]),
        "Ink": wrap(ink),
    }


# ---------------------------------------------------------------- facial hair layers


def inside(poly, x, y):
    hit = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            hit = not hit
        j = i
    return hit


# Regions on the decal (head front). The mouth stays clear.
JAW = [(108, 335), (150, 350), (192, 375), (206, 405), (306, 405), (320, 375), (362, 350), (404, 335), (404, 508), (108, 508)]
CHIN = [(214, 412), (298, 412), (306, 470), (280, 505), (232, 505), (206, 470)]
MUSTACHE = [(214, 352), (256, 342), (298, 352), (318, 392), (296, 384), (256, 374), (216, 384), (194, 392)]
MOUTH_GAP = (256, 397, 58, 12)  # ellipse cx, cy, rx, ry


def in_mouth(x, y):
    cx, cy, rx, ry = MOUTH_GAP
    return ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1


def hair_strokes(regions, count, length, width, seed, opacity=0.9, direction=None):
    rnd = random.Random(seed)
    parts = []
    placed = 0
    tries = 0
    while placed < count and tries < count * 30:
        tries += 1
        x, y = rnd.uniform(100, 412), rnd.uniform(260, 510)
        if not any(inside(r, x, y) for r in regions) or in_mouth(x, y):
            continue
        if direction == "mustache":
            # strokes sweep down and outward from the center
            angle = math.radians(90 + (x - 256) * 0.9 + rnd.uniform(-12, 12))
        else:
            # beard: mostly downward, following the jaw
            angle = math.radians(90 + (x - 256) * 0.25 + rnd.uniform(-18, 18))
        l = length * rnd.uniform(0.6, 1.2)
        x2, y2 = x + math.cos(angle) * l, y + math.sin(angle) * l
        parts.append(stroke([(x, y), (x2, y2)], width * rnd.uniform(0.7, 1.2), taper=(0.15, 0.7), color="#ffffff", opacity=opacity * rnd.uniform(0.6, 1)))
        placed += 1
    return parts


def stubble_dots(regions, count, seed):
    rnd = random.Random(seed)
    parts = []
    placed = 0
    while placed < count:
        x, y = rnd.uniform(100, 412), rnd.uniform(260, 510)
        if not any(inside(r, x, y) for r in regions) or in_mouth(x, y):
            continue
        r = rnd.uniform(0.9, 1.9)
        parts.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.2f}" fill="#ffffff" fill-opacity="{rnd.uniform(0.45, 0.85):.2f}"/>')
        placed += 1
    return parts


FACIAL_HAIR = {
    "Stubble": lambda: stubble_dots([JAW, CHIN, MUSTACHE], 1600, "stubble"),
    "Wanderer": lambda: (  # Musashi-like: rough short beard and moustache
        hair_strokes([JAW, CHIN], 900, 10, 2.6, "wanderer-jaw")
        + hair_strokes([MUSTACHE], 220, 10, 2.6, "wanderer-m", direction="mustache")
        + stubble_dots([JAW], 500, "wanderer-dots")
    ),
    "Goatee": lambda: (
        hair_strokes([CHIN], 320, 10, 2.6, "goatee-chin")
        + hair_strokes([MUSTACHE], 200, 10, 2.6, "goatee-m", direction="mustache")
    ),
    "Moustache": lambda: hair_strokes([MUSTACHE], 240, 10, 2.8, "moustache", direction="mustache"),
}


def layer_svg(parts: list[str]) -> str:
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE}" height="{SIZE}" viewBox="0 0 {SIZE} {SIZE}">\n' + "\n".join(parts) + "\n</svg>\n"


# ---------------------------------------------------------------- the face set

FACES = [
    # Masculine, Vagabond-like: narrow sharp eyes under low heavy brows, firm mouth.
    # Young adults: no cheek lines or other aging marks. Scars will be a separate layer
    # (a scarred face only exists if the scar closes an eye).
    Face("M_Stoic", brow_y=210, brow_inner_drop=7, brow_arch=2, brow_w=14, lid_up=9, lid_low=6, lid_tilt=1, heavy_lid=0.45, iris_r=11.5, mouth_w=46, mouth_drop=3),
    Face("M_Resolute", brow_y=209, brow_inner_drop=13, brow_arch=1, brow_outer_drop=-3, brow_w=15, lid_up=8, lid_low=6, lid_tilt=3, heavy_lid=0.2, iris_r=11, furrow=1, mouth_w=48, mouth_drop=5),
    Face("M_Wanderer", brow_y=206, brow_inner_drop=1, brow_arch=4, brow_outer_drop=4, brow_w=13, lid_up=10, lid_low=6, lid_tilt=-1, heavy_lid=0.85, iris_r=11.5, gaze=3, mouth_w=44, mouth_drop=2, under_eye=0.3),
    # Masculine, neutral faces with their own features.
    # Youthful: bigger open eyes, straight medium brows, short nose, smaller mouth.
    Face("M_Youthful", brow_y=200, brow_inner_drop=2, brow_arch=2, brow_outer_drop=2, brow_w=11, lid_up=12, lid_low=7, lid_tilt=1, iris_r=12.5, nose_style="short", mouth_w=38, mouth_drop=1, lower_lip=False),
    # Keen: long upturned fox eyes, long brows rising outward, long nose, thin wide mouth.
    Face("M_Keen", brow_y=204, brow_inner_drop=4, brow_arch=1, brow_outer_drop=-3, brow_w=12, brow_len=0.98, eye_w=84, lid_up=8, lid_low=5, lid_tilt=6, iris_r=11, nose_style="long", mouth_w=50, mouth_drop=1.5, lower_lip=False),
    # Broad: wide-set rounder eyes, thick short straight brows, wide nose, full lower lip.
    Face("M_Broad", brow_y=204, brow_inner_drop=3, brow_arch=0.5, brow_outer_drop=1, brow_w=18, brow_len=0.85, eye_gap=72, eye_w=70, lid_up=11, lid_low=8, lid_tilt=-1, iris_r=11.5, nose_style="wide", mouth_w=46, mouth_drop=1.5),
    # Feminine: same ink style, gentler shapes.
    Face("F_Serene", feminine=True, brow_inner_drop=1, brow_arch=6, brow_outer_drop=4, lid_up=14, lid_tilt=3, iris_r=13.5, mouth_drop=1, mouth_y=350),
    Face("F_Resolute", feminine=True, brow_inner_drop=6, brow_arch=3, brow_outer_drop=0, lid_up=12, lid_tilt=4, iris_r=13, mouth_drop=2, mouth_y=350),
    Face("F_Melancholic", feminine=True, brow_inner_drop=-4, brow_arch=4, brow_outer_drop=6, lid_up=13, heavy_lid=0.45, lid_tilt=1, iris_r=13.5, gaze=-3, mouth_drop=3, mouth_y=350, under_eye=0.4),
    # Feminine, neutral faces with their own features.
    # Bright: big round eyes, high arched brows, small full lips.
    Face("F_Bright", feminine=True, brow_y=190, brow_inner_drop=2, brow_arch=8, brow_outer_drop=5, lid_up=17, lid_low=11, lid_tilt=1, iris_r=15, mouth_w=32, mouth_drop=0.5, mouth_y=348, lip_full=1.3),
    # Fox: narrow upturned almond eyes, straight long brows, short nose, wider lips.
    Face("F_Fox", feminine=True, brow_y=198, brow_inner_drop=3, brow_arch=1.5, brow_outer_drop=-1, brow_len=0.95, eye_w=82, lid_up=10, lid_low=6, lid_tilt=7, iris_r=12, nose_style="short", mouth_w=42, mouth_drop=1, mouth_y=350, lip_full=1.0),
    # Gentle: soft hooded eyes slightly drooping, soft straight brows, freckles, full lips.
    Face("F_Gentle", feminine=True, brow_y=196, brow_inner_drop=2, brow_arch=3, brow_outer_drop=3, lid_up=13, lid_low=8, lid_tilt=-2, heavy_lid=0.35, iris_r=13.5, freckles=True, mouth_w=38, mouth_drop=0.5, mouth_y=350, lip_full=1.4),
    # Striking faces: one dominant, exaggerated trait each.
    # Fierce: brows crushed down onto narrow eyes, small irises, heavy lower lid.
    Face("M_Fierce", brow_y=214, brow_inner_drop=17, brow_arch=0, brow_outer_drop=-5, brow_w=16, lid_up=7, lid_low=5, lid_tilt=4, iris_r=10, pupil_scale=0.35, lower_lid_bold=1.8, furrow=1, mouth_w=50, mouth_drop=6),
    # Mocking: half-closed eyes, one brow up, crooked smirk.
    Face("M_Mocking", brow_y=206, brow_inner_drop=4, brow_arch=2, brow_w=13, brow_raise_right=12, lid_up=10, lid_low=6, heavy_lid=0.8, iris_r=11.5, gaze=-4, mouth_w=44, mouth_drop=2, mouth_smirk=8),
    # Cold: wide unblinking eyes with pinpoint pupils, flat brows, flat mouth.
    Face("M_Cold", brow_y=198, brow_inner_drop=1, brow_arch=0, brow_outer_drop=1, brow_w=11, lid_up=13, lid_low=10, lid_tilt=0, iris_r=10, pupil_scale=0.2, lower_lid_bold=1.5, mouth_w=40, mouth_drop=0, lower_lip=False),
    # Gloomy: shadowed hollow eyes under low straight brows.
    Face("M_Gloomy", brow_y=212, brow_inner_drop=6, brow_arch=0, brow_w=15, lid_up=9, lid_low=7, lid_tilt=-2, heavy_lid=0.6, iris_r=11, eye_shadow=1, under_eye=0.8, gaze=2, mouth_w=42, mouth_drop=4),
    # Warrior: low straight brows, hard steady eyes, set mouth.
    Face("F_Warrior", feminine=True, brow_y=204, brow_inner_drop=8, brow_arch=0.5, brow_outer_drop=-1, brow_w=16, lid_up=10, lid_low=6, lid_tilt=3, iris_r=12, pupil_scale=0.38, lower_lid_bold=1.5, mouth_w=40, mouth_drop=2.5, mouth_y=350, lip_full=0.8),
    # Mocking: sleepy lids, one brow up, sly half smile.
    Face("F_Mocking", feminine=True, brow_y=196, brow_inner_drop=2, brow_arch=4, brow_raise_right=10, lid_up=13, lid_low=8, heavy_lid=0.75, lid_tilt=3, iris_r=13, gaze=-4, mouth_w=40, mouth_drop=1, mouth_y=350, mouth_smirk=6, lip_full=1.1),
    # Sharp: steeply upturned narrow eyes, small irises, faint half smile.
    Face("F_Sharp", feminine=True, brow_y=196, brow_inner_drop=5, brow_arch=2, brow_outer_drop=-6, brow_len=0.95, eye_w=82, lid_up=9, lid_low=5, lid_tilt=9, iris_r=11, pupil_scale=0.35, mouth_w=40, mouth_drop=1, mouth_y=350, mouth_smirk=3, lip_full=0.9),
    # Cold: big empty eyes with pinpoint pupils, flat brows, still lips.
    Face("F_Cold", feminine=True, brow_y=192, brow_inner_drop=1, brow_arch=1, brow_outer_drop=1, lid_up=16, lid_low=11, lid_tilt=1, iris_r=12, pupil_scale=0.2, lower_lid_bold=1.4, mouth_w=34, mouth_drop=0, mouth_y=350, lip_full=0.8),
]


def render(svg_path: Path, png_path: Path):
    subprocess.run(
        [EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--window-size={SIZE},{SIZE}",
         "--default-background-color=00000000", f"--screenshot={png_path}", svg_path.as_uri()],
        check=True, capture_output=True, timeout=60,
    )


def main():
    from concurrent.futures import ThreadPoolExecutor

    for folder in (SVG_DIR, PNG_DIR):
        folder.mkdir(exist_ok=True)
        for old in folder.iterdir():
            old.unlink()
    jobs = [(f"{f.name}_{layer}", svg) for f in FACES for layer, svg in face_svgs(f).items()]
    jobs += [(f"Beard_{name}", layer_svg(build())) for name, build in FACIAL_HAIR.items()]

    def run(job):
        name, svg = job
        svg_path = SVG_DIR / f"{name}.svg"
        svg_path.write_text(svg, encoding="utf-8")
        render(svg_path, PNG_DIR / f"{name}.png")
        return name

    with ThreadPoolExecutor(6) as pool:
        for name in pool.map(run, jobs):
            print("rendered", name)


if __name__ == "__main__":
    main()
