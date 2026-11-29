"""Study L5: a symmetric fringe planned with blocks, built from crescent locks.

Blocks: two mirrored blocks leave a centre part at the top and sweep outward over the forehead.
Inside each block the locks are placed in order: inner ones shortest near the part, outer ones
longer and more swept, tips lined up along the block's bottom edge (down past the brows).
Every lock is a single crescent (C): it moves outward, falls, and its tip closes the curve back
toward the centre; no S, no tip hooking against its motion.
Side locks: parenthesis crescents at the front corners of the face, curling in at the chin.
Symmetric by rule (left mirrors right)."""

import math

from mathutils import Vector

col = hair_collection("H_L5")
mat = MAT  # set by run_hair.py
D = math.radians

ROOT_Z = 5.27
HEAD_TOP = 5.2


def head_r(z, gap):
    """Horizontal radius of the rounded Roblox head at height z (plus a gap)."""
    base = 0.63
    if z > 4.92:
        k = min((z - 4.92) / (HEAD_TOP + 0.03 - 4.92), 0.999)
        base *= math.sqrt(1 - k * k)
    return base + gap


def crescent_lock(name, s, a_root, a_tip, tip_z, width, gap, tone):
    """A fringe lock on side s (+1 right, -1 left): over the top from the part, then down the
    forehead in one C curve that swings outward early and closes back toward the centre at the tip."""
    ar, at = D(a_root) * s, D(a_tip) * s
    pts = [Vector((s * 0.02, 0.02, ROOT_Z))]
    for d in (0.18, 0.34):
        z = ROOT_Z - 0.06 * (d / 0.34) ** 2
        pts.append(Vector((d * math.sin(ar), 0.02 - d * math.cos(ar), z + gap)))
    n = 5
    for j in range(n):
        drop = (j + 1) / n
        z = 5.08 + (tip_z - 5.08) * drop
        a = ar + (at - ar) * math.sin(math.pi / 2 * drop)          # swings outward early, then falls
        a -= s * D(5) * max(0.0, (drop - 0.7) / 0.3) ** 2         # tip closes the C toward the centre
        r = head_r(z, gap)
        pts.append(Vector((r * math.sin(a), -r * math.cos(a), z)))
    strand(name, col, mat, pts, width, thick=0.032, chevron=0.4, swell=1.08, peak=0.3, taper_from=0.55,
           taper_pow=1.2, segs=32, root_round=0.05, tone=tone)


# block: (root angle, tip angle, tip height, width, gap, tone) inner -> outer; mirrored on both sides
BLOCK = [
    (4, 10, 4.62, 0.2, 0.05, 3),
    (12, 22, 4.59, 0.21, 0.065, 2),
    (21, 35, 4.55, 0.21, 0.05, 1),
    (30, 48, 4.5, 0.2, 0.068, 2),
    (39, 60, 4.44, 0.19, 0.055, 3),
]
for s in (-1, 1):
    side = "L" if s < 0 else "R"
    for k, (ar, at, tz, w, gap, tone) in enumerate(BLOCK):
        crescent_lock(f"H_L5_Fringe{side}{k}", s, ar, at, tz, w, gap, tone)

    # side lock: a parenthesis crescent at the front corner of the face, curling in at the chin
    strand(f"H_L5_Side{side}", col, mat, [
        Vector((s * 0.04, 0.0, 5.28)),
        Vector((s * 0.32, -0.24, 5.3)),
        Vector((s * 0.5, -0.5, 5.06)),
        Vector((s * 0.59, -0.62, 4.6)),    # bows outward
        Vector((s * 0.58, -0.66, 4.12)),
        Vector((s * 0.5, -0.7, 3.8)),
        Vector((s * 0.41, -0.72, 3.7)),    # tip curls in toward the face
    ], 0.2, thick=0.035, chevron=0.4, swell=1.05, peak=0.25, taper_from=0.7, taper_pow=1.2, segs=36,
        root_round=0.06, tone=1, out_hint=(s * 0.25, -1, 0))
print("HAIR", len(col.objects), "objects")
