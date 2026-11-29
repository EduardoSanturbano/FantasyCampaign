"""Study L9: the long part of a STRAIGHT hairstyle, on the approved calm fringe (L7).

Character: straight and calm, so the side locks are one smooth arc with no mid bulge (a bulge
reads wavy). Back: wider locks leave points close together at the crown, radiate over the back
of the head, then hang straight behind the neck and back to about mid-back; the curvature is kept
mostly at the tips, and the tips form a jagged line, longer in the middle. Symmetric by rule.
(This is one of many possible backs; twin tails etc. are other hairstyles.)"""

from pathlib import Path

exec((Path(bpy.data.filepath).parent.parent / "hair" / "scripts" / "hair_L7.py").read_text(encoding="utf-8"))
col.name = "H_L9"

BACK_Y = 0.66  # hang plane behind the torso (back face at y 0.5)


def straight_side(name, s, phi_top, phi_corner, tip_z, front_y, width, gap, tone):
    """Side lock of straight hair: over the head to the face corner, then one smooth arc that
    eases gently inward; no mid bulge."""
    pts = [head_point(6, s * phi_top * 0.4, gap), head_point(28, s * phi_top, gap),
           head_point(52, s * (phi_top + phi_corner) / 2, gap), head_point(72, s * phi_corner, gap),
           head_point(88, s * phi_corner, gap)]
    start = pts[-1]
    for j in range(1, 5):
        t = j / 4
        pts.append(Vector((start.x - s * 0.08 * t ** 2, start.y + (front_y - start.y) * t, start.z + (tip_z - start.z) * t)))
    strand(name, col, mat, pts, width, thick=0.016, fold=FOLD, swell=1.0, peak=0.05, taper_from=0.25,
           taper_pow=0.85, segs=48, root_round=0.05, tone=tone)


def back_lock(name, phi, tip_z, width, gap, tip_curl, tone, drift=0.0):
    """From the crown over the back of the head, then straight down; the curve lives in the tip.
    drift: degrees the lock turns toward the back while still on the head, so locks over the ears
    reach the back gradually instead of stepping back below the head."""
    sgn = 1 if phi >= 0 else -1
    crown = [head_point(th, phi + sgn * drift * (i / 4) ** 1.5, gap) for i, th in enumerate((8, 34, 60, 84, 100))]
    leave = crown[-1]
    x0, y0 = leave.x, max(leave.y, BACK_Y + gap * 0.5) if abs(phi) > 120 else leave.y
    pts = list(crown)
    # straight fall, drifting out to the hang plane behind the back
    for j, f in enumerate((0.35, 0.7)):
        z = leave.z + (tip_z - leave.z) * f
        # everything from the ears back is routed behind the shoulders to the hang plane
        y = leave.y + (max(BACK_Y, leave.y) - leave.y) * min(1.0, f * 2.2)
        pts.append(Vector((x0, y, z)))
    # the tip keeps the curvature: it eases inward toward the spine and a touch toward the body
    last = pts[-1]
    pts.append(Vector((x0 - tip_curl * 0.6 * (1 if x0 > 0 else -1), last.y - 0.02, tip_z + 0.12)))
    pts.append(Vector((x0 - tip_curl * (1 if x0 > 0 else -1), last.y - 0.05, tip_z)))
    strand(name, col, mat, pts, width, thick=0.02, fold=FOLD, swell=1.0, peak=0.05, taper_from=0.55,
           taper_pow=1.0, segs=56, root_round=0.04, tone=tone)


for s in (-1, 1):
    side = "L" if s < 0 else "R"
    straight_side(f"H_L9_Side{side}", s, 26, 42, 3.78, -0.66, 0.21, GAP + 0.03, 1)

# back: one centre lock plus five per side, from 112 to 172 degrees around; longer in the middle
BACK = [(112, 3.55, 0.28, 2), (124, 3.45, 0.3, 1), (136, 3.38, 0.32, 3), (148, 3.3, 0.32, 2), (160, 3.26, 0.32, 1)]
# sides of the head: over the ears and down behind the shoulders (closes the gap between the
# side lock at the face corner and the back)
SIDES = [(66, 3.72, 0.28, 2), (78, 3.66, 0.3, 3), (90, 3.6, 0.3, 1), (101, 3.56, 0.3, 2)]
for s in (-1, 1):
    side = "L" if s < 0 else "R"
    for k, (phi, tz, w, tone) in enumerate(SIDES):
        back_lock(f"H_L9_Ear{side}{k}", s * phi, tz, w, GAP + 0.012 * (k % 3), 0.03, tone, drift=38 - 6 * k)
back_lock("H_L9_BackC", 180, 3.2, 0.32, GAP + 0.02, 0.0, 3)
for s in (-1, 1):
    side = "L" if s < 0 else "R"
    for k, (phi, tz, w, tone) in enumerate(BACK):
        back_lock(f"H_L9_Back{side}{k}", s * phi, tz, w, GAP + 0.012 * ((k + 1) % 3), 0.04 + 0.01 * k, tone)
# crown: short locks radiating from the exact centre of the crown; the converging roots of all
# the long locks otherwise leave a bare circle on top
for i in range(10):
    phi = i * 36 + 18
    strand(f"H_L9_Crown{i}", col, mat, [head_point(0.5, phi, GAP + 0.05), head_point(14, phi, GAP + 0.05),
                                        head_point(30, phi, GAP + 0.045)],
           0.2, thick=0.016, fold=FOLD, swell=1.15, peak=0.5, taper_from=0.6, taper_pow=1.0, segs=12, tone=2)
print("HAIR", len(col.objects), "objects")
