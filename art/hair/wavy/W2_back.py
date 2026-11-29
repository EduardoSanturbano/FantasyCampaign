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


def straight_profile(t):
    """The other locks are NOT peanuts (repeated peanuts slide into each other): uniform width,
    the root opening quickly at the line, shortening only at the tip, where the locks separate."""
    root = 0.8 + 0.2 * smooth(t / 0.025)   # opens within ~0.08 of the line (t is over the whole lock)
    tip = 1.0 if t < 0.84 else math.cos(math.pi / 2 * (t - 0.84) / 0.16) ** 0.8
    return root * tip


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


def line_lock(name, row, y_root, phi_dir, width, tip_z, tone, wave=0.34):
    """Root on the centre line at y_root, then a STRAIGHT ray in plan (seen from above) to where it
    leaves the head; uniform width; no overlap with the neighbours. The root starts a little sunk
    (the small depression where each lock begins)."""
    side = 1 if phi_dir < 180 else -1
    gap = lock_gap(row, width) + (0.003 if side < 0 else 0.0)
    leave = ray_leave(y_root, phi_dir, gap)
    head = []
    for i in range(9):
        u = math.sin(math.pi / 2 * i / 8)              # denser where the dome turns down
        # starts a touch past the line, so the two locks of a pair close the notch where they meet
        x0 = -0.05 * (1 if leave.x > 0 else -1)
        x, y = x0 + (leave.x - x0) * u, y_root + (leave.y - y_root) * u
        g = gap - 0.03 * (1 - smooth(u / 0.25))        # the depression at the root
        head.append(Vector((x, y, dome_z(x, y, g) if i < 8 else leave.z)))
    y_end = max(leave.y, HANG_Y)
    # the space is gained outward AND back (behind the arm), so from above the lower part shows
    out_dir = Vector((leave.x * 0.55, max(leave.y, 0.0) + 0.35, 0)).normalized()

    def path(f):
        x = leave.x * (1.0 + 0.12 * math.sin(math.pi * f) - 0.15 * f)
        y = leave.y + (y_end - leave.y) * math.sin(math.pi / 2 * f)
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
    strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, width_profile=straight_profile,
           segs=120, tone=tone)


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

y, h, w, tone = CROWN
line_lock("W2_R0", 0, y, h, w, TIPS_R[0], tone)
line_lock("W2_L0", 0, y, 360 - h, w, TIPS_L[0], (tone + 1) % 4)
y = 0.22
s = math.sin(math.radians(HEADING))
for k, (w, tone) in enumerate(BANDS, start=1):
    if k > 1:
        y -= (BANDS[k - 2][0] + w) / 2 * 0.88 / s    # touching: the bands meet the head edge at a
                                                     # slant, so they need a little more cover there
    line_lock(f"W2_R{k}", k, y, HEADING, w, TIPS_R[k], tone)
    line_lock(f"W2_L{k}", k, y, 360 - HEADING, w, TIPS_L[k], (tone + 1) % 4)
