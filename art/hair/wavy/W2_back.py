"""Wavy style, study W2: the whole back.

Following the user's 4-view analysis (notes.md, style B) and the sketches:
- The CENTRE lock is completely different from the others: it is the approved W1 lock
  (kit wavy_back_lock: V root further back, full-length peanut, S in depth from the waist).
- The OTHER locks come out of a LINE: the CENTRE line of the head, running front to back down the
  middle (seen from above, like a part; the user drew it over our top view). Each lock starts at its
  own point on that line and goes sideways and down to its position. The roots are NESTED CHEVRONS
  (the user's sketch on the reference top view): the centre lock's V on top, then each pair forms a
  bigger V around the previous one, one layer below it and further forward; widths go down from the
  middle (size hierarchy).
- Only the CENTRE lock is a peanut. The others are STRAIGHT: uniform width (thick in the middle,
  thinner outward), shortening only at the tip. Repeated peanuts slide into each other.
- The whole hair is glued together and only separates where the tips shorten: the S sits at the
  same heights for every lock, so they wave in step.
- Each lock keeps the approved movement: waist at half, the S from the waist; the S GAINS space
  outward and back and keeps it (from above the lower part is visibly further out), tip flicks out.
- [Back] tips at different heights (irregular, not mirrored).
Pending: elbow contour, side locks, fringe.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- W2_back.py W2 study
"""



def smooth(k):
    k = min(max(k, 0.0), 1.0)
    return k * k * (3 - 2 * k)


S_TOP, S_LEN = 3.8, 1.75   # the S lives at the same HEIGHTS for every lock (about the centre lock's
                           # waist downward), so the whole hair moves together, glued
PHI_OUT = 88               # the sheet's outer edge (each side), degrees from the front


def shared_s(z):
    """The shared S (out and keep it, swing, settle) at height z: 0 above S_TOP."""
    k = (S_TOP - z) / S_LEN
    if k <= 0:
        return 0.0
    return 1.5 * smooth(k / 0.5) - 0.5 * math.sin(math.pi * min(max((k - 0.45) / 0.55, 0.0), 1.0))


def dome_z(x, y, gap):
    """Height of the round hair dome over the plan point (x, y): keeps a plan path straight."""
    rx, ry, rz = (HAIR_DOME_R.x + gap * 0.3, HAIR_DOME_R.y + gap * 0.3, HAIR_DOME_R.z + gap * 0.3)
    q = 1 - (x / rx) ** 2 - (y / ry) ** 2
    return HAIR_DOME_C.z + rz * math.sqrt(max(q, 0.0))


def leave_of(phi, gap):
    return round_out(head_point(90, phi, gap + 0.1 * math.sin(math.pi * 90 / 120)), gap)


def lock_gap(row, width):
    return wing_gap(width, WAVY_FOLD) + 0.02 + 0.006 * (row % 2)


def ray_leave(y_root, phi_dir, gap):
    """Where a straight plan ray from (0, y_root), heading at phi_dir, leaves the top of the dome."""
    d = Vector((math.sin(math.radians(phi_dir)), -math.cos(math.radians(phi_dir))))
    s = 0.0
    while dome_z(d.x * s, y_root + d.y * s, gap) > HAIR_DOME_C.z + 1e-4:
        s += 0.002
    return Vector((d.x * s, y_root + d.y * s, HAIR_DOME_C.z))


def cut_at_line(ob, side):
    """Make the lock past the line, then cut it along the line (the plane x = 0): the root is the
    cut, and the two locks of a pair fit edge to edge there (the user's 'corte' / 'encaixe')."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5,
                           plane_co=(0, 0, 0), plane_no=(side, 0, 0), clear_inner=True)
    bm.to_mesh(ob.data)
    bm.free()


class Sheet:
    """The hanging hair as ONE sheet: at each height a curve around the back, its middle on the
    centre lock's ridge (so it follows the centre's depth S), pushed behind the body below the head.
    The centre lock keeps its own real width (measured from its mesh); the rest of the curve, out to
    PHI_OUT, is split among the other locks in proportion to their widths: each lock gets exactly
    its slot, so neighbours complete each other (no gap, no lock inside another)."""

    def __init__(self, centre_ob, base_widths):
        m = centre_ob.matrix_world
        vs = [m @ v.co for v in centre_ob.data.vertices]
        self.bins = []
        last_y = 0.8
        for i in range(60):
            z = 4.6 - 0.05 * i
            near = [v for v in vs if abs(v.z - z) < 0.03]
            hw = max((abs(v.x) for v in near), default=0.0)
            ridge = [v.y for v in near if abs(v.x) < 0.06]
            last_y = max(ridge) if ridge else last_y
            self.bins.append((z, hw, last_y))
        tot = sum(base_widths)
        self.frac, acc = [], 0.0
        for w in base_widths:
            self.frac.append((acc / tot, (acc + w) / tot))
            acc += w

    def centre(self, z):
        i = min(max((4.6 - z) / 0.05, 0.0), len(self.bins) - 1.001)
        j = int(i)
        a, b, u = self.bins[j], self.bins[j + 1], i - j
        return a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u

    def curve(self, z):
        hw, ry = self.centre(z)
        rx = 0.8 + 0.1 * smooth((4.4 - z) / 0.8) + 0.06 * shared_s(z)
        floor = 0.62 * smooth((4.3 - z) / 0.5)          # behind the body below the head
        pts, s, prev = [], [0.0], None
        for i in range(181):
            ph = math.radians(180 - i * (180 - 40) / 180)
            p = Vector((rx * math.sin(ph), max(-ry * math.cos(ph), floor)))
            if prev is not None:
                s.append(s[-1] + (p - prev).length)
            pts.append((p, ph))
            prev = p
        return hw, pts, s

    def slot(self, z, k):
        """Middle point (x, y), outward normal and width of lock k's slot at height z (right side)."""
        hw, pts, s = self.curve(z)
        s_out = next(sv for (p, ph), sv in zip(pts, s) if math.degrees(ph) <= PHI_OUT)
        inner = hw * 0.97
        a = inner + (s_out - inner) * self.frac[k][0]
        b = inner + (s_out - inner) * self.frac[k][1]
        mid = (a + b) / 2
        for i in range(1, len(s)):
            if s[i] >= mid:
                u = (mid - s[i - 1]) / max(s[i] - s[i - 1], 1e-9)
                p, ph = pts[i - 1][0].lerp(pts[i][0], u), pts[i][1]
                break
        else:
            p, ph = pts[-1]
        return p, Vector((math.sin(ph), -math.cos(ph))), (b - a) * 1.04


