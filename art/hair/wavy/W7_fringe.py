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
    z = 5.27 - (py - PY0) * S
    rx, ry, rz = (HAIR_DOME_R.x + out, HAIR_DOME_R.y + out, HAIR_DOME_R.z + out)
    q = 1 - (x / rx) ** 2 - ((z - HAIR_DOME_C.z) / rz) ** 2
    y_dome = -ry * math.sqrt(max(q, 0.0))
    y_face = head_front_y(x, z) - out
    k = smooth((5.05 - z) / 0.25)
    return Vector((x, y_dome + (y_face - y_dome) * k, z))


def fringe_lock(name, pts_px, width_px, layer, tone, lift=0.12):
    """One lock from the part along the drawn path: it RISES off the head near the part (lift), then
    lies over the forehead/face; pointed at the part (they all come out of it), narrowing at the tip."""
    width = width_px * S
    gap = wing_gap(width, WAVY_FOLD) + 0.02 + layer
    n = len(pts_px)
    pts = []
    for i, (px, py) in enumerate(pts_px):
        s = i / (n - 1)
        up = lift * math.sin(math.pi * min(s / 0.45, 1.0)) * (1 - 0.6 * s)   # the natural lift
        pts.append(to_model(px, py, gap + up))
    # the root sits ON the back's front edge (on top of it), at the part
    r = Vector((pts[0].x, Y_FRONT - 0.01, 0.0))
    r.z = dome_z(r.x, r.y, gap + 0.02)
    pts[0] = r
    return strand(name, col, MAT, pts, width, thick=0.02, fold=WAVY_FOLD, swell=1.0, peak=0.05,
                  taper_from=0.5, taper_pow=1.0, segs=44, root_round=0.04, tone=tone)


P = PART
# MIDDLE fringe (blue): three different locks, left to right
fringe_lock("W7_M1", [P, (398, 140), (372, 200), (366, 258), (384, 302), (410, 322)], 44, 0.010, 1)
fringe_lock("W7_M2", [P, (421, 160), (420, 228), (432, 288), (455, 330)], 40, 0.016, 2)
fringe_lock("W7_M3", [P, (444, 150), (458, 218), (470, 278), (484, 318)], 28, 0.004, 3)

# SIDE fringe (green): two hatched ones UNDER, three normal ones over them
fringe_lock("W7_S2h", [P, (456, 128), (492, 182), (526, 242), (552, 296), (565, 316)], 46, 0.0, 1, lift=0.1)
fringe_lock("W7_S3h", [P, (520, 92), (575, 150), (620, 228), (662, 296), (680, 312)], 46, 0.004, 3, lift=0.14)
fringe_lock("W7_S4", [P, (480, 122), (540, 182), (570, 262), (560, 340), (530, 424)], 56, 0.02, 2, lift=0.12)
fringe_lock("W7_S5", [P, (492, 100), (580, 152), (630, 240), (640, 330), (630, 404)], 56, 0.026, 1, lift=0.14)
fringe_lock("W7_S1", [P, (442, 62), (500, 46), (560, 70), (610, 120), (640, 176), (655, 222), (646, 236)],
            50, 0.034, 3, lift=0.2)   # the top arc, over everything, hooked tip
