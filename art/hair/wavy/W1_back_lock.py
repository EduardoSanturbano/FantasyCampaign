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

    def path(f):
        x = leave.x * (1.0 + 0.12 * math.sin(math.pi * f) - 0.15 * f)
        y = leave.y + (y_end - leave.y) * math.sin(math.pi / 2 * f)
        # the S SHIFTS the hair and keeps the space gained (a smooth step, not a wave that returns),
        # after a small opposite dip where it begins
        step = smooth((f - 0.5) / 0.5) - 0.25 * math.exp(-((f - 0.53) / 0.05) ** 2)
        if on_axis:
            y += wave * 1.2 * step          # the centre lock moves in depth, staying symmetric
        else:
            x += toward_centre * wave * step
        return Vector((x, y, leave.z + (tip_z - leave.z) * f))

    pts = head + [path(i / 12) for i in range(1, 13)]
    # where the S begins along the whole lock (head part + fall), so the narrowing and the dip sit
    # inside the S: the tip closes within the movement instead of stretching out after it
    head_len = sum((b - a).length for a, b in zip(head, head[1:]))
    fall_len = sum((b - a).length for a, b in zip(pts[len(head) - 1:], pts[len(head):]))
    s_start = (head_len + fall_len * 0.5) / (head_len + fall_len)
    strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, swell=1.0, peak=0.05,
           taper_from=s_start, taper_s=True, dip=0.12, dip_at=s_start + 0.02,
           segs=96, root_round=0.12, root_v=True, tone=tone)


wavy_back_lock("W1_Thick", 180, 0.5, 2.0, 30, tone=2)   # centre: thick, rooted further back
wavy_back_lock("W1_Thin", 142, 0.24, 2.3, 30, tone=3)   # edge: thin, a little shorter
