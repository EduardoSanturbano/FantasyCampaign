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


WIDEN = 1.75   # widest just before the shortening, relative to the width at the root


def straight_profile(t):
    """The other locks are NOT peanuts (repeated peanuts slide into each other). Full width from
    the root (the root is a CUT along the line, never a thin start), the same width over the head
    (the bands tile on top), then WIDENING as the lock falls, widest right before the shortening
    (the reference: narrow where it leaves, widest near the end), so the hanging locks stay glued;
    then the shortening at the tip, where they separate."""
    grow = 1.0 + (WIDEN - 1.0) * smooth((t - 0.2) / 0.62)
    tip = 1.0 if t < 0.84 else math.cos(math.pi / 2 * (t - 0.84) / 0.16) ** 0.8
    return grow * tip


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


def line_lock(name, row, y_root, phi_dir, width, tip_z, tone, hang_phi, wave=0.34):
    """Root on the centre line at y_root, then a STRAIGHT ray in plan (seen from above) to where it
    leaves the head; uniform width; no overlap with the neighbours. The root starts a little sunk
    (the small depression where each lock begins)."""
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
    # the space is gained mostly BACK, the same direction for every lock (a shared shift keeps the
    # sheet glued; radial pushes fanned the locks apart), with a little outward; behind the arm
    out_dir = Vector((leave.x * 0.25, 1.0, 0)).normalized()

    leave_phi = math.atan2(leave.x, -leave.y)

    def path(f):
        x = leave.x * (1.0 + 0.12 * math.sin(math.pi * f) - 0.15 * f)
        y = leave.y + (y_end - leave.y) * math.sin(math.pi / 2 * f)
        # glued: right after leaving the head each lock slides to its place in the hanging sheet,
        # edge to edge with its neighbours (the tops leave the head at uneven spacings)
        r = math.hypot(x, y)
        a = leave_phi + (math.radians(hang_phi) - leave_phi) * smooth(f / 0.3)
        x, y = r * math.sin(a), -r * math.cos(a)
        z = leave.z + (tip_z - leave.z) * f
        p = Vector((x, y, z))
        k = (S_TOP - z) / S_LEN                      # shared heights: every lock waves in step
        if k > 0:
            gain = 1.5 * smooth(k / 0.5)                                       # move out and KEEP it
            back = 0.5 * math.sin(math.pi * min(max((k - 0.45) / 0.55, 0.0), 1.0))  # the S swing
            flick = max(0.0, (f - 0.88) / 0.12) ** 2                           # own tip turns out
            p += out_dir * wave * (gain - back + 0.5 * flick)
        return p

    print("LOCK", name, "root y", round(y_root, 3), "leaves at phi",
          round(math.degrees(math.atan2(leave.x, -leave.y)), 1))
    pts = head + [path(i / 20) for i in range(1, 21)]
    ob = strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, width_profile=straight_profile,
                segs=120, tone=tone)
    cut_at_line(ob, side)


def place_roots(rows, y_first, overlap=0.95):
    """Walk forward along the centre line: the bands are near-parallel strips, so each root goes
    in front of the previous one by the two half-widths measured across the band (side by side,
    touching, not overlapping: the reference's straight green lines)."""
    ys = [y_first]
    for (p0, w0, _), (p1, w1, _) in zip(rows, rows[1:]):
        s = math.sin(math.radians((p0 + p1) / 2))
        ys.append(ys[-1] - (w0 + w1) / 2 * overlap / s)
    return ys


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

# where each lock hangs: edge to edge around the back, outward from the centre lock (~20% overlap: the folded wings leave slits)
R_HANG = 0.8
hang, edge = [], 180 - math.degrees(0.25 * 0.7 / R_HANG)
for w in [CROWN[2]] + [b[0] for b in BANDS]:
    c = edge - math.degrees(w / 2 * 0.78 / R_HANG)
    hang.append(c)
    edge = c - math.degrees(w / 2 * 0.78 / R_HANG)
print("HANG", [round(h, 1) for h in hang])

y, h, w, tone = CROWN
line_lock("W2_R0", 0, y, h, w, TIPS_R[0], tone, hang[0])
line_lock("W2_L0", 0, y, 360 - h, w, TIPS_L[0], (tone + 1) % 4, -hang[0])
y = 0.22
s = math.sin(math.radians(HEADING))
for k, (w, tone) in enumerate(BANDS, start=1):
    if k > 1:
        y -= (BANDS[k - 2][0] + w) / 2 * 0.88 / s    # touching: the bands meet the head edge at a
                                                     # slant, so they need a little more cover there
    line_lock(f"W2_R{k}", k, y, HEADING, w, TIPS_R[k], tone, hang[k])
    line_lock(f"W2_L{k}", k, y, 360 - HEADING, w, TIPS_L[k], (tone + 1) % 4, -hang[k])
