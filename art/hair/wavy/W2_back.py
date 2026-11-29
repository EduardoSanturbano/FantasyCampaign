"""Wavy style, study W2: the whole back.

Following the user's 4-view analysis (notes.md, style B) and the sketches:
- The CENTRE lock is completely different from the others: it is the approved W1 lock
  (kit wavy_back_lock: V root further back, full-length peanut, S in depth from the waist).
- The OTHER locks come out of a LINE: the CENTRE line of the head, running front to back down the
  middle (seen from above, like a part; the user drew it over our top view). Each lock starts at its
  own point on that line and goes sideways and down to its position. The roots are NESTED CHEVRONS
  (the user's sketch on the reference top view): the centre lock's V on top, then each pair forms a
  bigger V around the previous one, one layer below it and further forward; widths go down from the
  middle (size hierarchy).
- Only the CENTRE lock is a peanut. The others are STRAIGHT: uniform width (thick in the middle,
  thinner outward), shortening only at the tip. Repeated peanuts slide into each other.
- The whole hair is glued together and only separates where the tips shorten: the S sits at the
  same heights for every lock, so they wave in step.
- Each lock keeps the approved movement: waist at half, the S from the waist; the S GAINS space
  outward and back and keeps it (from above the lower part is visibly further out), tip flicks out.
- [Back] tips at different heights (irregular, not mirrored).
Pending: elbow contour, side locks, fringe.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- W2_back.py W2 study
"""

CENTRE_Y = 0.3        # where the centre lock's V root sits on the line (top layer)
ROW_STEP = 0.11       # each next pair roots this much further forward on the line


def smooth(k):
    k = min(max(k, 0.0), 1.0)
    return k * k * (3 - 2 * k)


S_TOP, S_LEN = 3.8, 1.75   # the S lives at the same HEIGHTS for every lock (about the centre lock's
                           # waist downward), so the whole hair moves together, glued


def straight_profile(t):
    """The other locks are NOT peanuts (repeated peanuts slide into each other): uniform width,
    the root opening quickly at the line, shortening only at the tip, where the locks separate."""
    root = 0.3 + 0.7 * smooth(t / 0.1)
    tip = 1.0 if t < 0.84 else math.cos(math.pi / 2 * (t - 0.84) / 0.16) ** 0.8
    return root * tip


def line_lock(name, row, phi, width, tip_z, tone, wave=0.34):
    """Row 0 wraps the centre lock's root, row 1 wraps row 0, ...: nested chevrons on the centre
    line, each pair a V with its apex on the line, one layer BELOW the previous, bigger and further
    forward. Straight lock of uniform width (thick in the middle), glued to its neighbours."""
    gap = max(0.118 - 0.008 * row, wing_gap(width, WAVY_FOLD) + 0.012) + (0.004 if phi > 180 else 0.0)
    side = 1 if math.sin(math.radians(phi)) > 0 else -1
    root = round_out(Vector((-side * 0.03, CENTRE_Y - ROW_STEP * (row + 1), 5.4)), gap)
    over = [round_out(head_point(th, phi, gap + 0.1 * math.sin(math.pi * min(th, 90) / 120)), gap)
            for th in (55, 70, 82, 90)]
    head = [root, round_out(root.lerp(over[0], 0.5), gap)] + over
    leave = head[-1]
    y_end = max(leave.y, HANG_Y)
    # the space is gained outward AND back (behind the arm), so from above the lower part shows
    out_dir = Vector((leave.x * 0.55, max(leave.y, 0.0) + 0.35, 0)).normalized()

    def path(f):
        x = leave.x * (1.0 + 0.12 * math.sin(math.pi * f) - 0.15 * f)
        y = leave.y + (y_end - leave.y) * math.sin(math.pi / 2 * f)
        z = leave.z + (tip_z - leave.z) * f
        p = Vector((x, y, z))
        k = (S_TOP - z) / S_LEN                      # shared heights: every lock waves in step
        if k > 0:
            gain = 1.5 * smooth(k / 0.5)                                       # move out and KEEP it
            back = 0.5 * math.sin(math.pi * min(max((k - 0.45) / 0.55, 0.0), 1.0))  # the S swing
            flick = max(0.0, (f - 0.88) / 0.12) ** 2                           # own tip turns out
            p += out_dir * wave * (gain - back + 0.5 * flick)
        return p

    pts = head + [path(i / 20) for i in range(1, 21)]
    strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, width_profile=straight_profile,
           segs=120, tone=tone)


# the centre: the approved lock (same shape), a bigger depth S so the space gained shows from above
wavy_back_lock(col, MAT, "W2_C", 180, 0.5, 1.95, 30, wave=0.38, tone=2)

# pairs, from the centre outward: (phi, width, tone); size hierarchy, thick near the middle
SIDE = [(160, 0.42, 3), (141, 0.36, 1), (123, 0.31, 2), (106, 0.28, 3), (90, 0.26, 1)]
TIPS_R = [2.18, 2.02, 2.36, 2.2, 2.55]   # different heights, and different on each side
TIPS_L = [2.08, 2.3, 2.12, 2.45, 2.38]
for k, (phi, w, tone) in enumerate(SIDE):
    line_lock(f"W2_R{k}", k, phi, w, TIPS_R[k], tone)
    line_lock(f"W2_L{k}", k, 360 - phi, w, TIPS_L[k], (tone + 1) % 4)
