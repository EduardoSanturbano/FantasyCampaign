"""Study L4: a full fringe the way the reference artist builds it (prints from the user).

Every lock leaves ONE root point on top of the head (slightly behind the front). They fan out
over the top and down over the forehead, wide and heavily overlapping so the forehead is fully
covered; tips make a jagged line at brow height (~40% down the head), the outer ones running
longer down the temples. Each lock curves outward as it falls and hooks at the tip. Two large
arcs (from L3) frame the fan on the sides. All locks use the V (chevron) profile."""

import math

from mathutils import Vector

col = hair_collection("H_L4")
mat = MAT  # set by run_hair.py
D = math.radians

ROOT = Vector((0.0, 0.02, 5.27))
HEAD_TOP = 5.2


def head_r(z, gap):
    """Horizontal radius of the rounded Roblox head at height z (plus a gap)."""
    base = 0.63
    if z > 4.92:
        k = min((z - 4.92) / (HEAD_TOP + 0.03 - 4.92), 0.999)
        base *= math.sqrt(1 - k * k)
    return base + gap


def fan_lock(name, a_deg, tip_z, width, gap, hook, tone):
    a0 = D(a_deg)
    pts = [ROOT.copy()]
    # over the top: from the root outward along the plan angle, hugging the crown
    for d in (0.18, 0.34):
        z = 5.27 - 0.06 * (d / 0.34) ** 2
        pts.append(Vector((d * math.sin(a0), ROOT.y - d * math.cos(a0), z + gap)))
    # down the front: curving outward as it falls, hooking at the tip
    zs = [5.08, 4.95 + (tip_z - 4.95) * 0.35, 4.95 + (tip_z - 4.95) * 0.75, tip_z]
    for j, z in enumerate(zs):
        drop = (5.08 - z) / max(5.08 - tip_z, 0.01)
        a = a0 * (1 + 0.28 * drop) + (D(hook) * drop ** 3)
        r = head_r(z, gap)
        pts.append(Vector((r * math.sin(a), -r * math.cos(a), z)))
    strand(name, col, mat, pts, width, thick=0.035, chevron=0.4, swell=1.12, peak=0.3, taper_from=0.4,
           taper_pow=1.05, segs=28, root_round=0.05, lean=0.18 * (1 if a_deg >= 0 else -1), tone=tone,
           out_hint=None)


# (plan angle deg, tip height, width, gap, tip hook deg, tone): centre ~ brows, outer down the temples
FAN = [
    (-66, 4.5, 0.3, 0.05, -8, 1), (-48, 4.62, 0.32, 0.07, -6, 2), (-31, 4.72, 0.32, 0.05, -5, 3),
    (-15, 4.8, 0.3, 0.075, 4, 2), (0, 4.74, 0.3, 0.055, 6, 3), (14, 4.82, 0.3, 0.08, 5, 1),
    (30, 4.7, 0.32, 0.06, 6, 2), (47, 4.6, 0.32, 0.075, 7, 3), (65, 4.48, 0.3, 0.05, 9, 2),
]
for i, (a, tz, w, gap, hook, tone) in enumerate(FAN):
    fan_lock(f"H_L4_Fan{i}", a, tz, w, gap, hook, tone)

# the two framing arcs from L3, outside the fan
for s in (-1, 1):
    strand(f"H_L4_Frame{'L' if s < 0 else 'R'}", col, mat, [
        Vector((s * 0.04, 0.0, 5.28)),
        Vector((s * 0.4, -0.02, 5.29)),
        Vector((s * 0.68, -0.04, 5.02)),
        Vector((s * 0.74, -0.06, 4.6)),
        Vector((s * 0.68, -0.1, 4.26)),
        Vector((s * 0.55, -0.16, 4.08)),
    ], 0.36, thick=0.045, chevron=0.45, swell=1.1, peak=0.3, taper_from=0.45, taper_pow=1.0, segs=30,
        root_round=0.1, lean=0.2 * s, tone=1)
print("HAIR", len(col.objects), "objects")
