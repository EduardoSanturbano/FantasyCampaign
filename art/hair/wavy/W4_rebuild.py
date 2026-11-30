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


class Section:
    """The hanging hair as ONE continuous surface, height by height: a curve around the head down to
    the shoulder (so the side locks FALL down the sides of the head, gravity), turning softly into a
    U behind the back over the shoulder. Its middle follows the centre lock's ridge (the centre's
    depth S). Each lock takes the next SLOT along this curve, by arc length from the back centre:
    neighbours share their edge exactly, so no gap and no overlap, whatever the widths."""

    TURN = (4.5, 4.03)   # falls round the head down to here, then turns back over the shoulder

    def __init__(self, centre_ob):
        vs = [centre_ob.matrix_world @ v.co for v in centre_ob.data.vertices]
        rows, last = [], 99.0
        for i in range(len(vs) // 6):
            l, ridge, r = vs[6 * i], vs[6 * i + 1], vs[6 * i + 2]
            if ridge.z < 4.58 and ridge.z < last - 1e-4:
                half = (Vector((l.x - r.x, l.y - r.y))).length / 2
                rows.append((ridge.z, half, (l.y + r.y) / 2))   # through its EDGES, not its ridge
                last = ridge.z
        self.rows = rows
        self.cache = {}

    def centre(self, z):
        rows = self.rows
        if z >= rows[0][0]:
            return rows[0][1], rows[0][2]
        for a, b in zip(rows, rows[1:]):
            if b[0] <= z <= a[0]:
                t = (a[0] - z) / (a[0] - b[0])
                return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
        return 0.0, rows[-1][2]

    def curve(self, z):
        key = round(z, 3)
        if key in self.cache:
            return self.cache[key]
        hw, ry = self.centre(z)
        b = smooth((self.TURN[0] - z) / (self.TURN[0] - self.TURN[1]))
        pts, s = [], [0.0]
        for i in range(241):
            ph = math.pi * (1 - i / 240)                       # back centre -> front
            c = math.cos(ph)
            rnd = Vector((0.84 * math.sin(ph), -(ry if c < 0 else 0.84) * c))
            u_ = Vector((1.45 * math.sin(ph), max(-ry * c, 0.74)))
            p = rnd.lerp(u_, b)
            if pts:
                s.append(s[-1] + (p - pts[-1]).length)
            pts.append(p)
        self.cache[key] = (hw, pts, s)
        return hw, pts, s

    def at(self, z, s_mid, side):
        """Point and outward normal at arc length s_mid from the back centre, on one side."""
        hw, pts, s = self.curve(z)
        for i in range(1, len(s)):
            if s[i] >= s_mid:
                t = (s_mid - s[i - 1]) / max(s[i] - s[i - 1], 1e-9)
                p = pts[i - 1].lerp(pts[i], t)
                d = pts[i] - pts[i - 1]
                n = Vector((d.y, -d.x)).normalized()
                if n.dot(p) < 0:
                    n = -n
                return Vector((side * p.x, p.y)), Vector((side * n.x, n.y))
        p = pts[-1]
        return Vector((side * p.x, p.y)), Vector((side * p.x, p.y)).normalized()


def slot_lock(name, y_root, phi_dir, width, tip_z, tone, sec, slot_of, gap_extra=0.0, front=False,
              split_z=4.34):
    """Head part: the straight band from the centre line. Hanging part: its slot on the Section
    (`slot_of(z)` -> (inner, outer) arc lengths). The width may change along the way (it is what the
    slot gives). The 1st (front=True) stays in its slot down the side of the head and leaves the 2nd
    only at the shoulder, over the top of the shoulder to the front, narrowing to a point."""
    side = 1 if phi_dir < 180 else -1
    gap = wing_gap(width, WAVY_FOLD) + 0.02 + gap_extra
    head, leave = band_head(y_root, phi_dir, width, gap)
    fall, ms, outs = [], [], []
    for i in range(1, 61):
        f = i / 60
        z = leave.z + (tip_z - leave.z) * f
        a, b_ = slot_of(z)
        w = (b_ - a) * 1.03 / math.cos(B)                     # fills its slot (the wings slope back)
        c, n = sec.at(z, (a + b_) / 2, side)
        q = Vector((c.x, c.y, z)) + Vector((n.x, n.y, 0)) * (w / 2 * math.sin(B))
        q = Vector((leave.x, leave.y, z)).lerp(q, smooth(f / 0.15))
        q.z = z
        m = w / width
        if front:
            # leaves the 2nd at the side of the head, just above the shoulder, and goes OVER the top
            # of the shoulder to the front (lifted above it until it is in front of the chest)
            k = smooth((split_z - z) / 0.24)
            fr = Vector((side * 0.78, -0.8, z))
            q = q.lerp(fr, k)
            q.z = z + max(0.0, 4.06 - z) * (1 - smooth((k - 0.75) / 0.25))
            m = min(m, 1.1) * (1 - 0.55 * smooth((split_z - z) / 0.9))
        fall.append(q)
        ms.append(m)
        outs.append(Vector((n.x, n.y, 0)))
    # only the joint at the head is smoothed: the section is already smooth, and heavy
    # smoothing pulls each curved path toward its chord by a different amount (slits between locks)
    pts = relax_on_dome(head + fall, len(head) - 5, gap, passes=15)
    ms = [1.0] * len(head) + ms
    for _ in range(6):
        ms = ms[:len(head)] + [(ms[i - 1] + 2 * ms[i] + ms[i + 1]) / 4
                               for i in range(len(head), len(ms) - 1)] + ms[-1:]
    ts = [0.0]
    for p0, p1 in zip(pts, pts[1:]):
        ts.append(ts[-1] + (p1 - p0).length)
    ts = [v / ts[-1] for v in ts]
    nh = len(head)

    def profile(t):
        m = ms[-1]
        for i in range(1, len(ts)):
            if ts[i] >= t:
                u = (t - ts[i - 1]) / max(ts[i] - ts[i - 1], 1e-9)
                m = ms[i - 1] + (ms[i] - ms[i - 1]) * u
                break
        tip = 1.0 if t < 0.86 else math.cos(math.pi / 2 * (t - 0.86) / 0.14) ** 0.8
        return m * tip

    def facing(p, t):
        """Over the head: away from the head. Hanging: away from the section surface at this height
        (looked up by height), so the folded edges land ON the surface and meet the neighbours'."""
        rad = p - Vector((0, 0, 4.68))
        if t <= ts[nh - 1] or front and p.z < split_z:
            return rad
        a_, b2 = slot_of(p.z)
        _c, n = sec.at(p.z, (a_ + b2) / 2, side)
        return rad.normalized().lerp(Vector((n.x, n.y, 0)), smooth((leave.z - p.z) / 0.15)).normalized()

    ob = strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, width_profile=profile,
                segs=160, tone=tone, out_hint=facing)
    cut_at_line(ob, side)
    return ob


