"""Wavy style, study W7: the fringe copied lock by lock from the user's drawing over the reference
(front view), on top of the finished back (W4).

What the drawing shows (and what W6 got wrong):
- The fringe comes out of ONE part on top of the head (slightly right of centre), ON TOP of the back,
  with a natural LIFT (the hair rises off the head before it falls), not tucked inside the back.
- MIDDLE fringe (blue): 3 locks falling from the part over the forehead toward the centre-left, to
  about the eyes; each different (the left one bows outward, the middle one runs down, the right
  one is short and narrow).
- SIDE fringe (green): 5 locks sweeping from the part to the right of the front view: the top one
  arcs up over the head and comes down by the temple with a hooked tip; two HATCHED ones lie
  underneath; two long ones come down past the cheek.
- Locks join side by side; they do not pile up.

Coordinates are taken from the drawing (pixels), mapped onto the front of the hair dome.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- W7_fringe.py W7 study
"""
from pathlib import Path

exec(Path(r"C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/W4_rebuild.py").read_text(encoding="utf-8"))

Y_FRONT = y - PAIRS[-1][2] / 2          # where the back ends (straight line across the head)

# drawing -> model: head centre at x 430 px, top of the head at y 55 px, 0.0029 units per pixel
PX0, PY0, S = 430.0, 55.0, 0.0035   # the head (without the hair volume) spans ~340 px
PART = (425, 110)                       # the part, where every fringe lock comes out


def head_front_y(x, z):
    """The real head surface's front (y) at (x, z): the R6 head, round in plan at each height."""
    c = max(-1.0, min(1.0, (z - HEAD_C) / HEAD_R))
    # |cos theta| ** (2 / P) = |c|  ->  sin theta
    ct = abs(c) ** (HEAD_P / 2)
    st = math.sqrt(max(1 - ct * ct, 0.0))
    rho = HEAD_R * st ** (2 / HEAD_P)
    return -math.sqrt(max(rho * rho - x * x, 0.0))


def to_model(px, py, out):
    """A drawing point to a point `out` above the hair surface: the round dome on top of the head,
    easing onto the real head surface over the forehead and face (the dome stands ~0.2 off the
    face; mapped on it the fringe floated in front of the face)."""
    x = (px - PX0) * S
    if abs(x) > 0.45:   # past the face edge: kept in front (the 1st back lock passes the side of
        x = math.copysign(0.45 + (abs(x) - 0.45) * 0.3, x)   # the head there; it was crossed)
    z = 5.27 - (py - PY0) * S
    # on the REAL head surface all the way (the round dome stands ~0.15 further forward at the
    # forehead: easing from dome to face made the fringe go forward from the part and then come
    # back, seen from the side)
    # drawn points ABOVE the head (the top arc rising over it) stay over the FRONT of the head,
    # lifted: their depth is taken at the top of the forehead (else they sank back into the back)
    # over the top of the head the lift goes UP (outward there), so the arc lies over the back's front
    # band instead of crossing it
    up = smooth((z - 4.98) / 0.2)
    return Vector((x, head_front_y(x, min(z, 5.08)) - out * (1 - 0.5 * up), z + 0.5 * out * up))


def fringe_lock(name, pts_px, width_px, layer, tone, lift=0.08, in_front=False, root_x=None,
                taper_from=0.55, root_round=0.04):
    """One lock from the part along the drawn path: a small natural lift near the part, then over the
    forehead/face on the head surface; it only moves forward from the part (never forward and back)."""
    width = width_px * S
    gap = wing_gap(width, WAVY_FOLD) + 0.02 + layer
    n = len(pts_px)
    pts = []
    for i, (px, py) in enumerate(pts_px):
        s = i / (n - 1)
        up = lift * math.sin(math.pi * min(s / 0.5, 1.0)) * (1 - 0.7 * s)
        pts.append(to_model(px, py, gap + up))
    # where it crosses the back's front band (it runs straight across the top on the front line),
    # it passes OVER it, never through
    for p in pts[1:]:
        if in_front:   # the top arc: rises and falls IN FRONT of the back's front band, never over it
            p.y = min(p.y, Y_FRONT - 0.12)
        elif p.y > Y_FRONT - 0.22 and p.z > 5.0:   # on top of the head only
            p.z = max(p.z, dome_z(p.x, p.y, 0.13 + layer))
    # the root on the back's front edge (on top of it), at the part
    r = Vector((pts[0].x if root_x is None else root_x, Y_FRONT - 0.01, 0.0))
    r.z = dome_z(r.x, r.y, gap + 0.02)
    pts[0] = r
    ob = strand(name, col, MAT, pts, width, thick=0.02, fold=WAVY_FOLD, swell=1.0, peak=0.05,
                taper_from=taper_from, taper_pow=1.0, segs=48, root_round=root_round, tone=tone)
    LOCKS[name] = ob
    return ob


LOCKS = {}
P = PART
# MIDDLE fringe (blue): three different locks, left to right
fringe_lock("W7_M1", [P, (398, 140), (372, 200), (366, 258), (384, 302), (410, 322)], 44, 0.010, 1)
fringe_lock("W7_M2", [P, (421, 160), (420, 228), (432, 288), (455, 330)], 40, 0.016, 2)
fringe_lock("W7_M3", [P, (444, 150), (458, 218), (470, 278), (484, 318)], 28, 0.004, 3)

