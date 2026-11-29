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


def wavy_back_lock(name, phi, width, tip_z, root_theta, *, wave=0.11, tone=2):
    gap = wing_gap(width, WAVY_FOLD) + 0.02
    head = [round_out(head_point(th, phi, gap + 0.1 * math.sin(math.pi * min(th, 90) / 120)), gap)
            for th in [root_theta + (90 - root_theta) * k for k in (0, 0.25, 0.5, 0.72, 0.88, 1.0)]]
    leave = head[-1]
    y_end = max(leave.y, HANG_Y)

    def path(f):
        x = leave.x * (1.0 + 0.12 * math.sin(math.pi * f) - 0.15 * f)
        y = leave.y + (y_end - leave.y) * math.sin(math.pi / 2 * f)
        if f > 0.5:  # the S: one full wave over the lower half, out then back in
            s = wave * math.sin(2 * math.pi * (f - 0.5) / 0.5)
            if abs(phi) >= 179:   # the centre lock sits on the axis: it waves in depth, staying symmetric;
                y += s * 2.2      # big enough to push out past the head's outline (readable from the top)
            else:                 # locks off the axis wave sideways
                x += s
        return Vector((x, y, leave.z + (tip_z - leave.z) * f))

    pts = head + [path(i / 10) for i in range(1, 11)]
    on_axis = abs(phi) >= 179
    strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, swell=1.0, peak=0.05, taper_from=0.85,
           taper_pow=1.0, segs=90, root_round=0.12, root_v=True, tone=tone,
           # on the axis the S lives in the edges (mirrored), so it reads from the back and stays symmetric
           edge_wave=0.32 if on_axis else 0.0, edge_wave_from=0.5, edge_waves=1.0)  # wide locks need a long rounded root


wavy_back_lock("W1_Thick", 180, 0.5, 2.0, 30, tone=2)   # centre: thick, rooted further back
wavy_back_lock("W1_Thin", 142, 0.24, 2.3, 30, tone=3)   # edge: thin, a little shorter
