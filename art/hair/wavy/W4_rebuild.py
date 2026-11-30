"""Wavy style, study W4: the whole long hair rebuilt from the back lock, by gluing on EXACT edges.

Same plan as W3 (centre lock first, then two at a time outward, each glued to the previous pair),
but each new lock is glued to its neighbour's real edge taken from the neighbour's own rings (the
lock is built ring by ring: left edge, ridge, right edge), not measured from the mesh by height
bins: the bins picked the wrong edge on narrow, turning locks and left gaps between locks.
The new lock's inner edge sits exactly on the neighbour's outer edge (same point), its wing
continuing the neighbour's surface, so they complete each other with no gap and no overlap.

The user's drawing over the reference: the side locks FALL down the side of the head and only curve
back around the shoulder (the 2nd one), while the 1st goes over the shoulder to the front.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- W4_rebuild.py W4 study
"""
import bpy
import bmesh

B = math.radians((180 - WAVY_FOLD) / 2)   # how much the folded wings slope back toward the head


def smooth(k):
    k = min(max(k, 0.0), 1.0)
    return k * k * (3 - 2 * k)


def dome_z(x, y, gap):
    rx, ry, rz = (HAIR_DOME_R.x + gap * 0.3, HAIR_DOME_R.y + gap * 0.3, HAIR_DOME_R.z + gap * 0.3)
    q = 1 - (x / rx) ** 2 - (y / ry) ** 2
    return HAIR_DOME_C.z + rz * math.sqrt(max(q, 0.0))


def ray_leave(y_root, phi_dir, gap):
    d = Vector((math.sin(math.radians(phi_dir)), -math.cos(math.radians(phi_dir))))
    s = 0.0
    while dome_z(d.x * s, y_root + d.y * s, gap) > HAIR_DOME_C.z + 1e-4:
        s += 0.002
    return Vector((d.x * s, y_root + d.y * s, HAIR_DOME_C.z))


def cut_at_line(ob, side):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5,
                           plane_co=(0, 0, 0), plane_no=(side, 0, 0), clear_inner=True)
    bm.to_mesh(ob.data)
    bm.free()


def relax(pts, keep_head, passes):
    pts = [p.copy() for p in pts]
    for _ in range(passes):
        pts = pts[:keep_head] + [(pts[i - 1] + pts[i] * 2 + pts[i + 1]) / 4
                                 for i in range(keep_head, len(pts) - 1)] + pts[-1:]
    return pts