# SIDE fringe (green): two hatched ones UNDER, three normal ones over them
# the side locks are done ONE BY ONE (the user's plan): BUILD_SIDE (set by the study script that runs
# this one) says which are built so far; by default all of them
SIDE_DONE = globals().get("BUILD_SIDE", ["W7_S2h", "W7_S3h", "W7_S4", "W7_S5", "W7_S1"])
if "W7_S2h" in SIDE_DONE:
    # the one next to the middle locks (hatched, under): from the part down to the cheek, the middle of
    # the drawn band between its two outlines
    # NO OVERLAP: its root sits BESIDE the middle locks' root on the line (edge to edge), not on the
    # part; the drawn band (hatching across it): about even width, narrowing only near the tip
    m3_right = (PART[0] - PX0) * S + 28 * S / 2                 # the right edge of the last middle lock
    fringe_lock("W7_S2h", [P, (470, 140), (500, 200), (527, 250), (548, 290), (562, 314)],
                40, 0.012, 1, lift=0.08, root_x=m3_right + 40 * S / 2, taper_from=0.72, root_round=0.0)
if "W7_S3h" in SIDE_DONE:
    fringe_lock("W7_S3h", [P, (520, 92), (575, 150), (620, 228), (662, 296), (680, 312)], 46, 0.004, 3, lift=0.14)
if "W7_S4" in SIDE_DONE:
    fringe_lock("W7_S4", [P, (480, 122), (540, 182), (570, 262), (560, 340), (530, 424)], 56, 0.02, 2, lift=0.12)
if "W7_S5" in SIDE_DONE:
    fringe_lock("W7_S5", [P, (492, 100), (580, 152), (630, 240), (640, 330), (630, 404)], 56, 0.026, 1, lift=0.14)
if "W7_S1" in SIDE_DONE:
  fringe_lock("W7_S1", [P, (446, 66), (505, 52), (565, 78), (612, 128), (640, 182), (652, 230)],
              50, 0.034, 3, lift=0.1, in_front=True)   # the top arc, over everything (clean arc: the hook distorted it)


# --- smooth lines first, then SEAM neighbours edge to edge down to where they shorten (they only come
# apart at the tips), across the fan from the middle to the top arc
def edge_toward(ob, other):
    """Ring edge index (0 or 2) of `ob` that lies closer to `other`."""
    vs = ob.data.vertices
    ov = [v.co for v in other.data.vertices]
    n = len(vs) // 6
    sample = list(range(0, n, max(1, n // 12)))
    def dist(j):
        return sum(min((vs[6 * i + j].co - q).length for q in ov[::6]) for i in sample)
    return 0 if dist(0) < dist(2) else 2


def seam_pair(prev, ob, hold=0.55, reach=0.3):
    j_prev, j_ob = edge_toward(prev, ob), edge_toward(ob, prev)
    vs = ob.data.vertices
    n = len(vs) // 6
    twin = {0: 5, 2: 3}
    pv = prev.data.vertices
    line = [pv[6 * i + j_prev].co.copy() for i in range(len(pv) // 6)]
    for i in range(n):
        t_ = i / (n - 1)
        s = 1.0 - smooth((t_ - hold) / 0.2)            # joined down to where it starts to shorten
        if s <= 0:
            continue
        e, e_in = vs[6 * i + j_ob], vs[6 * i + twin[j_ob]]
        q, d = nearest_on_polyline(e.co, line)
        s *= 1.0 - smooth((d - reach) / 0.1)
        if s <= 0:
            continue
        dlt = (q - e.co) * s
        e.co += dlt
        e_in.co += dlt
    ob.data.update()


for ob in LOCKS.values():
    smooth_tracks(ob, passes=10)
ORDER = [n for n in ["W7_M1", "W7_M2", "W7_M3", "W7_S2h", "W7_S4", "W7_S5", "W7_S3h", "W7_S1"] if n in LOCKS]
for a_, b_ in zip(ORDER, ORDER[1:]):
    seam_pair(LOCKS[a_], LOCKS[b_])


# --- nothing inside the head: any vertex inside the R6 head is pushed out (in plan) to its surface
# plus a small gap (wide side locks bending round the head cut through the face)
def push_out_of_head(ob, gap=0.025):
    moved = 0
    for v in ob.data.vertices:
        p = v.co
        dz = abs(p.z - HEAD_C) / HEAD_R
        if dz >= 1:
            continue
        rho = math.hypot(p.x, p.y)
        r_s = HEAD_R * max(1 - dz ** HEAD_P, 0.0) ** (1 / HEAD_P)   # head radius in plan at this height
        if rho < r_s + gap and rho > 1e-6:
            k = (r_s + gap) / rho
            v.co.x, v.co.y = p.x * k, p.y * k
            moved += 1
    ob.data.update()
    return moved


for ob in LOCKS.values():
    print("PUSH", ob.name, push_out_of_head(ob))


# --- the fringe lies OVER the back's locks it meets (the 1st back lock comes down the side of the
# head in front of the ear, right where the long side-fringe locks hang): any fringe vertex closer
# than 0.03 to a back lock, or behind it, goes to its outer side
from mathutils.bvhtree import BVHTree


def push_over(ob, backs, clear=0.03):
    moved = 0
    for b in backs:
        tree = BVHTree.FromObject(b, bpy.context.evaluated_depsgraph_get())
        for v in ob.data.vertices:
            loc, nrm, _i, d = tree.find_nearest(v.co)
            if loc is None or d > clear:
                continue
            out = Vector((loc.x, loc.y, 0.0))
            if nrm.dot(out) < 0:
                nrm = -nrm                                   # the back lock's outer side
            side = (v.co - loc).dot(nrm)
            v.co = loc + nrm * clear + (v.co - loc - nrm * side)
            moved += 1
    ob.data.update()
    return moved


bpy.context.view_layer.update()
BACKS = [bpy.data.objects[n] for n in ("W4_R4", "W4_R3", "W4_L4", "W4_L3")]
for ob in LOCKS.values():
    if ob.name != "W7_S1":   # the top arc is kept in front by construction (pushing crumpled it)
        print("OVER", ob.name, push_over(ob, BACKS))
