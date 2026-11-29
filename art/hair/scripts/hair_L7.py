"""Study L7: a fringe only (no side locks), built from the L6 reference lock.

Blocks: two mirrored blocks leave the centre part at the top and sweep outward over the forehead.
Inside each block the locks go in order: inner ones near the part are shorter, outer ones longer
and more swept; their tips line up along the block's bottom edge.
Each lock = the L6 lock: one gentle arc whose curvature fades toward the tip (no closing hook),
folded-paper profile, ~0.2 wide, tapering from early. Placed on the real head surface: the
Roblox head is round in plan and a rounded square in profile. Neighbours alternate their distance
slightly so they don't z-fight. Symmetric by rule."""

import math

from mathutils import Vector

col = hair_collection("H_L7")
mat = MAT  # set by run_hair.py
D = math.radians

HEAD_C, HEAD_R, P = 4.6, 0.6, 3.2
WIDTH, FOLD = 0.2, 115
WING_BACK = WIDTH / 2 * math.sin(D((180 - FOLD) / 2))
GAP = WING_BACK + 0.035


def head_point(theta_deg, phi_deg, gap):
    """Point on the head surface. theta: 0 top, 90 middle of the face, >90 below.
    phi: 0 front (-Y), +90 the character's right (+X). Pushed out along the normal by gap."""
    t, f = D(theta_deg), D(phi_deg)
    s, c = math.sin(t), math.cos(t)
    rho = HEAD_R * abs(s) ** (2 / P)
    z = HEAD_R * math.copysign(abs(c) ** (2 / P), c)
    n_rho = abs(rho / HEAD_R) ** (P - 1)
    n_z = math.copysign(abs(z / HEAD_R) ** (P - 1), z)
    nl = math.hypot(n_rho, n_z)
    rho += gap * n_rho / nl
    z += gap * n_z / nl
    return Vector((rho * math.sin(f), -rho * math.cos(f), z + HEAD_C))


THETAS = [6, 28, 50, 68, 84, 96]


def fringe_lock(name, s, phi_root, phi_tip, theta_end, gap, tone):
    thetas = [th for th in THETAS if th < theta_end - 5] + [theta_end]  # the path only ever descends
    pts = []
    n = len(thetas)
    for j, th in enumerate(thetas):
        t = j / (n - 1)
        phi = phi_root + (phi_tip - phi_root) * math.sin(math.pi / 2 * t)  # curvature fades at the tip
        pts.append(head_point(th, s * phi, gap))
    strand(name, col, mat, pts, WIDTH, thick=0.016, fold=FOLD, swell=1.0, peak=0.05, taper_from=0.18,
           taper_pow=0.85, segs=40, root_round=0.05, tone=tone)


# block, inner -> outer: (root angle, tip angle, tip theta, tone); mirrored on both sides
BLOCK = [
    (2, 5, 89, 3),
    (6, 12, 90, 2),
    (10, 19, 91, 1),
    (14, 26, 92, 2),
    (18, 33, 93, 3),
    (22, 40, 95, 1),
    (26, 48, 97, 2),
]
for s in (-1, 1):
    side = "L" if s < 0 else "R"
    for k, (pr, pt, te, tone) in enumerate(BLOCK):
        fringe_lock(f"H_L7_{side}{k}", s, pr, pt, te, GAP + 0.012 * (k % 3), tone)
print("HAIR", len(col.objects), "objects")