def relax_on_dome(pts, keep_head, gap, passes=60):
    """Smooth, but never sink into the head (smoothing cuts the corner over the round head)."""
    def outside(p):
        if p.z < 3.9:
            return p
        r = Vector((HAIR_DOME_R.x + gap * 0.3, HAIR_DOME_R.y + gap * 0.3, HAIR_DOME_R.z + gap * 0.3))
        d = p - HAIR_DOME_C
        k = (d.x / r.x) ** 2 + (d.y / r.y) ** 2 + (d.z / r.z) ** 2
        return round_out(p, gap) if k < 1 else p
    for _ in range(passes // 5):
        pts = relax(pts, keep_head, passes=5)
        pts = [outside(p) for p in pts]
    return pts


class Edge:
    """A lock's OUTER edge, from its own rings (read before any cut): for each ring the edge point,
    the direction the surface continues outward (in the lock's own plane, not curling into it) and
    the outward normal. Only the hanging part (below the dome's equator), by height."""

    def __init__(self, ob, side):
        vs = [ob.matrix_world @ v.co for v in ob.data.vertices]
        rings = [(vs[6 * i], vs[6 * i + 1], vs[6 * i + 2]) for i in range(len(vs) // 6)]
        fall = [r for r in rings if r[1].z < 4.55]
        # the outer edge: the one further out on this side and further forward (its neighbour lies there)
        score = [sum(side * r[k].x - r[k].y for r in fall) for k in (0, 2)]
        k = 0 if score[0] > score[1] else 2
        self.rows = []
        last_z = 99.0
        for l, ridge, r in fall:
            e, other = (l, r) if k == 0 else (r, l)
            mid = (e + other) / 2
            n = (ridge - mid).normalized()                    # outward normal (the ridge sticks out)
            u = e - ridge
            u = (u - n * u.dot(n)).normalized()               # along its surface, outward
            if e.z < last_z - 1e-4:                           # by height, going down
                self.rows.append((e.z, e, u, n, (e - other).length))
                last_z = e.z
        run = 0.0                                             # its widest so far, going down
        self.rows = [(z, e, u, n, (run := max(run, w))) for (z, e, u, n, w) in self.rows]

    def at(self, z):
        rows = self.rows
        if z >= rows[0][0]:
            return rows[0][1:]
        for a, b in zip(rows, rows[1:]):
            if b[0] <= z <= a[0]:
                t = (a[0] - z) / (a[0] - b[0])
                return (a[1].lerp(b[1], t), a[2].lerp(b[2], t).normalized(),
                        a[3].lerp(b[3], t).normalized(), a[4] + (b[4] - a[4]) * t)
        return rows[-1][1:]


def ring_lock(name, pts, width, ms, tone, side, head_n):
    ts = [0.0]
    for a, b in zip(pts, pts[1:]):
        ts.append(ts[-1] + (b - a).length)
    ts = [v / ts[-1] for v in ts]

    def profile(t):
        m = ms[-1]
        for i in range(1, len(ts)):
            if ts[i] >= t:
                u = (t - ts[i - 1]) / max(ts[i] - ts[i - 1], 1e-9)
                m = ms[i - 1] + (ms[i] - ms[i - 1]) * u
                break
        tip = 1.0 if t < 0.86 else math.cos(math.pi / 2 * (t - 0.86) / 0.14) ** 0.8
        return m * tip

    ob = strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, width_profile=profile,
                segs=140, tone=tone)
    edge_info = Edge(ob, side)          # read the rings before the cut changes the mesh
    if side:
        cut_at_line(ob, side)
    return ob, edge_info


def band_head(y_root, phi_dir, width, gap):
    """Over the head: from past the centre line (cut later), a straight band in plan to where it
    leaves the dome; a small depression where it begins."""
    leave = ray_leave(y_root, phi_dir, gap)
    d = Vector((leave.x, leave.y - y_root)).normalized()
    start = Vector((0.0, y_root)) - d * (width * 0.9)
    head = []
    for i in range(9):
        u = math.sin(math.pi / 2 * i / 8)
        x, y = start.x + (leave.x - start.x) * u, start.y + (leave.y - start.y) * u
        g = gap - 0.03 * (1 - smooth(u / 0.25))
        head.append(Vector((x, y, dome_z(x, y, g) if i < 8 else leave.z)))
    return head, leave


SHOULDER_TURN = (4.28, 4.04)   # the side hair falls straight until here, then curves back over the
                               # shoulder (behind the body by the top of the torso)


def glued_lock(name, y_root, phi_dir, width, tip_z, tone, edge, widen=1.15, gap_extra=0.0, cap=0.8,
               front=False, split_z=4.36):
    side = 1 if phi_dir < 180 else -1
    gap = wing_gap(width, WAVY_FOLD) + 0.02 + gap_extra
    head, leave = band_head(y_root, phi_dir, width, gap)
    fall, ms = [], []
    for i in range(1, 49):
        f = i / 48
        z = leave.z + (tip_z - leave.z) * f
        w = width * (1.0 + (widen - 1.0) * smooth((f - 0.1) / 0.75))
        e, u, n, wn = edge.at(z)
        w = min(w, cap * wn)
        # inner edge EXACTLY on the neighbour's edge: ridge = edge + along the surface + up the wing
        flat = e + u * (w / 2 * math.cos(B)) + n * (w / 2 * math.sin(B))
        # down the head the sheet wraps around it (round, so the side locks hang at the sides of the
        # head); from the shoulder down it continues flat behind the back
        a_e, r_e = math.atan2(e.x, -e.y), math.hypot(e.x, e.y)
        a = a_e - side * (w / 2 * math.cos(B)) / max(r_e, 0.3)
        r = r_e + w / 2 * math.sin(B)
        round_ = Vector((r * math.sin(a), -r * math.cos(a), z))
        glued = flat.lerp(round_, smooth((z - SHOULDER_TURN[1]) / (SHOULDER_TURN[0] - SHOULDER_TURN[1])))
        q = Vector((leave.x, leave.y, z)).lerp(glued, smooth(f / 0.12))
        q.z = z
        if front:   # the 1st: leaves the 2nd only at the shoulder, over it to the front
            fr = Vector((side * (abs(leave.x) * 0.92 + 0.04 * math.sin(math.pi * f)), -0.8, z))
            q = q.lerp(fr, smooth((split_z - z) / 0.32))
            ms.append(w / width if z > split_z else (w / width) * (1 - 0.5 * smooth((split_z - z) / 0.8)))
        else:
            ms.append(w / width)
        # behind the body below the shoulder: falls first, curves back over the shoulder
        floor = (0.62 + w / 2 * abs(u.y) + 0.04) * smooth((SHOULDER_TURN[0] - z) / (SHOULDER_TURN[0] - SHOULDER_TURN[1]))
        if not front and q.y < floor:
            q.y = floor
        fall.append(q)
    pts = relax_on_dome(head + fall, len(head) - 5, gap)
    ms = [1.0] * len(head) + ms
    for _ in range(12):
        ms = ms[:len(head)] + [(ms[i - 1] + 2 * ms[i] + ms[i + 1]) / 4
                               for i in range(len(head), len(ms) - 1)] + ms[-1:]
    return ring_lock(name, pts, width, ms, tone, side, len(head))


# 1. the back lock (approved), the widest
wavy_back_lock(col, MAT, "W4_C", 180, 0.62, 1.95, 30, wave=0.38, tone=2)
bpy.context.view_layer.update()
C = bpy.data.objects["W4_C"]
edge_r, edge_l = Edge(C, 1), Edge(C, -1)

# 2. outward, two at a time, each glued to the previous pair's exact edge.
# (root y on the line or None = next band, heading, width, tone); the 5th about half of the 1st
PAIRS = [(0.40, 142, 0.32, 3), (0.24, 116, 0.26, 1), (None, 116, 0.22, 2), (None, 116, 0.19, 3),
         (None, 116, 0.16, 1)]
TIPS_R = [2.15, 2.32, 2.47, 2.63, 3.05]
TIPS_L = [2.08, 2.26, 2.42, 2.57, 3.18]

def falling_lock(name, y_root, phi_dir, width, tip_z, tone, gap_extra=0.0):
    """The 2nd lock with gravity (the user's blue line): the same band over the head, then it FALLS
    straight down the side of the head, lands on the top of the shoulder, slides back over it and
    hangs down behind, with a gentle S. Not glued to anything for now (gluing comes later)."""
    side = 1 if phi_dir < 180 else -1
    gap = wing_gap(width, WAVY_FOLD) + 0.02 + gap_extra
    head, leave = band_head(y_root, phi_dir, width, gap)
    x0 = abs(leave.x)
    key = [                                                   # (x, y, z) on the right side
        (x0 * 1.02, leave.y + 0.01, 4.45),                    # straight down the side of the head
        (x0 * 1.04, leave.y + 0.05, 4.28),
        (x0 * 1.05, leave.y + 0.16, 4.16),                    # lands on the shoulder...
        (x0 * 1.04, 0.36, 4.1),                               # ...slides back over it, softly
        (x0 * 1.01, 0.6, 4.02),
        (x0 * 0.98, 0.76, 3.84),                              # round the back edge of the shoulder
        (x0 * 0.95, 0.83, 3.5),                               # hangs behind, gentle S
        (x0 * 0.93, 0.9, 3.0),
        (x0 * 0.9, 0.86, (3.0 + tip_z) / 2),
        (x0 * 0.9, 0.92, tip_z),
    ]
    fall = [Vector((side * x, y, z)) for x, y, z in key]
    def clear_torso(p):   # rests ON the shoulder / behind the back, never inside the torso
        if abs(p.x) < 1.1 and p.y < 0.68 and p.z < 4.14:
            up, back = 4.14 - p.z, 0.68 - p.y
            if up < back:
                p.z = 4.14
            else:
                p.y = 0.68
        return p
    pts = head + fall
    for _ in range(8):
        pts = relax_on_dome(pts, len(head) - 3, gap, passes=5)
        pts = pts[:len(head)] + [clear_torso(p.copy()) for p in pts[len(head):]]
    ms = [1.0] * len(head) + [1.0 + 0.12 * smooth(i / len(fall)) for i in range(len(fall))]
    return ring_lock(name, pts, width, ms, tone, side, len(head))


y = None
for k, (yr, heading, w, tone) in enumerate(PAIRS):
    if yr is None:
        yr = y - (PAIRS[k - 1][2] + w) / 2 * 0.88 / math.sin(math.radians(heading))
    y = yr
    g = 0.006 * (k % 2)
    front = k == len(PAIRS) - 1
    _, edge_r = glued_lock(f"W4_R{k}", yr, heading, w, TIPS_R[k], tone, edge_r, gap_extra=g, front=front)
    _, edge_l = glued_lock(f"W4_L{k}", yr, 360 - heading, w, TIPS_L[k], (tone + 1) % 4, edge_l,
                           gap_extra=g + 0.003, front=front)
    if k == len(PAIRS) - 2:
        # the 2nd: the glued version is kept only to give the 1st its edge (the 1st stays exactly as
        # it was); the visible 2nd is rebuilt with gravity
        for nm in (f"W4_R{k}", f"W4_L{k}"):
            ob = bpy.data.objects[nm]
            bpy.data.objects.remove(ob, do_unlink=True)
        # it leaves the head at its SIDE (more sideways band), then falls straight down
        falling_lock(f"W4_R{k}", yr, 100, w, TIPS_R[k], tone, gap_extra=g)
        falling_lock(f"W4_L{k}", yr, 260, w, TIPS_L[k], (tone + 1) % 4, gap_extra=g + 0.003)
    bpy.context.view_layer.update()
