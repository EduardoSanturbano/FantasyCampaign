"""Study L6: one lock shaped like a sheet of paper folded down the middle (user's sketch).

Two flat faces meeting at a ridge (fold ~115 degrees), thin and even, tapering gradually from
early on to a point. It follows one smooth crescent over the top of the head and down the
forehead, with no elbow. The path is computed from the real head surface (the rounded Roblox
head's rounded-square profile) at a distance that keeps the folded wings, which slope back
toward the head, from sinking into it."""

import math

from mathutils import Vector

col = hair_collection("H_L6")
mat = MAT  # set by run_hair.py

HEAD_C, HEAD_R, P = 4.6, 0.6, 3.2   # rounded-square side profile: |y/R|^P + |z/R|^P = 1
WIDTH, FOLD = 0.2, 115
WING_BACK = WIDTH / 2 * math.sin(math.radians((180 - FOLD) / 2))
GAP = WING_BACK + 0.035              # ridge distance from the skin so the wings clear it


def profile_point(theta_deg, gap):
    """Point on the head's side profile (theta 0 = top, 90 = front, >90 below the middle),
    pushed out along the surface normal by gap."""
    t = math.radians(theta_deg)
    s, c = math.sin(t), math.cos(t)
    y = -HEAD_R * abs(s) ** (2 / P)
    z = HEAD_R * math.copysign(abs(c) ** (2 / P), c)
    # normal of the superellipse at that point
    ny = -abs(y / HEAD_R) ** (P - 1)
    nz = math.copysign(abs(z / HEAD_R) ** (P - 1), z)
    n = Vector((0, ny, nz)).normalized()
    return Vector((0, y, z + HEAD_C)) + n * gap


# one smooth crescent: over the top, around the forehead corner, down the front
THETAS = [6, 28, 50, 68, 84, 96, 103]
# one gentle sideways arc whose curvature fades toward the tip; no extra bend at the end (the old
# "closing hook" left the very tip crooked)
XS = [0.02, 0.05, 0.085, 0.115, 0.135, 0.145, 0.148]
pts = []
for th, x in zip(THETAS, XS):
    p = profile_point(th, GAP)
    p.x = x
    pts.append(p)

strand("H_L6_Lock", col, mat, pts, WIDTH, thick=0.016, fold=FOLD, swell=1.0, peak=0.05,
       taper_from=0.18, taper_pow=0.85, segs=40, root_round=0.05, tone=2)
print("HAIR", len(col.objects), "objects", "gap", round(GAP, 3))
