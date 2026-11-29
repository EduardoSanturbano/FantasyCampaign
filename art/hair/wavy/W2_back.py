"""Wavy style, study W2: the whole back.

Following the user's 4-view analysis (notes.md, style B) and the sketches:
- The CENTRE lock is completely different from the others: it is the approved W1 lock
  (kit wavy_back_lock: V root further back, full-length peanut, S in depth from the waist).
- The OTHER locks come out of a LINE: a STRAIGHT segment across the top of the head (the purple
  line in the user's sketch, from one side to the other, slightly behind the centre), not a point
  and not an arc following the head's contour: each lock starts at its own place on that segment,
  its root edge sitting on it (not pointed), and runs back and down at its own angle. Widths measured along the line: thick in the middle, thin at the edges.
- Each lock keeps the approved movement: waist at half, the S from the waist away from the body,
  the tip flicking out; taper only at the end.
- [Back] tips at different heights (irregular, not mirrored).
Pending: elbow contour, side locks, fringe.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- W2_back.py W2 study
"""

LINE_Y, LINE_HALF = 0.14, 0.52   # the root line: a STRAIGHT segment across the top of the head (seen
                                 # from above), slightly behind the centre, from one side to the other


def smooth(k):
    k = min(max(k, 0.0), 1.0)
    return k * k * (3 - 2 * k)


def line_root_profile(t):
    """The approved peanut (waist at half, rounded tip), but the root sits flat on the line
    instead of opening from a point."""
    root = 0.72 + 0.28 * smooth(t / 0.2)
    tip = math.sin(math.pi * t) ** 0.55 if t > 0.5 else 1.0
    return root * tip * (1 - 0.34 * math.exp(-((t - 0.5) / 0.11) ** 2))


def line_lock(name, phi, width, tip_z, gap_extra, tone, wave=0.26):
    gap = wing_gap(width, WAVY_FOLD) + 0.02 + gap_extra
    # root: its own point on the straight line (position along the line follows its angle around)
    u = max(-1.0, min(1.0, (phi - 180) / 90))
    root = round_out(Vector((-u * LINE_HALF, LINE_Y, 5.4)), gap)
    # then over the dome, straight back and down at its own angle
    over = [round_out(head_point(th, phi, gap + 0.1 * math.sin(math.pi * min(th, 90) / 120)), gap)
            for th in (55, 70, 82, 90)]
    head = [root, root.lerp(over[0], 0.5)] + over
    leave = head[-1]
    y_end = max(leave.y, HANG_Y)
    out_dir = Vector((leave.x, leave.y, 0)).normalized()   # away from the body

    def path(f, pinch):
        x = leave.x * (1.0 + 0.12 * math.sin(math.pi * f) - 0.15 * f)
        y = leave.y + (y_end - leave.y) * math.sin(math.pi / 2 * f)
        p = Vector((x, y, leave.z + (tip_z - leave.z) * f))
        if f > pinch:
            k = (f - pinch) / (1 - pinch)
            s = math.sin(math.pi * min(k / 0.9, 1.0))     # out, then back in
            flick = max(0.0, (k - 0.85) / 0.15) ** 2       # the tip turns outward at the very end
            p += out_dir * wave * (0.9 * s + 0.6 * flick)
        return p

    def build(pinch):
        return head + [path(i / 16, pinch) for i in range(1, 17)]

    def lengths(pts):
        h = sum((b - a).length for a, b in zip(head, head[1:]))
        fl = sum((b - a).length for a, b in zip(pts[len(head) - 1:], pts[len(head):]))
        return h, fl

    pts = build(0.5)
    for _ in range(2):  # waist (and the start of the S) at exactly half of the whole lock
        h, fl = lengths(pts)
        pts = build((0.5 * (h + fl) - h) / fl)
    strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, width_profile=line_root_profile,
           segs=120, tone=tone)


# the centre: the approved lock, unchanged
wavy_back_lock(col, MAT, "W2_C", 180, 0.5, 1.95, 30, tone=2)

# along the crosswise line, outward from the centre: (phi, width, tone); thick near the middle
SIDE = [(160, 0.42, 3), (141, 0.36, 1), (123, 0.31, 2), (106, 0.28, 3), (90, 0.26, 1)]
TIPS_R = [2.18, 2.02, 2.36, 2.2, 2.55]   # different heights, and different on each side
TIPS_L = [2.08, 2.3, 2.12, 2.45, 2.38]
for k, (phi, w, tone) in enumerate(SIDE):
    g = 0.014 * ((k + 1) % 3)
    line_lock(f"W2_R{k}", phi, w, TIPS_R[k], g, tone)
    line_lock(f"W2_L{k}", 360 - phi, w, TIPS_L[k], g + 0.007, (tone + 1) % 4)
