"""Wavy style, study W3: build the back by GLUING, one lock at a time.

New approach (the user's): the back lock first (the approved centre lock), then ONE lock on each
side glued to it along its whole fall; the next locks will be glued to these, and so on outward.
Each new lock's inner edge follows the real edge of the lock it is glued to (measured from its mesh
at every height), so the two complete each other wherever they hang.

Over the head the side locks are the W2 crown pair: a full-width root CUT on the centre line, a
straight band in plan, a small depression where it begins.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- W3_glued.py W3 study
"""
import bpy
import bmesh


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


def smooth_list(vals, i, k):
    """Mean of vals[i-k .. i+k] (clipped at the ends)."""
    lo, hi = max(0, i - k), min(len(vals), i + k + 1)
    s = vals[lo] * 0
    for v in vals[lo:hi]:
        s = s + v
    return s / (hi - lo)


def relax(pts, keep_head, passes=12):
    """Laplacian smoothing of a path, ends (and the head part) fixed: no trembling contour."""
    pts = [p.copy() for p in pts]
    for _ in range(passes):
        pts = pts[:keep_head] + [(pts[i - 1] + pts[i] * 2 + pts[i + 1]) / 4
                                 for i in range(keep_head, len(pts) - 1)] + pts[-1:]
    return pts


def relax_on_dome(pts, keep_head, gap, passes=60):
    """Smooth the path but never let it sink into the head: plain smoothing cuts the corner where a
    lock wraps over the round head, and that stretch ended up under the scalp (bare sides of the
    head). Alternate short smoothing with pushing points back out onto the hair dome."""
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
    """The outer edge of an existing lock on one side, height by height (measured from its mesh):
    the edge point and the direction its cross-section continues outward."""

    def __init__(self, ob, side):
        m = ob.matrix_world
        vs = [m @ v.co for v in ob.data.vertices]
        self.rows = []
        z = max(v.z for v in vs) - 0.02
        zmin = min(v.z for v in vs)
        while z > zmin:
            near = [v for v in vs if abs(v.z - z) < 0.025]
            if len(near) >= 3:
                e = max(near, key=lambda v: side * v.x)            # outermost point on this side
                mid = Vector((sum(v.x for v in near) / len(near), sum(v.y for v in near) / len(near)))
                d = Vector((e.x, e.y)) - mid                        # the cross-section continues
                wd = max((Vector((e.x - v.x, e.y - v.y)).length for v in near), default=0.0)
                if d.length > 1e-4:
                    self.rows.append((z, Vector((e.x, e.y)), d.normalized(), wd))
            z -= 0.02
        # the raw measure jumps from vertex to vertex (the mesh is faceted): smooth it along the
        # height, or every lock glued to it inherits a trembling outline
        for _ in range(3):
            self.rows = [(z, smooth_list([r[1] for r in self.rows], i, 5),
                          smooth_list([r[2] for r in self.rows], i, 5).normalized(),
                          smooth_list([r[3] for r in self.rows], i, 5))
                         for i, (z, _e, _d, _w) in enumerate(self.rows)]
        # the neighbour's width "so far" going down (its own tip shortening must not squeeze the
        # lock glued to it)
        run = 0.0
        self.rows = [(z, e, d, (run := max(run, w))) for (z, e, d, w) in self.rows]

    def at(self, z):
        rows = self.rows
        if z >= rows[0][0]:
            return rows[0][1], rows[0][2]
        for a, b in zip(rows, rows[1:]):
            if b[0] <= z <= a[0]:
                u = (a[0] - z) / (a[0] - b[0])
                return a[1].lerp(b[1], u), a[2].lerp(b[2], u).normalized()
        return rows[-1][1], rows[-1][2]

    def width(self, z):
        rows = self.rows
        for a, b in zip(rows, rows[1:]):
            if b[0] <= z <= a[0]:
                u = (a[0] - z) / (a[0] - b[0])
                return a[3] + (b[3] - a[3]) * u
        return rows[0][3] if z >= rows[0][0] else rows[-1][3]


