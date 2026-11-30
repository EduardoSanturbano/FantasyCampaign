"""Wavy style, study W5: the fringe, first as a DRAFT of 3 big blocks (size and position only); each
block will be split into locks later. Built on top of the finished back (W4).

The reference (front view): the side locks come out from BEHIND the fringe, so the fringe comes first.
Three pieces, NOT symmetric, from a part slightly off centre at the front end of the root line:
- A (left of the front view, as in the reference): the biggest, sweeping to that side, long, down past the eye
  to the cheek;
- B (middle): narrower and shorter, UNDER the other two (they reach over it);
- C (right of the front view): medium, sweeping to its side, shorter than A.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- W5_fringe.py W5 study
"""
from pathlib import Path

exec(Path(r"C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/W4_rebuild.py").read_text(encoding="utf-8"))

# the back ends in a STRAIGHT line across the head (its front band goes straight sideways): the
# fringe roots sit on that line, each block at its own place along it
Y_FRONT = y - PAIRS[-1][2] / 2


def theta_for_z(phi, z, gap):
    """The angle down the head surface (from the top) whose point is at height z."""
    th = 40.0
    while head_point(th, phi, gap).z > z and th < 140:
        th += 0.5
    return th


def cut_at_front_line(ob, y_cut):
    """The root is a CUT along the straight line where the back ends (like the back locks are cut on
    the centre line): everything behind the line is removed."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5,
                           plane_co=(0, y_cut, 0), plane_no=(0, -1, 0), clear_inner=True)
    bm.to_mesh(ob.data)
    bm.free()


def fringe_block(name, x_root, phi_tip, tip_z, width, gap_extra, tone, bow=0.0, from_under=None):
    """One big block: its root a full-width CUT on the straight line, then over the front of the dome
    and down in front of the face, one crescent turn toward its side, full width to ~60%, then
    narrowing to the tip."""
    gap = wing_gap(width, WAVY_FOLD) + 0.02 + gap_extra
    th_tip = theta_for_z(phi_tip, tip_z, gap)
    phi_root = math.degrees(math.atan2(x_root, -Y_FRONT))
    th0 = 5.0
    while round_out(head_point(th0, phi_root, gap), gap).y > Y_FRONT and th0 < 80:
        th0 += 0.5
    if from_under is not None:   # starts hidden under other blocks, further down (no cut on the line)
        th0 = from_under
    pts = []
    for i in range(13):
        s = i / 12
        th = th0 + (th_tip - th0) * s
        # the turn toward its side is spread along the block: turning early on a block this wide
        # bent it tighter than its half-width and the inner edge folded over itself (a crease)
        ph = phi_root + (phi_tip - phi_root) * s
        p = head_point(th, ph, gap + bow * math.sin(math.pi * s))
        if th < 95:   # over the top: on the round hair dome, easing onto the face (no square look, no step)
            p = p.lerp(round_out(p, gap), 1 - smooth((th - 35) / 60))
        pts.append(p)
    if from_under is not None:
        return strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, swell=1.0, peak=0.05,
                      taper_from=0.62, taper_pow=1.0, segs=64, root_round=0.25, tone=tone)
    # built from BEHIND the line (straight back over the dome), then cut on the line: full width there
    back = Vector((pts[0].x, pts[0].y + 0.16, 0.0))
    back.z = dome_z(back.x, back.y, gap)
    ob = strand(name, col, MAT, [back] + pts, width, thick=0.022, fold=WAVY_FOLD, swell=1.0, peak=0.05,
                taper_from=0.62, taper_pow=1.0, segs=64, root_round=0.0, tone=tone)
    cut_at_front_line(ob, Y_FRONT + 0.02)   # a hair under the back's front band: no seam of scalp
    return ob


# (name, root x on the line, phi at the tip, tip height, width, layer, tone). The three roots TILE
# the line side by side (A on the left of the front view, B in the middle on top, C on the right);
# A big and long, C medium and shorter than A.
# (not wider than ~0.5: a flat block wider than that cannot bend round the head's curve without a
# crease; the outer ends of the line are for the side locks, which come out from behind the fringe)
# Personality: the MIDDLE block is narrower, shorter and lies UNDER the two side blocks, which reach
# over it toward the middle; that also closes the two notches the roots made between the blocks.
# the middle one comes OUT FROM BETWEEN the two side blocks: it starts hidden under them, lower on
# the forehead, and hangs lower
fringe_block("W5_FB", 0.0, -2, 4.48, 0.42, 0.0, 2, bow=0.02, from_under=42)
# The two side blocks meet EDGE TO EDGE on the line at x = 0 (they do not overlap each other) and
# part going down; the middle one starts under their meeting point and fills the gap between them,
# its edges under theirs (connected to both). The right block is wide enough to leave no notch.
fringe_block("W5_FA", -0.29, -60, 4.2, 0.58, 0.014, 1, bow=0.05)    # [-0.58, 0.0]
fringe_block("W5_FC", 0.29, 56, 4.35, 0.58, 0.018, 3, bow=0.04)     # [0.0, 0.58]
