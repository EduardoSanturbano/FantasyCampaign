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
        self.rows, self.inner = [], []
        last_z = 99.0
        for l, ridge, r in fall:
            e, other = (l, r) if k == 0 else (r, l)
            mid = (e + other) / 2
            n = (ridge - mid).normalized()                    # outward normal (the ridge sticks out)
            u = e - ridge
            u = (u - n * u.dot(n)).normalized()               # along its surface, outward
            if e.z < last_z - 1e-4:                           # by height, going down
                self.rows.append((e.z, e, u, n, (e - other).length))
                self.inner.append((e.z, other))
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

    def inner_at(self, z):
        rows = self.inner
        if z >= rows[0][0]:
            return rows[0][1]
        for a, b in zip(rows, rows[1:]):
            if b[0] <= z <= a[0]:
                return a[1].lerp(b[1], (a[0] - z) / (a[0] - b[0]))
        return rows[-1][1]

    def bottom(self):
        return self.rows[-1][0]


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
    edge_info = Edge(ob, side)          # read the rings (the cut comes at the very end, after snapping)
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
               front=False, split_z=4.36, straight=0.0):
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
        # `straight`: how far (in f) it keeps falling straight down before joining the others
        q = Vector((leave.x, leave.y, z)).lerp(glued, smooth((f - straight) / 0.12))
        q.z = z
        if front:   # the 1st: leaves the 2nd only at the shoulder, over it to the front
            fr = Vector((side * (abs(leave.x) * 0.92 + 0.04 * math.sin(math.pi * f)), -0.8, z))
            q = q.lerp(fr, smooth((split_z - z) / 0.32))
            ms.append(w / width if z > split_z else (w / width) * (1 - 0.5 * smooth((split_z - z) / 0.8)))
        else:
            ms.append(w / width)
        # behind the body below the shoulder: falls first, curves back over the shoulder
        floor = (0.66 + w / 2 * abs(u.y) + 0.04) * smooth((SHOULDER_TURN[0] - z) / (SHOULDER_TURN[0] - SHOULDER_TURN[1]))
        if not front:   # SOFT floor (a smooth maximum): a hard clamp left a sharp bend at the shoulder
            q.y = (q.y + floor + math.sqrt((q.y - floor) ** 2 + 0.08 ** 2)) / 2
        fall.append(q)
    REC[name] = dict(head=head, leave=leave, width=width, tip_z=tip_z, tone=tone, side=side, gap=gap,
                     straight=straight)
    pts = relax_on_dome(head + fall, len(head) - 5, gap)
    ms = [1.0] * len(head) + ms
    for _ in range(12):
        ms = ms[:len(head)] + [(ms[i - 1] + 2 * ms[i] + ms[i + 1]) / 4
                               for i in range(len(head), len(ms) - 1)] + ms[-1:]
    return ring_lock(name, pts, width, ms, tone, side, len(head))


REC = {}

# 1. the back lock (approved), the widest
wavy_back_lock(col, MAT, "W4_C", 180, 0.62, 1.95, 30, wave=0.38, tone=2)
bpy.context.view_layer.update()
C = bpy.data.objects["W4_C"]
edge_r, edge_l = Edge(C, 1), Edge(C, -1)

# 2. outward, two at a time, each glued to the previous pair's exact edge.
# (root y on the line or None = next band, heading, width, tone); the 5th about half of the 1st
# The FRONT edge of the back must be a STRAIGHT line across the head (the fringe connects to it):
# the most forward band goes straight sideways (heading 90, so its front edge is a straight line);
# the ones behind it turn toward that gradually (less and less), and the seam closes the wedges.
PAIRS = [(0.40, 142, 0.32, 3), (0.24, 116, 0.26, 1), (None, 110, 0.22, 2), (None, 100, 0.19, 3),
         (None, 90, 0.16, 1)]
TIPS_R = [2.15, 2.32, 2.47, 2.63, 3.05]
TIPS_L = [2.08, 2.26, 2.42, 2.57, 3.18]

EDGES = {}
centre_edges = {1: edge_r, -1: edge_l}
y = None
for k, (yr, heading, w, tone) in enumerate(PAIRS):
    if yr is None:
        yr = y - (PAIRS[k - 1][2] + w) / 2 * 0.88 / math.sin(math.radians(heading))
    y = yr
    g = 0.006 * (k % 2)
    front = k == len(PAIRS) - 1
    prev_edge_r, prev_edge_l = edge_r, edge_l
    EDGES[(k, 1)], EDGES[(k, -1)] = None, None
    _, edge_r = glued_lock(f"W4_R{k}", yr, heading, w, TIPS_R[k], tone, edge_r, gap_extra=g, front=front)
    _, edge_l = glued_lock(f"W4_L{k}", yr, 360 - heading, w, TIPS_L[k], (tone + 1) % 4, edge_l,
                           gap_extra=g + 0.003, front=front)
    if k == len(PAIRS) - 2:
        # the 2nd: it already starts straight; keep it straight a little longer before it goes over
        # the shoulder. (The 1st keeps the edge of the original 2nd, so it does not change.)
        for nm in (f"W4_R{k}", f"W4_L{k}"):
            bpy.data.objects.remove(bpy.data.objects[nm], do_unlink=True)
        _, EDGES[(k, 1)] = glued_lock(f"W4_R{k}", yr, heading, w, TIPS_R[k], tone, prev_edge_r,
                                      gap_extra=g, straight=0.15)
        _, EDGES[(k, -1)] = glued_lock(f"W4_L{k}", yr, 360 - heading, w, TIPS_L[k], (tone + 1) % 4,
                                       prev_edge_l, gap_extra=g + 0.003, straight=0.15)
    if EDGES[(k, 1)] is None:
        EDGES[(k, 1)], EDGES[(k, -1)] = edge_r, edge_l
    bpy.context.view_layer.update()


