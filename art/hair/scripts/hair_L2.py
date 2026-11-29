"""Study L2: a side-swept fringe, built the way the user's sketch teaches.

1. Blocks first: two masses leave one root point (X) high on the forehead, left of centre:
   a small block falling to the left, and a large block sweeping right across the forehead
   to the temple.
2. Then each block is segmented into locks (the L1 lock: rounded root, curved edges, hooked
   tip). Every lock of a block starts at the root, they overlap, and their tips line up along
   the block's bottom edge; further out, longer and more swept.
"""

import math

from mathutils import Vector

col = hair_collection("H_L2")
mat = MAT  # set by run_hair.py

ROOT = (-0.2, 5.06)  # (x, z) of the X on the forehead


def head_y(x, z, gap):
    """Front surface of the rounded Roblox head (centre z 4.6, half 0.6), pushed out by gap."""
    fx = (1 - min(abs(x) / 0.72, 0.99) ** 3) ** (1 / 3)
    fz = (1 - min(abs(z - 4.6) / 0.66, 0.99) ** 4) ** (1 / 4)
    return -0.6 * fx * fz - gap


def on_head(pts_xz, gap0, gap1):
    """Lift (x, z) points onto the front of the head; gap grows from root to tip (layering)."""
    n = len(pts_xz)
    return [Vector((x, head_y(x, z, gap0 + (gap1 - gap0) * i / (n - 1)), z)) for i, (x, z) in enumerate(pts_xz)]


# (no scalp cap in this study: only the fringe, so its shape reads clearly)


def block(name, locks, sweep_dir):
    """locks: list of (tip_x, tip_z, width) along the block's bottom edge, inner -> outer.
    Each spine leaves the root, arches over (convex up), and hooks at the tip toward sweep_dir."""
    rx, rz = ROOT
    for k, (tx, tz, w) in enumerate(locks):
        span = tx - rx
        arch = 0.07 + 0.025 * k                                     # outer locks arch higher
        pts = [
            (rx + sweep_dir * 0.01 * k, rz + 0.01 * k),
            (rx + span * 0.3, rz + arch * 0.35),
            (rx + span * 0.62, (rz + tz) / 2 + arch * 0.3),
            (tx - sweep_dir * 0.06, tz + 0.03),
            (tx, tz),
            (tx + sweep_dir * 0.05, tz + 0.004),                  # gentle hook: the tip flicks onward
        ]
        strand(f"{name}{k}", col, mat, on_head(pts, 0.04 + 0.012 * k, 0.07 + 0.012 * k), w,
               thick=0.035, swell=1.1, peak=0.4, taper_from=0.45, taper_pow=1.1, segs=24, chevron=0.45,
               across=7, out_hint=(0, -1, 0.15), root_round=0.18, lean=0.25 * sweep_dir, tone=(2, 3, 1, 2, 3)[k % 5])


# small block to the left: two locks, the outer one bowing out
block("H_L2_Left", [(-0.4, 4.78, 0.16), (-0.56, 4.74, 0.18)], -1)
# large block sweeping right across the forehead to the temple: five locks, longer as they go
block("H_L2_Right", [(-0.02, 4.82, 0.17), (0.15, 4.79, 0.19), (0.31, 4.76, 0.2), (0.46, 4.73, 0.2), (0.6, 4.66, 0.19)], 1)
print("HAIR", len(col.objects), "objects")