def glued_lock(name, y_root, phi_dir, width, tip_z, tone, edge, widen=1.15, gap_extra=0.0, cap=0.8,
               drop_z=None):
    """Root cut on the line, straight band over the head, then glued to `edge` all the way down:
    its inner edge on the neighbour's edge, its body continuing the neighbour's cross-section."""
    side = 1 if phi_dir < 180 else -1
    gap = wing_gap(width, WAVY_FOLD) + 0.02 + gap_extra
    leave = ray_leave(y_root, phi_dir, gap)
    d = Vector((leave.x, leave.y - y_root)).normalized()
    start = Vector((0.0, y_root)) - d * (width * 0.9)
    head = []
    for i in range(9):
        u = math.sin(math.pi / 2 * i / 8)
        x, y = start.x + (leave.x - start.x) * u, start.y + (leave.y - start.y) * u
        g = gap - 0.03 * (1 - smooth(u / 0.25))
        head.append(Vector((x, y, dome_z(x, y, g) if i < 8 else leave.z)))

    fall, mult, outs = [], [], []
    for i in range(1, 49):
        f = i / 48
        z = leave.z + (tip_z - leave.z) * f
        w = width * (1.0 + (widen - 1.0) * smooth((f - 0.1) / 0.75))  # widest before the tip
        e, dr = edge.at(z)
        # never wider than the lock it is glued to (the back lock stays the widest): at most `cap`
        # of the neighbour's width at this height
        w = min(w, cap * edge.width(z))
        glued = e + dr * (w / 2 * 0.96)                     # inner edge on the neighbour's edge
        if drop_z is None:
            free = Vector((leave.x, leave.y))
            q = free.lerp(glued, smooth(f / 0.3))           # glues soon after leaving the head
            ramp = smooth((4.6 - z) / 0.6)
        else:
            # more physics: it FALLS straight down the side of the head (gravity), and only near the
            # shoulder curves back around it to join the others
            free = Vector((leave.x * (1.0 + 0.05 * smooth((leave.z - z) / 0.3)), leave.y))
            q = free.lerp(glued, smooth((drop_z - z) / (drop_z - 4.06)))
            ramp = smooth((drop_z - z) / (drop_z - 4.06))
        # behind the body: each lock continues its neighbour's fold, which slopes a little inward, and
        # that curl adds up pair after pair until the outer locks enter the torso and arms
        # (the lock's own edges reach in by half its width along the slant it hangs at)
        floor = (0.62 + w / 2 * abs(dr.y) + 0.04) * ramp   # gradual, by the shoulder
        if q.y < floor + 0.06:                               # soft floor (no kink)
            q.y = floor + 0.06 * math.exp((q.y - floor - 0.06) / 0.06) if q.y > floor - 1 else floor
        fall.append(Vector((q.x, q.y, z)))
        mult.append(w / width)
        # faces away from the sheet it is glued into (perpendicular to the neighbour's section), not
        # away from the head's centre: that mismatch twisted the outer locks edge-on
        sheet_out = Vector((-dr.y * side, dr.x * side, 0.0))
        radial = Vector((q.x, q.y, 0.0)).normalized()
        outs.append(radial.lerp(sheet_out, smooth(f / 0.3)).normalized())
    pts = relax_on_dome(head + fall, len(head) - 5, gap)   # the joint where it leaves the head too
    ms = [1.0] * len(head) + mult
    for _ in range(12):                                   # the width moves smoothly too
        ms = ms[:len(head)] + [(ms[i - 1] + 2 * ms[i] + ms[i + 1]) / 4
                               for i in range(len(head), len(ms) - 1)] + ms[-1:]
    ts = [0.0]
    for a, b in zip(pts, pts[1:]):
        ts.append(ts[-1] + (b - a).length)
    ts = [v / ts[-1] for v in ts]

    t_fall = ts[len(head) - 1]

    def facing(p, t):
        if t <= t_fall or p.z > 4.3:
            return p - Vector((0, 0, 4.3)) if p.z > 4.3 else Vector((p.x, p.y, 0))
        for i in range(len(head), len(ts)):
            if ts[i] >= t:
                return outs[min(i - len(head), len(outs) - 1)]
        return outs[-1]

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
    cut_at_line(ob, side)
    return ob


# 1. the back lock (approved)
wavy_back_lock(col, MAT, "W3_C", 180, 0.62, 1.95, 30, wave=0.38, tone=2)   # wider: the widest lock
C = bpy.data.objects["W3_C"]
bpy.context.view_layer.update()

