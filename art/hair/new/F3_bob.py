"""F3: chin-length bob (feminine). A new silhouette, not another long straight hair.

    cd art/hair/new
    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- F3_bob.py F3 [study]

Character: straight, calm, short. Built with the approved builders (style A rules):
- fringe: 5 orderly locks per block (the feminine count), tips at the brows;
- back and sides: the long_back hanging locks, but cut at the jaw/neck and TUCKED UNDER at the hem
  (a bob curls in toward the neck; the long-hair arc swings back over the shoulders instead, which
  read as a duck tail from the side); the hair over the ears reaches the jaw, a little lower than
  the back (A-line);
- no long side locks: the bob itself frames the face.
Short locks need fewer segments (the long-hair 72 put it over Roblox's 20k triangles per part).
"""


def bob_lock(name, phi, tip_z, width, gap, tip_curl, tone, *, bulge=0.1, close=0.12, tuck=0.16, volume=0.12):
    head = [round_out(head_point(th, phi, gap + volume * math.sin(math.pi * min(th, 90) / 120)), gap)
            for th in (0.5, 22, 42, 62, 78, 90)]
    leave = head[-1]

    def arc(f):  # one soft convex arc that closes in toward the neck at the hem
        k = 1.0 + bulge * math.sin(math.pi * f) - close * f ** 2
        x = leave.x * k
        y = leave.y * k - math.copysign(tuck, leave.y) * f ** 2 if abs(leave.y) > 0.25 else leave.y * k
        return Vector((x, y, leave.z + (tip_z - leave.z) * f))

    pts = head + [arc(f) for f in (0.25, 0.5, 0.75)]
    end = arc(1.0)
    end.x += tip_curl
    pts.append(end)
    strand(name, col, MAT, pts, width, thick=0.02, fold=FOLD, swell=1.0, peak=0.05, taper_from=0.84,
           taper_pow=1.0, segs=36, root_round=0.012, tone=tone)


FRINGE_FEM_5 = [(2, 6, 86, 3), (7, 15, 87, 2), (12, 24, 88, 1), (17, 33, 90, 2), (22, 43, 93, 3)]
fringe(col, MAT, "Fringe", block=FRINGE_FEM_5)

# (phi, tip z, width, tone): the back hem sits at the nape; over the ears it reaches the jaw
BACK_BOB = [(112, 3.98, 0.34, 2), (124, 3.95, 0.36, 1), (136, 3.93, 0.36, 3), (148, 3.92, 0.36, 2),
            (160, 3.91, 0.36, 1)]
EARS_BOB = [(62, 3.88, 0.32, 2), (74, 3.88, 0.34, 3), (86, 3.9, 0.34, 1), (99, 3.94, 0.34, 2)]
bob_lock("Back_C", 180, 3.9, 0.36, GAP + 0.02, 0.0, 3)
for s in (-1, 1):
    side = "L" if s < 0 else "R"
    for k, (phi, tz, w, tone) in enumerate(BACK_BOB):
        bob_lock(f"Back_{side}{k}", s * phi, tz, w, GAP + 0.012 * ((k + 1) % 3), -s * (0.02 + 0.008 * k), tone)
    for k, (phi, tz, w, tone) in enumerate(EARS_BOB):
        bob_lock(f"Back_Ear{side}{k}", s * phi, tz, w, GAP + 0.012 * (k % 3), -s * 0.02, tone,
                 bulge=0.05, close=0.1, tuck=0.0)
root_cover(col, MAT, "Root")