def line_lock(name, row, y_root, phi_dir, width, tip_z, tone, sheet):
    """Root: a full-width CUT on the centre line; a STRAIGHT band in plan over the head; then it
    joins the hanging sheet filling exactly its slot (narrow where it leaves the head, widest near
    the end), and shortens at the tip, where it separates."""
    side = 1 if phi_dir < 180 else -1
    gap = lock_gap(row, width) + (0.003 if side < 0 else 0.0)
    leave = ray_leave(y_root, phi_dir, gap)
    head = []
    d = (Vector((leave.x, leave.y - y_root))).normalized()
    start = Vector((0.0, y_root)) - d * (width * 0.9)   # begins past the line; cut there later
    for i in range(9):
        u = math.sin(math.pi / 2 * i / 8)              # denser where the dome turns down
        x, y = start.x + (leave.x - start.x) * u, start.y + (leave.y - start.y) * u
        g = gap - 0.03 * (1 - smooth(u / 0.25))        # the depression at the root
        head.append(Vector((x, y, dome_z(x, y, g) if i < 8 else leave.z)))
    y_end = max(leave.y, HANG_Y)

    fall, mult = [], []
    for i in range(1, 25):
        f = i / 24
        z = leave.z + (tip_z - leave.z) * f
        free = Vector((leave.x * (1.0 + 0.12 * math.sin(math.pi * f)),
                       leave.y + (y_end - leave.y) * math.sin(math.pi / 2 * f)))
        c, n, w = sheet.slot(z, row)
        n = Vector((side * n.x, n.y))
        c = Vector((side * c.x, c.y)) + n * (0.006 * (row % 2))
        bl = smooth(f / 0.3)                               # joins the sheet right after leaving
        q = free.lerp(c, bl)
        flick = max(0.0, (f - 0.88) / 0.12) ** 2           # own tip turns out at the end
        q += n * 0.12 * flick
        fall.append(Vector((q.x, q.y, z)))
        mult.append(1.0 + (w / width - 1.0) * bl)
    pts = head + fall
    ms = [1.0] * len(head) + mult
    ts = [0.0]
    for a_, b_ in zip(pts, pts[1:]):
        ts.append(ts[-1] + (b_ - a_).length)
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
    cut_at_line(ob, side)


# the centre: the approved lock (same shape), a bigger depth S so the space gained shows from above
wavy_back_lock(col, MAT, "W2_C", 180, 0.5, 1.95, 30, wave=0.38, tone=2)

# the CROWN pair (the bigger V around the centre lock's small one): straight locks from the crown,
# beside the centre lock, heading back
CROWN = (0.4, 142, 0.42, 3)  # root y, heading, width, tone
# the BANDS: from the line sideways and a little back, all PARALLEL (uniform-width strips only tile
# side by side when parallel; fanning them opened gaps), thickest near the crown.
HEADING = 116
BANDS = [(0.28, 1), (0.25, 2), (0.23, 3), (0.21, 1)]
TIPS_R = [2.18, 2.02, 2.36, 2.2, 2.55]   # different heights, and different on each side
TIPS_L = [2.08, 2.3, 2.12, 2.45, 2.38]

import bpy
SHEET = Sheet(bpy.data.objects["W2_C"], [CROWN[2]] + [b[0] for b in BANDS])

y, h, w, tone = CROWN
line_lock("W2_R0", 0, y, h, w, TIPS_R[0], tone, SHEET)
line_lock("W2_L0", 0, y, 360 - h, w, TIPS_L[0], (tone + 1) % 4, SHEET)
y = 0.22
s = math.sin(math.radians(HEADING))
for k, (w, tone) in enumerate(BANDS, start=1):
    if k > 1:
        y -= (BANDS[k - 2][0] + w) / 2 * 0.88 / s    # touching: the bands meet the head edge at a
                                                     # slant, so they need a little more cover there
    line_lock(f"W2_R{k}", k, y, HEADING, w, TIPS_R[k], tone, SHEET)
    line_lock(f"W2_L{k}", k, y, 360 - HEADING, w, TIPS_L[k], (tone + 1) % 4, SHEET)
