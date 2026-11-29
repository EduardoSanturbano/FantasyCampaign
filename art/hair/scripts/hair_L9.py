"""Study L9: the long part of the hair, on the L8 front (calm fringe + wavy side locks, kept as is).

Back locks: wider, leaving points close together at the crown. Each follows the head down to the
nape, then goes STRAIGHT in its own direction; only the tip curves (no S anywhere). The movement
comes from the direction each lock travels: they fan slightly outward. Long: down to the waist.
Hair over the ears falls outward in its own direction, even into the arm; bending it around the
shoulder distorts the shape and leaves gaps. Crown: short locks from the exact centre.
Symmetric by rule."""

from pathlib import Path

exec((Path(bpy.data.filepath).parent.parent / "hair" / "scripts" / "hair_L8.py").read_text(encoding="utf-8"))
col.name = "H_L9"

HANG_Y = 0.7   # behind the torso (back face at y 0.5)


def straight_lock(name, phi, tip, width, gap, tip_curl, tone, leave_theta=92):
    """Over the head from the crown to the leave point, then a straight line to `tip` (x, y, z),
    with the curvature only in the last stretch (tip_curl: sideways shift of the very end)."""
    head = [head_point(th, phi, gap) for th in (8, 34, 60, 80, leave_theta)]
    leave = head[-1]
    tip = Vector(tip)
    d = tip - leave
    pts = list(head)
    for f in (0.3, 0.6, 0.85):             # collinear points keep the long part straight
        pts.append(leave + d * f)
    end = tip.copy()
    end.x += tip_curl                      # only the tip bends
    end.z += 0.04
    pts.append(end)
    strand(name, col, mat, pts, width, thick=0.02, fold=FOLD, swell=1.0, peak=0.05, taper_from=0.6,
           taper_pow=1.0, segs=64, root_round=0.04, tone=tone)


# back: centre + five per side; tips fan slightly outward; longer in the middle
BACK = [(112, 2.75, 0.3, 2), (124, 2.65, 0.32, 1), (136, 2.55, 0.32, 3), (148, 2.48, 0.32, 2), (160, 2.42, 0.32, 1)]
straight_lock("H_L9_BackC", 180, (0.0, HANG_Y + 0.04, 2.38), 0.32, GAP + 0.02, 0.0, 3)
for s in (-1, 1):
    side = "L" if s < 0 else "R"
    for k, (phi, tz, w, tone) in enumerate(BACK):
        leave = head_point(92, s * phi, GAP)
        tip = (leave.x * 1.35, max(leave.y, HANG_Y) + 0.04, tz)
        straight_lock(f"H_L9_Back{side}{k}", s * phi, tip, w, GAP + 0.012 * ((k + 1) % 3),
                      -s * (0.03 + 0.01 * k), tone)

# over the ears: fall outward in their own direction (into the arm is fine)
SIDES = [(66, 3.0, 0.28, 2), (78, 2.92, 0.3, 3), (90, 2.86, 0.3, 1), (101, 2.8, 0.3, 2)]
for s in (-1, 1):
    side = "L" if s < 0 else "R"
    for k, (phi, tz, w, tone) in enumerate(SIDES):
        leave = head_point(92, s * phi, GAP)
        tip = (leave.x + s * 0.42, leave.y + 0.08, tz)
        straight_lock(f"H_L9_Ear{side}{k}", s * phi, tip, w, GAP + 0.012 * (k % 3), -s * 0.03, tone)

# crown: short locks from the exact centre, lying on the head (no spiky outline)
for i in range(10):
    phi = i * 36 + 18
    strand(f"H_L9_Crown{i}", col, mat, [head_point(0.5, phi, GAP + 0.03), head_point(14, phi, GAP + 0.03),
                                        head_point(30, phi, GAP + 0.028)],
           0.24, thick=0.016, fold=FOLD, swell=1.1, peak=0.5, taper_from=0.6, taper_pow=1.0, segs=12, tone=2)
print("HAIR", len(col.objects), "objects")
