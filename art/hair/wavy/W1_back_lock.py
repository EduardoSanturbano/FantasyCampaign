"""Wavy style, study W1: one back lock, thick (centre) and thin (edge) versions.

From the user's analysis of a long wavy catalog hair:
- wider fold (~150 deg, less folded than the straight style's 115);
- centre locks much thicker than edge locks;
- roots on the part LINE at the top (not a single point);
- over the round dome, then the approved soft arc in the first half of the fall, and from about
  the middle down an S (one full wave), the tip continuing the movement.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- W1_back_lock.py W1 study
"""

WAVY_FOLD = 150


def wavy_back_lock(name, phi, width, tip_z, root_theta, *, wave=0.26, tone=2):
    gap = wing_gap(width, WAVY_FOLD) + 0.02
    head = [round_out(head_point(th, phi, gap + 0.1 * math.sin(math.pi * min(th, 90) / 120)), gap)
            for th in [root_theta + (90 - root_theta) * k for k in (0, 0.25, 0.5, 0.72, 0.88, 1.0)]]
    leave = head[-1]
    y_end = max(leave.y, HANG_Y)

    on_axis = abs(phi) >= 179
    toward_centre = -1 if leave.x > 0 else 1

    def smooth(k):
        k = min(max(k, 0.0), 1.0)
        return k * k * (3 - 2 * k)

    def path(f, pinch):
        x = leave.x * (1.0 + 0.12 * math.sin(math.pi * f) - 0.15 * f)
        y = leave.y + (y_end - leave.y) * math.sin(math.pi / 2 * f)
        if f > pinch:
            k = (f - pinch) / (1 - pinch)
            s = math.sin(math.pi * min(k / 0.9, 1.0))        # out, then back in (the S, seen from the side)
            flick = max(0.0, (k - 0.85) / 0.15) ** 2          # the tip turns outward at the very end
            if on_axis:
                y += wave * (0.9 * s + 0.6 * flick)
            else:
                x += toward_centre * wave * s * 0.8
                y += wave * 0.4 * flick
        return Vector((x, y, leave.z + (tip_z - leave.z) * f))

    def build(pinch):
        return head + [path(i / 16, pinch) for i in range(1, 17)]

    def lengths(pts):
        h = sum((b - a).length for a, b in zip(head, head[1:]))
        f = sum((b - a).length for a, b in zip(pts[len(head) - 1:], pts[len(head):]))
        return h, f

    if on_axis:
        # the waist of the peanut, and the start of the S, sit at EXACTLY half of the whole lock
        pts = build(0.5)
        h, fl = lengths(pts)
        pinch = (0.5 * (h + fl) - h) / fl
        pts = build(pinch)
        h, fl = lengths(pts)
        pinch = (0.5 * (h + fl) - h) / fl
        pts = build(pinch)

        def peanut(t):  # rounded from root to tip: two lobes and a waist at t = 0.5
            return math.sin(math.pi * t) ** 0.55 * (1 - 0.34 * math.exp(-((t - 0.5) / 0.11) ** 2))

        strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, width_profile=peanut,
               segs=120, tone=tone)
    else:  # the edge lock: unchanged
        pts = build(0.5)
        h, fl = lengths(pts)
        pinch_t = (h + fl * 0.5) / (h + fl)
        strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, swell=1.0, peak=0.05,
               taper_from=0.88, taper_pow=1.0, dip=0.32, dip_at=pinch_t,
               segs=110, root_round=0.12, root_v=True, tone=tone)


wavy_back_lock("W1_Thick", 180, 0.5, 2.0, 30, tone=2)   # centre: thick, rooted further back
wavy_back_lock("W1_Thin", 142, 0.24, 2.3, 30, tone=3)   # edge: thin, a little shorter