# 1. the back lock (approved), the widest
wavy_back_lock(col, MAT, "W4_C", 180, 0.62, 1.95, 30, wave=0.38, tone=2)
bpy.context.view_layer.update()
SEC = Section(bpy.data.objects["W4_C"])

# 2. outward, two at a time: each takes the next slot along the section.
# (root y on the line or None = next band, heading, width, tone); the 5th about half of the 1st
PAIRS = [(0.40, 142, 0.32, 3), (0.24, 116, 0.26, 1), (None, 116, 0.22, 2), (None, 116, 0.19, 3),
         (None, 116, 0.16, 1)]
TIPS_R = [2.15, 2.32, 2.47, 2.63, 3.05]
TIPS_L = [2.08, 2.26, 2.42, 2.57, 3.18]
WIDEN = 1.12   # each slot widens a little going down (widest before the tip)


def make_slot(k):
    def slot_of(z):
        hw, _ = SEC.centre(z)
        g = 1.0 + (WIDEN - 1.0) * smooth((4.4 - z) / 1.8)
        a = max(hw, 0.12) * 0.98                               # the centre lock's real edge
        for j in range(k):
            a += PAIRS[j][2] * math.cos(B) * g * 0.99
        return a, a + PAIRS[k][2] * math.cos(B) * g
    return slot_of


y = None
for k, (yr, heading, w, tone) in enumerate(PAIRS):
    if yr is None:
        yr = y - (PAIRS[k - 1][2] + w) / 2 * 0.88 / math.sin(math.radians(heading))
    y = yr
    g = 0.006 * (k % 2)
    front = k == len(PAIRS) - 1
    slot_lock(f"W4_R{k}", yr, heading, w, TIPS_R[k], tone, SEC, make_slot(k), gap_extra=g, front=front)
    slot_lock(f"W4_L{k}", yr, 360 - heading, w, TIPS_L[k], (tone + 1) % 4, SEC, make_slot(k),
              gap_extra=g + 0.003, front=front)