# 3. SNAP the edges (the seam), like an artist pulling vertices: each of the four locks after the
# back one (not the 1st) gets its INNER edge moved onto the previous lock's OUTER edge (the first one
# onto the back lock's edge). The seam is STRONG AT THE ROOTS, where it must hide the scalp, and
# fades out by the middle of the lock (below, the locks fall freely; seaming down there distorted the
# 2nd lock's end). Edges are matched by NEAREST POINT (over the head the bands run sideways, so
# height does not say which points face each other).
def edge_verts(ob, j):
    vs = ob.data.vertices
    return [vs[6 * i + j].co.copy() for i in range(len(vs) // 6)]


def nearest_on_polyline(p, line):
    best, bd = None, 1e9
    for a, b in zip(line, line[1:]):
        ab = b - a
        t_ = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-12)))
        q = a + ab * t_
        d = (p - q).length
        if d < bd:
            best, bd = q, d
    return best, bd


def edge_index_toward(ob, side, outward):
    """Ring index (0 = left, 2 = right) of the edge further out (outward=True) or further in."""
    vs = ob.data.vertices
    n = len(vs) // 6
    fall = [i for i in range(n) if vs[6 * i + 1].co.z < 4.55] or list(range(n))
    score = [sum(side * vs[6 * i + j].co.x - vs[6 * i + j].co.y for i in fall) for j in (0, 2)]
    out_j = 0 if score[0] > score[1] else 2
    return out_j if outward else 2 - out_j


def seam(ob, side, prev_ob, prev_is_centre, front=False, reach=0.15, hold=0.3):
    vs = ob.data.vertices
    n = len(vs) // 6
    j_in = edge_index_toward(ob, side, False)
    pairs = {0: 5, 2: 3}                                  # outer-face edge vertex -> thickness twin
    if prev_is_centre:
        js = (0, 2)
        j_prev = max(js, key=lambda j: sum(side * v.x for v in edge_verts(prev_ob, j)))
    else:
        j_prev = edge_index_toward(prev_ob, side, True)
    line = edge_verts(prev_ob, j_prev)
    moved = 0
    for i in range(n):
        t_ = i / (n - 1)
        if front:   # the front band: only over the head (its fall is right as it is)
            s = 1.0 - smooth((t_ - 0.2) / 0.12)
        else:
            s = 1.0 - smooth((t_ - hold) / 0.3)          # full at the roots, then fades out
        if s <= 0:
            continue
        e, e_in = vs[6 * i + j_in], vs[6 * i + pairs[j_in]]
        q, d = nearest_on_polyline(e.co, line)
        r_ = 0.45 if front else reach                     # the front band fills a wedge
        s *= 1.0 - smooth((d - r_) / 0.1)                 # never drag from far away
        if s <= 0:
            continue
        dlt = (q - e.co) * s
        e.co += dlt
        e_in.co += dlt
        moved += 1
    ob.data.update()
    return moved


for side in (1, -1):
    s_ = "R" if side > 0 else "L"
    for k in range(len(PAIRS)):
        ob = bpy.data.objects[f"W4_{s_}{k}"]
        prev_ob = C if k == 0 else bpy.data.objects[f"W4_{s_}{k - 1}"]
        # the 2nd falls straight for a while (further from the 3rd): the seam has to reach it there,
        # or it lets go of the 3rd too early
        second = k == len(PAIRS) - 2
        print("SEAM", ob.name, seam(ob, side, prev_ob, k == 0, front=k == len(PAIRS) - 1,
                                    reach=0.45 if second else 0.15, hold=0.5 if second else 0.3))

# 3b. smooth LINES: every lock's six vertex tracks (both edges, the ridge, their thickness twins) are
# relaxed along the length, so no edge waves or bends sharply (the seam pulls edge vertices and the
# floor pushes the path; both left small sharp ripples). The roots (over the head) are left as they
# are, and the tip keeps its point.
def smooth_tracks(ob, passes=12):
    vs = ob.data.vertices
    n = len(vs) // 6
    for _ in range(passes):
        for j in range(6):
            co = [vs[6 * i + j].co.copy() for i in range(n)]
            for i in range(1, n - 1):
                w = smooth((i / (n - 1) - 0.1) / 0.1) * (1 - smooth((i / (n - 1) - 0.9) / 0.08))
                if w > 0:
                    vs[6 * i + j].co = co[i].lerp((co[i - 1] + co[i] * 2 + co[i + 1]) / 4, w)
    ob.data.update()


for ob in list(col.objects):
    if ob.name != "W4_C":
        smooth_tracks(ob)

# 4. the root cut on the centre line, last
for ob in list(col.objects):
    if ob.name != "W4_C":
        cut_at_line(ob, 1 if ob.name.startswith("W4_R") else -1)
