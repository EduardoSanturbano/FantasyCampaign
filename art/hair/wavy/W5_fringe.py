"""Wavy style, study W5: the fringe, first as a DRAFT of 3 big blocks (size and position only); each
block will be split into locks later. Built on top of the finished back (W4).

The reference (front view): the side locks come out from BEHIND the fringe, so the fringe comes first.
Three pieces, NOT symmetric, from a part slightly off centre at the front end of the root line:
- A (left of the front view, as in the reference): the biggest, sweeping to that side, long, down past the eye
  to the cheek;
- B (middle): narrower, down between the eyes to about the nose, on top of the other two;
- C (right of the front view): medium, sweeping to its side, shorter than A.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- W5_fringe.py W5 study
"""
from pathlib import Path

exec(Path(r"C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/W4_rebuild.py").read_text(encoding="utf-8"))

PART_THETA = 22        # the roots: right in front of the last band of the back (no scalp between)


def theta_for_z(phi, z, gap):
    """The angle down the head surface (from the top) whose point is at height z."""
    th = 40.0
    while head_point(th, phi, gap).z > z and th < 140:
        th += 0.5
    return th


def fringe_block(name, phi_root, phi_tip, tip_z, width, gap_extra, tone, bow=0.0):
    """One big block: from the part over the front of the dome and down in front of the face. One
    crescent sweep (the turn toward its side fades toward the tip), full width to about half, then
    narrowing to the tip."""
    gap = wing_gap(width, WAVY_FOLD) + 0.02 + gap_extra
    th_tip = theta_for_z(phi_tip, tip_z, gap)
    pts = []
    for i in range(13):
        s = i / 12
        th = PART_THETA + (th_tip - PART_THETA) * s
        ph = phi_root + (phi_tip - phi_root) * math.sin(math.pi / 2 * s)   # crescent: turns early
        p = head_point(th, ph, gap + bow * math.sin(math.pi * s))
        if th < 70:   # over the top: on the round hair dome (no square silhouette)
            p = p.lerp(round_out(p, gap), 1 - smooth((th - 50) / 20))
        pts.append(p)
    return strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, swell=1.0, peak=0.05,
                  taper_from=0.6, taper_pow=1.0, segs=60, root_round=0.04, tone=tone)


# (name, phi at the root, phi at the tip, tip height, width, layer, tone): each block starts at its
# own place along the front edge of the roots (side by side, the part slightly to the character's
# left, between B and C); A big and long, B in the middle on top, C medium and shorter than A
# (mirrored so A shows on the LEFT of the front view, as in the reference)
fringe_block("W5_FA", -28, -60, 4.2, 0.72, 0.0, 1, bow=0.05)
fringe_block("W5_FC", 40, 56, 4.35, 0.6, 0.012, 3, bow=0.04)
fringe_block("W5_FB", 6, -8, 4.45, 0.46, 0.026, 2, bow=0.03)
