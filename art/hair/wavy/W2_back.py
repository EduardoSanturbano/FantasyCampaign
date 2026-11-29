"""Wavy style, study W2: the whole back, built only from the APPROVED back lock (W1 centre lock):
a peanut over the whole lock with the waist at exactly half, the S from the waist (out, back in,
tip flicking out), taper only as the end of the peanut. The warped edge-lock variant is NOT used.

Checklist covered here (notes.md, style B):
- [Top] roots along the PART LINE (not one point): each lock starts at its own place on the line
  and fans over the dome to its position.
- [Top] centre locks much thicker, thinning toward the edges.
- [Back] tips end at different heights (irregular, and not mirrored: the style is asymmetric).
- [Side] the S from the middle of each lock: it moves away from the body and back (for the centre
  lock that is exactly the approved depth movement).
Pending: elbow contour (checked in the render), side locks, fringe.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- W2_back.py W2 study
"""


def smooth(k):
    k = min(max(k, 0.0), 1.0)
    return k * k * (3 - 2 * k)


def peanut(t):  # rounded root to tip, two lobes, waist at t = 0.5 (the approved profile)
    return math.sin(math.pi * t) ** 0.55 * (1 - 0.34 * math.exp(-((t - 0.5) / 0.11) ** 2))


def line_lock(name, phi_target, width, tip_z, root_theta, gap_extra, tone, wave=0.26):
    """The approved lock, rooted on the part line (x = 0, at root_theta behind the crown), fanning
    over the dome to phi_target, then the fall with the S from the waist along its own outward
    direction (away from the body)."""
    gap = wing_gap(width, WAVY_FOLD) + 0.02 + gap_extra
    thetas = [root_theta + (90 - root_theta) * k for k in (0, 0.2, 0.4, 0.6, 0.78, 0.9, 1.0)]
    head = []
    for th in thetas:
        f = smooth((th - root_theta) / (70 - root_theta))
        phi = 180 + (phi_target - 180) * f           # from the line toward the lock's own direction
        head.append(round_out(head_point(th, phi, gap + 0.1 * math.sin(math.pi * min(th, 90) / 120)), gap))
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
    for _ in range(2):  # the waist (and the start of the S) at exactly half of the whole lock
        h, fl = lengths(pts)
        pts = build((0.5 * (h + fl) - h) / fl)
    strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, width_profile=peanut, segs=120, tone=tone)


# centre (on the axis), then outward on each side: (target phi, width, root theta on the line, tone)
SIDE = [(158, 0.44, 24, 3), (138, 0.38, 18, 1), (119, 0.33, 13, 2), (102, 0.29, 9, 3), (86, 0.26, 6, 1)]
# tips at different heights, and different on each side (asymmetric)
TIPS_R = [2.18, 2.02, 2.36, 2.2, 2.55]
TIPS_L = [2.08, 2.3, 2.12, 2.45, 2.38]

line_lock("W2_C", 180, 0.5, 1.95, 30, 0.0, 2)
for k, (phi, w, rt, tone) in enumerate(SIDE):
    g = 0.014 * ((k + 1) % 3)
    line_lock(f"W2_R{k}", phi, w, TIPS_R[k], rt, g, tone)
    line_lock(f"W2_L{k}", -phi + 360, w, TIPS_L[k], rt, g + 0.007, (tone + 1) % 4)