def front_lock(name, y_root, phi_dir, width, tip_z, tone, edge, gap_extra=0.0, split_z=4.36):
    """The most forward of the five side locks joins the SIDE lock. It stays glued to the second one
    down the side of the head (they must not separate early), and only near the shoulder does it
    leave it: over the top of the shoulder to the front, then down in front of it, narrowing to a
    point. The second goes back around the shoulder; the gap between them is the shoulder's room."""
    side = 1 if phi_dir < 180 else -1
    gap = wing_gap(width, WAVY_FOLD) + 0.02 + gap_extra
    leave = ray_leave(y_root, phi_dir, gap)
    d = Vector((leave.x, leave.y - y_root)).normalized()
    start = Vector((0.0, y_root)) - d * (width * 0.9)
    head = []
    for i in range(9):
        u = math.sin(math.pi / 2 * i / 8)
        x, y = start.x + (leave.x - start.x) * u, start.y + (leave.y - start.y) * u
        g = gap - 0.03 * (1 - smooth(u / 0.25))
        head.append(Vector((x, y, dome_z(x, y, g) if i < 8 else leave.z)))
    fall = []
    for i in range(1, 49):
        f = i / 48
        z = leave.z + (tip_z - leave.z) * f
        e, dr = edge.at(z)
        glued = e + dr * (width / 2 * 0.96)                   # with the second, side by side
        glued = Vector((leave.x, leave.y)).lerp(glued, smooth(f / 0.3))
        front = Vector((side * (abs(leave.x) * 0.92 + 0.04 * math.sin(math.pi * f)), -0.8))
        q = glued.lerp(front, smooth((split_z - z) / 0.32))   # leaves it only at the shoulder
        fall.append(Vector((q.x, q.y, z)))
    pts = relax_on_dome(head + fall, len(head) - 5, gap)

    def profile(t):   # full width at the cut, then narrows gradually to a point (side-lock shape)
        return 1.0 if t < 0.4 else math.cos(math.pi / 2 * (t - 0.4) / 0.6) ** 0.9

    ob = strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, width_profile=profile,
                segs=140, tone=tone)
    cut_at_line(ob, side)
    return ob


# 2. then outward, two at a time (one each side), each glued to the previous pair.
# Over the head: the crown pair heads back from the crown; the bands go sideways and a little back
# from the centre line, parallel, side by side (W2 rules).
# (root y on the line, heading, width, tone); widths go down outward. The last (most forward) pair
# is NOT glued: it joins the side locks in front of the shoulders; the one before it goes back
# around the shoulders.
PAIRS = [(0.40, 142, 0.32, 3), (0.24, 116, 0.26, 1), (None, 116, 0.22, 2), (None, 116, 0.19, 3),
         (None, 116, 0.16, 1)]
TIPS_R = [2.15, 2.32, 2.47, 2.63, 3.05]   # outer pairs a little shorter, uneven, not mirrored
TIPS_L = [2.08, 2.26, 2.42, 2.57, 3.18]

prev_r, prev_l, y = C, C, None
for k, (yr, heading, w, tone) in enumerate(PAIRS):
    if yr is None:   # bands side by side on top: spacing from the two half-widths across the band
        yr = y - (PAIRS[k - 1][2] + w) / 2 * 0.88 / math.sin(math.radians(heading))
    y = yr
    g = 0.006 * (k % 2)
    if k == len(PAIRS) - 1:
        front_lock(f"W3_R{k}", yr, heading, w, TIPS_R[k], tone, Edge(prev_r, 1), gap_extra=g)
        front_lock(f"W3_L{k}", yr, 360 - heading, w, TIPS_L[k], (tone + 1) % 4, Edge(prev_l, -1),
                   gap_extra=g + 0.003)
        break
    er, el = Edge(prev_r, 1), Edge(prev_l, -1)
    drop = 4.42 if k == len(PAIRS) - 2 else None   # the second: falls first, turns back at the shoulder
    prev_r = glued_lock(f"W3_R{k}", yr, heading, w, TIPS_R[k], tone, er, gap_extra=g, drop_z=drop)
    prev_l = glued_lock(f"W3_L{k}", yr, 360 - heading, w, TIPS_L[k], (tone + 1) % 4, el,
                        gap_extra=g + 0.003, drop_z=drop)
    bpy.context.view_layer.update()
