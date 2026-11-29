"""Study L9: the long part of the hair, on the L8 front (calm fringe + wavy side locks, kept as is).

Back locks: wider, leaving points close together at the crown. Each follows the head down to the
nape, then falls in one soft convex arc (the natural curve of hair: swelling slightly, then
closing toward the end); no S anywhere. The width only drops at the tips. Long: past the waist.
Every lock (fringe, side, back) leaves one shared root at the top of the head, so the top reads as
one whole instead of parts built separately.
Hair over the ears falls outward in its own direction, even into the arm; bending it around the
shoulder distorts the shape and leaves gaps.
Symmetric by rule."""

from pathlib import Path

exec((Path(bpy.data.filepath).parent.parent / "hair" / "scripts" / "hair_L8.py").read_text(encoding="utf-8"))
col.name = "H_L9"

HANG_Y = 0.7   # behind the torso (back face at y 0.5)


VOLUME = 0.1   # extra lift over the head: the hair's silhouette is a round dome, not hugging the skull
BULGE, CLOSE = 0.16, 0.2   # the fall swells outward then closes gently (one convex arc)
DOME = Vector((0, 0, 4.6))         # centre and radii of the round outer surface of the hair
DOME_RAD = Vector((0.78, 0.8, 0.76))  # encloses the head plus the lock's wing clearance everywhere


def round_out(p, gap):
    """Place p exactly on the round dome along its direction from the dome centre, so the outline
    is round whatever the head's shape (the dome encloses the head with clearance)."""
    d = p - DOME
    r = Vector(((DOME_RAD.x + gap * 0.3), (DOME_RAD.y + gap * 0.3), (DOME_RAD.z + gap * 0.3)))
    k = (d.x / r.x) ** 2 + (d.y / r.y) ** 2 + (d.z / r.z) ** 2
    return DOME + d / math.sqrt(k) if k > 0 else p


def straight_lock(name, phi, tip_z, width, gap, tip_curl, tone, spread=1.0, behind=True, leave_theta=90,
                  bulge=None, close=None):
    """From the shared root at the top, over the head with growing volume to the leave point,
    then a straight line in its own direction (near vertical, behind the back), keeping its full
    width almost to the end; only the tip curves."""
    # the hair's outer surface is a round dome even though the head is a flat-topped rounded square:
    # points are pushed out onto an ellipsoid enclosing the head (more lift at the corners)
    head = [round_out(head_point(th, phi, gap + VOLUME * math.sin(math.pi * min(th, 90) / 120)), gap)
            for th in (0.5, 22, 42, 62, 78, leave_theta)]
    leave = head[-1]
    y_end = max(leave.y, HANG_Y) if behind else leave.y + 0.05
    pts = list(head)
    # the natural curve of the hair: one soft convex arc (no S). It swells a little outward in the
    # first half and closes gently toward the end, like an elongated oval; width only drops at the tip.
    def arc(f):
        b = BULGE if bulge is None else bulge
        c = CLOSE if close is None else close
        x = leave.x * (spread + b * math.sin(math.pi * f) - c * f)
        y = leave.y + (y_end - leave.y) * math.sin(math.pi / 2 * f)
        return Vector((x, y, leave.z + (tip_z - leave.z) * f))
    for f in (0.2, 0.4, 0.6, 0.8):
        pts.append(arc(f))
    tip = arc(1.0)
    end = tip.copy()
    end.x += tip_curl                      # only the tip bends
    end.z += 0.04
    pts.append(end)
    strand(name, col, mat, pts, width, thick=0.02, fold=FOLD, swell=1.0, peak=0.05, taper_from=0.86,
           taper_pow=1.0, segs=72, root_round=0.012, tone=tone)


# back: centre + five per side; long (past the waist, a bit longer than the reference model)
BACK = [(112, 2.15, 0.32, 2), (124, 2.05, 0.34, 1), (136, 1.98, 0.34, 3), (148, 1.92, 0.34, 2), (160, 1.88, 0.34, 1)]
straight_lock("H_L9_BackC", 180, 1.85, 0.34, GAP + 0.02, 0.0, 3)
for s in (-1, 1):
    side = "L" if s < 0 else "R"
    for k, (phi, tz, w, tone) in enumerate(BACK):
        straight_lock(f"H_L9_Back{side}{k}", s * phi, tz, w, GAP + 0.012 * ((k + 1) % 3), -s * (0.03 + 0.01 * k), tone)

# over the ears: same straight fall in their own direction (into the arm is fine)
SIDES = [(66, 2.6, 0.3, 2), (78, 2.5, 0.32, 3), (90, 2.4, 0.32, 1), (101, 2.3, 0.32, 2)]
for s in (-1, 1):
    side = "L" if s < 0 else "R"
    for k, (phi, tz, w, tone) in enumerate(SIDES):
        straight_lock(f"H_L9_Ear{side}{k}", s * phi, tz, w, GAP + 0.012 * (k % 3), -s * 0.03, tone,
                      spread=1.0, behind=False, bulge=0.03, close=0.12)  # continue the head's circle
# one short lock over the shared root closes the slit between the fringe roots and the back roots
strand("H_L9_RootCover", col, mat, [head_point(0.5, 180, GAP + 0.03), head_point(6, 0, GAP + 0.035),
                                    head_point(16, 0, GAP + 0.03)],
       0.2, thick=0.016, fold=FOLD, swell=1.1, peak=0.5, taper_from=0.55, taper_pow=1.0, segs=12, tone=2)
print("HAIR", len(col.objects), "objects")
