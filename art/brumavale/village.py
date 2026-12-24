"""Brumavale, the ghost village of Chapter 1 (server/Brumavale places the pieces).

    blender -b --python village.py

Blocky and faceted like the rest of the game (art/camp/camp.py is the model for this script).
Each piece is modelled at its own origin (its foot, its front toward -Y); the game places them.
1 unit = 1 stud. Meshes are named "<Prop>__<Mat>"; exported with ANCHOR_O/X/Y. The import
(import_village.luau) gives each Mat its Roblox material and colour.

  Buildings  CasaA (two floors: stone below, plaster and timber above), CasaB (a stone cottage
             with a thatch roof), CasaC (a narrow tall house, its gable to the street), Ferraria
             (an open forge shed), Celeiro (a plank barn), Igreja (the church: nave, front tower,
             open belfry, spire; the bell is a scene prop, art/scenes/sacro.py)
  Square     Poco (the well), Banquete (the feast left mid-meal: clue "mesa"), Barraca (a market
             stall), Poste (a lamp post)
  Clues      Diario (a porch bench with the open diary), Alcapao (Lia's cellar hatch)
  Cemetery   Lapide1..3 (tombstones), Cova (an open grave and its dirt), Tumulo (a closed one),
             Trapdoor (the iron trapdoor, its lid open), MuroPedra (a low stone wall, 4 long)
  Props      Cerca (a fence, 4 long), Carroca (a cart), Barril, Caixote, Feno (hay), Lenha
             (woodpile), Varal (laundry line), ArvoreSeca (a dead tree), PortaIgreja (one leaf of the church
             door, origin at the hinge), Placa (the sign at the
             road in)
"""

import math
import random
from pathlib import Path

import bmesh
import bpy
import mathutils
from mathutils import Matrix

HERE = Path(__file__).resolve().parent
(HERE / "export").mkdir(exist_ok=True)
(HERE / "out").mkdir(exist_ok=True)

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)

PREVIEW = {
    "Plaster": (0.62, 0.58, 0.5), "Timber": (0.12, 0.08, 0.05), "Wood": (0.3, 0.2, 0.11),
    "Plank": (0.36, 0.24, 0.13), "Stone": (0.4, 0.39, 0.36), "Roof": (0.2, 0.12, 0.09),
    "Thatch": (0.45, 0.38, 0.25), "Iron": (0.06, 0.06, 0.07), "Bronze": (0.45, 0.32, 0.12),
    "Cloth": (0.7, 0.66, 0.55), "Banner": (0.35, 0.08, 0.06), "Glass": (0.03, 0.035, 0.045),
    "Bread": (0.55, 0.32, 0.12), "Plate": (0.78, 0.76, 0.7), "Dirt": (0.12, 0.09, 0.06),
    "Hole": (0.01, 0.01, 0.01), "Hay": (0.6, 0.5, 0.22), "Paper": (0.85, 0.8, 0.66),
    "Leather": (0.3, 0.06, 0.04), "Ember": (1.0, 0.35, 0.05),
}
MATS = {}
for name, rgb in PREVIEW.items():
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*rgb, 1)
    MATS[name] = m

meshes = {}
rng = random.Random(11)


def bm_for(key):
    if key not in meshes:
        meshes[key] = bmesh.new()
    return meshes[key]


def box(key, center, size, rot=(0.0, 0.0, 0.0)):
    b = bm_for(key)
    r = bmesh.ops.create_cube(b, size=1.0)
    m = (Matrix.Translation(center) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y")
         @ Matrix.Rotation(rot[0], 4, "X") @ Matrix.Diagonal((*size, 1)))
    bmesh.ops.transform(b, matrix=m, verts=r["verts"])


def log(key, a, b, radius, sides=6, radius2=None):
    """a faceted log (or tapered post) from point a to point b"""
    a, b = mathutils.Vector(a), mathutils.Vector(b)
    axis = b - a
    bm = bm_for(key)
    r = bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=radius,
                              radius2=radius if radius2 is None else radius2, depth=axis.length)
    rot = axis.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ rot @ Matrix.Rotation(rng.uniform(0, 1), 4, "Z"),
                        verts=r["verts"])


def spire(key, center, base, height, sides=4, turn=math.pi / 4):
    bm = bm_for(key)
    r = bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=base, radius2=0.0, depth=height)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((center[0], center[1], center[2] + height / 2))
                        @ Matrix.Rotation(turn, 4, "Z"), verts=r["verts"])


def roof_x(key, cx, cy, z0, w, d, pitch_deg, over=0.7, thick=0.35):
    """a gable roof, ridge along X, eaves at z0; returns the rise"""
    pitch = math.radians(pitch_deg)
    half = d / 2 + over
    slope = half / math.cos(pitch)
    rise = half * math.tan(pitch)
    for s in (-1, 1):
        box(key, (cx, cy + s * half / 2, z0 + rise / 2 + thick / 2), (w + 2 * over, slope + 0.2, thick), rot=(-s * pitch, 0, 0))
    return (d / 2) * math.tan(pitch)


def roof_y(key, cx, cy, z0, w, d, pitch_deg, over=0.7, thick=0.35):
    """a gable roof, ridge along Y (the gable faces front/back); returns the rise"""
    pitch = math.radians(pitch_deg)
    half = w / 2 + over
    slope = half / math.cos(pitch)
    rise = half * math.tan(pitch)
    for s in (-1, 1):
        box(key, (cx + s * half / 2, cy, z0 + rise / 2 + thick / 2), (slope + 0.2, d + 2 * over, thick), rot=(0, s * pitch, 0))
    return (w / 2) * math.tan(pitch)


def gable_x(key, xs, cy, z0, d, rise, steps=6):
    """fills the triangular ends of a roof_x (at each x in xs)"""
    for x in xs:
        for i in range(steps):
            t = (i + 0.5) / steps
            box(key, (x, cy, z0 + rise * (i / steps) + rise / steps / 2), (0.3, d * (1 - t) + 0.1, rise / steps + 0.02))


def gable_y(key, ys, cx, z0, w, rise, steps=6):
    for y in ys:
        for i in range(steps):
            t = (i + 0.5) / steps
            box(key, (cx, y, z0 + rise * (i / steps) + rise / steps / 2), (w * (1 - t) + 0.1, 0.3, rise / steps + 0.02))


def window(prefix, x, y, z, w=1.6, h=1.8, face="-y", shutters=True, open_=0.5):
    """a dark window with a frame and two shutters, on a wall facing `face`"""
    if face in ("-y", "+y"):
        s = -1 if face == "-y" else 1
        box(prefix + "__Glass", (x, y + s * 0.05, z), (w, 0.2, h))
        box(prefix + "__Timber", (x, y + s * 0.12, z - h / 2 - 0.1), (w + 0.5, 0.3, 0.2))
        box(prefix + "__Timber", (x, y + s * 0.12, z + h / 2 + 0.1), (w + 0.5, 0.3, 0.2))
        if shutters:
            for side in (-1, 1):
                box(prefix + "__Plank", (x + side * (w / 2 + 0.35), y + s * (0.25 + open_ * 0.3), z), (0.7, 0.1, h),
                    rot=(0, 0, side * s * open_))
    else:
        s = -1 if face == "-x" else 1
        box(prefix + "__Glass", (x + s * 0.05, y, z), (0.2, w, h))
        box(prefix + "__Timber", (x + s * 0.12, y, z - h / 2 - 0.1), (0.3, w + 0.5, 0.2))
        box(prefix + "__Timber", (x + s * 0.12, y, z + h / 2 + 0.1), (0.3, w + 0.5, 0.2))
        if shutters:
            for side in (-1, 1):
                box(prefix + "__Plank", (x + s * (0.25 + open_ * 0.3), y + side * (w / 2 + 0.35), z), (0.1, 0.7, h),
                    rot=(0, 0, -side * s * open_))


def door(prefix, x, y, w=2.4, h=4.2, ajar=0.0):
    for i in range(4):
        box(prefix + "__Plank", (x - w / 2 + w / 8 + i * w / 4, y - 0.08, h / 2), (w / 4 - 0.04, 0.16, h))
    box(prefix + "__Timber", (x, y - 0.15, h + 0.2), (w + 0.6, 0.35, 0.4))
    for side in (-1, 1):
        box(prefix + "__Timber", (x + side * (w / 2 + 0.15), y - 0.15, h / 2), (0.3, 0.35, h))
    box(prefix + "__Iron", (x + w / 2 - 0.4, y - 0.22, h * 0.5), (0.15, 0.1, 0.4))


def chimney(prefix, x, y, z0, top):
    n = int((top - z0) / 0.9)
    for i in range(n):
        box(prefix + "__Stone", (x, y, z0 + 0.45 + i * 0.9), (1.4 + rng.uniform(-0.08, 0.08), 1.4, 0.95), rot=(0, 0, rng.uniform(-0.04, 0.04)))


# ------------------------------------------------------------------ houses
def casa_a():
    P = "CasaA"
    W, D = 12.0, 10.0
    # the ground floor: stone; the upper: plaster on a timber frame, jutting out at the front
    box(P + "__Stone", (0, 0, 0.3), (W + 0.6, D + 0.6, 0.6))
    box(P + "__Stone", (0, 0, 2.6), (W, D, 4.4))
    box(P + "__Timber", (0, -0.2, 4.95), (W + 0.4, D + 0.8, 0.5))
    box(P + "__Plaster", (0, -0.4, 7.2), (W, D + 0.4, 4.0))
    yf = -D / 2 - 0.6
    for x in (-W / 2, -W / 6, W / 6, W / 2):
        box(P + "__Timber", (x, yf - 0.02, 7.2), (0.35, 0.25, 4.0))
    for a, b in ((-W / 2, -W / 6), (W / 6, W / 2)):
        box(P + "__Timber", ((a + b) / 2, yf - 0.03, 7.2), (math.hypot(b - a, 4.0), 0.22, 0.3), rot=(0, math.atan2(4.0, b - a), 0))
    box(P + "__Timber", (0, yf - 0.02, 9.25), (W + 0.3, 0.28, 0.35))
    for x in (-W / 2, W / 2):
        box(P + "__Timber", (x, -0.4, 7.2), (0.3, D + 0.5, 0.35))
    rise = roof_x(P + "__Roof", 0, -0.4, 9.2, W, D + 0.4, 40)
    gable_x(P + "__Plaster", (-W / 2 + 0.1, W / 2 - 0.1), -0.4, 9.2, D + 0.4, rise)
    chimney(P, W / 2 - 1.6, 2.2, 8.0, 9.2 + rise + 1.4)
    door(P, -2.0, -D / 2)
    window(P, 3.0, -D / 2, 2.6, w=1.6, h=1.6)
    window(P, -3.4, yf, 7.2)
    window(P, 3.4, yf, 7.2)
    window(P, W / 2, 0, 7.2, face="+x")
    window(P, -W / 2, 1.0, 2.6, face="-x", shutters=False)
    # a flower box (dry) under the front upper window
    box(P + "__Plank", (3.4, yf - 0.4, 6.0), (2.0, 0.6, 0.4))
    box(P + "__Dirt", (3.4, yf - 0.4, 6.25), (1.8, 0.45, 0.1))
    # the step
    box(P + "__Stone", (-2.0, -D / 2 - 0.8, 0.2), (3.2, 1.4, 0.4))


def casa_b():
    P = "CasaB"
    W, D, H = 10.0, 8.0, 4.8
    box(P + "__Stone", (0, 0, 0.25), (W + 0.6, D + 0.6, 0.5))
    # rough stone walls: courses of blocks
    z = 0.5
    k = 0
    while z < H:
        h = 0.8
        for wall in ("front", "back", "left", "right"):
            length = W if wall in ("front", "back") else D
            x0 = -length / 2
            off = 0.6 if k % 2 else 0.0
            pos = x0 - off
            while pos < length / 2:
                seg = min(rng.uniform(1.2, 2.0), length / 2 - pos)
                a = max(pos, x0)
                if seg > 0.2 and pos + seg > x0:
                    c = (a + pos + seg) / 2
                    l = pos + seg - a
                    if wall == "front":
                        if not (-1.3 < c < 1.3 and z < 4.0) and not (2.0 < c < 3.6 and 1.6 < z < 3.4) and not (-3.6 < c < -2.0 and 1.6 < z < 3.4):
                            box(P + "__Stone", (c, -D / 2 + 0.35, z + h / 2), (l - 0.05, 0.7, h - 0.05))
                    elif wall == "back":
                        box(P + "__Stone", (c, D / 2 - 0.35, z + h / 2), (l - 0.05, 0.7, h - 0.05))
                    elif wall == "left":
                        box(P + "__Stone", (-W / 2 + 0.35, c, z + h / 2), (0.7, l - 0.05, h - 0.05))
                    else:
                        box(P + "__Stone", (W / 2 - 0.35, c, z + h / 2), (0.7, l - 0.05, h - 0.05))
                pos += seg
        z += h
        k += 1
    box(P + "__Timber", (0, 0, H + 0.2), (W, D, 0.4))  # the ceiling (closes the inside)
    rise = roof_x(P + "__Thatch", 0, 0, H + 0.2, W, D, 48, over=0.9, thick=0.8)
    gable_x(P + "__Stone", (-W / 2 + 0.35, W / 2 - 0.35), 0, H + 0.2, D, rise)
    box(P + "__Thatch", (0, 0, H + 0.2 + rise + 0.3), (W + 2, 1.0, 0.6))  # the ridge
    chimney(P, -W / 2 + 0.9, 1.6, H, H + rise + 1.6)
    door(P, 0, -D / 2, w=2.2, h=3.8)
    window(P, 2.8, -D / 2, 2.5, w=1.4, h=1.4)
    window(P, -2.8, -D / 2, 2.5, w=1.4, h=1.4)
    window(P, W / 2, 0, 2.5, face="+x", w=1.4, h=1.4)


def casa_c():
    P = "CasaC"
    W, D = 8.0, 9.0
    box(P + "__Stone", (0, 0, 0.3), (W + 0.6, D + 0.6, 0.6))
    box(P + "__Plaster", (0, 0, 2.6), (W, D, 4.2))
    box(P + "__Timber", (0, -0.3, 4.85), (W + 0.6, D + 0.6, 0.4))
    box(P + "__Plaster", (0, -0.4, 7.0), (W + 0.4, D + 0.2, 3.9))
    box(P + "__Timber", (0, -0.5, 9.1), (W + 0.8, D + 0.4, 0.35))
    for x in (-W / 2, 0, W / 2):
        box(P + "__Timber", (x, -D / 2 - 0.05, 2.6), (0.35, 0.25, 4.2))
        box(P + "__Timber", ((x * 1.05), -D / 2 - 0.55, 7.0), (0.35, 0.25, 3.9))
    rise = roof_y(P + "__Roof", 0, -0.5, 9.25, W + 0.8, D + 0.4, 52, over=0.6)
    gable_y(P + "__Plaster", (-D / 2 - 0.55, D / 2 - 0.4), 0, 9.25, W + 0.6, rise, steps=8)
    for y in (-D / 2 - 0.65,):
        for i in range(3):
            t = i / 3
            box(P + "__Timber", (0, y, 9.25 + rise * t + 0.4), (0.3, 0.2, rise / 3 + 0.3))
    window(P, 0, -D / 2 - 0.7, 10.6, w=1.2, h=1.4, shutters=False)
    door(P, -1.8, -D / 2, w=2.2, h=4.0)
    window(P, 2.0, -D / 2, 2.6, w=1.4, h=1.6)
    window(P, -2.0, -D / 2 - 0.6, 7.0)
    window(P, 2.0, -D / 2 - 0.6, 7.0)
    window(P, -W / 2 - 0.2, 0, 7.0, face="-x")
    chimney(P, 0, D / 2 - 1.2, 8.0, 9.25 + rise + 1.2)
    # a hanging sign bracket (the sign is long gone)
    box(P + "__Iron", (W / 2 + 0.6, -D / 2 - 0.3, 5.6), (1.6, 0.12, 0.12))
    box(P + "__Plank", (W / 2 + 1.0, -D / 2 - 0.3, 4.9), (1.2, 0.1, 0.9), rot=(0, 0.15, 0))


def ferraria():
    P = "Ferraria"
    W, D = 9.0, 7.0
    box(P + "__Stone", (0, 0, 0.15), (W, D, 0.3))
    for x in (-W / 2 + 0.3, W / 2 - 0.3):
        for y in (-D / 2 + 0.3, D / 2 - 0.3):
            log(P + "__Timber", (x, y, 0.3), (x, y, 5.2 if y > 0 else 4.0), 0.25)
    box(P + "__Plank", (0, D / 2 - 0.2, 2.6), (W, 0.3, 4.6))  # the back wall
    # the lean-to roof: high at the back
    ang = math.atan2(1.2, D)
    box(P + "__Roof", (0, 0, 4.7), (W + 1.2, D / math.cos(ang) + 1.2, 0.3), rot=(ang, 0, 0))
    # the hearth: a stone block with a hood, embers cold
    box(P + "__Stone", (-W / 2 + 1.8, D / 2 - 1.5, 1.2), (3.0, 2.4, 2.4))
    box(P + "__Hole", (-W / 2 + 1.8, D / 2 - 1.5, 2.45), (2.0, 1.4, 0.12))
    box(P + "__Dirt", (-W / 2 + 1.8, D / 2 - 1.5, 2.5), (1.6, 1.0, 0.08))
    box(P + "__Stone", (-W / 2 + 1.8, D / 2 - 1.2, 4.0), (2.4, 1.6, 0.6))
    chimney(P, -W / 2 + 1.8, D / 2 - 1.0, 4.3, 7.4)
    # the anvil on a stump
    log(P + "__Wood", (1.2, 0, 0.3), (1.2, 0, 1.6), 0.6, 7)
    box(P + "__Iron", (1.2, 0, 1.85), (1.4, 0.55, 0.5))
    box(P + "__Iron", (1.2 + 0.85, 0, 1.95), (0.5, 0.3, 0.3))
    # a quenching barrel and tools on the wall
    log(P + "__Wood", (3.2, 1.6, 0.3), (3.2, 1.6, 1.8), 0.6, 8)
    box(P + "__Hole", (3.2, 1.6, 1.82), (0.9, 0.9, 0.05))
    for i in range(3):
        box(P + "__Iron", (0.5 + i * 0.6, D / 2 - 0.45, 2.8), (0.1, 0.1, 1.4))


def celeiro():
    P = "Celeiro"
    W, D, H = 14.0, 10.0, 6.0
    box(P + "__Stone", (0, 0, 0.2), (W + 0.4, D + 0.4, 0.4))
    # vertical boards
    n = int(W / 0.8)
    for i in range(n):
        x = -W / 2 + 0.4 + i * 0.8
        for y in (-D / 2, D / 2):
            if y < 0 and abs(x) < 2.6:
                continue  # the big door
            box(P + "__Plank", (x, y, H / 2 + 0.2), (0.76, 0.25, H))
    n = int(D / 0.8)
    for i in range(n):
        y = -D / 2 + 0.4 + i * 0.8
        for x in (-W / 2, W / 2):
            box(P + "__Plank", (x, y, H / 2 + 0.2), (0.25, 0.76, H))
    for x in (-W / 2, W / 2):
        for y in (-D / 2, D / 2):
            box(P + "__Timber", (x, y, H / 2 + 0.2), (0.5, 0.5, H + 0.2))
    rise = roof_x(P + "__Roof", 0, 0, H + 0.2, W, D, 45)
    gable_x(P + "__Plank", (-W / 2 + 0.1, W / 2 - 0.1), 0, H + 0.2, D, rise)
    # the big door: two leaves, one swung open, with a cross brace
    box(P + "__Plank", (-1.3, -D / 2 - 0.1, H / 2 + 0.2), (2.6, 0.2, H - 0.4))
    box(P + "__Timber", (-1.3, -D / 2 - 0.25, H / 2 + 0.2), (math.hypot(2.6, H - 0.4), 0.15, 0.3), rot=(0, math.atan2(H - 0.4, 2.6), 0))
    box(P + "__Plank", (2.6 + 1.0, -D / 2 - 1.2, H / 2 + 0.2), (0.2, 2.6, H - 0.4), rot=(0, 0, 0.35))
    box(P + "__Hole", (1.3, -D / 2 + 0.2, H / 2 + 0.2), (2.6, 0.2, H - 0.4))
    # the loft door in the gable, hay showing
    box(P + "__Hole", (-W / 2 - 0.1, 0, H + 1.6), (0.2, 2.0, 1.8))
    box(P + "__Hay", (-W / 2 - 0.25, 0, H + 1.0), (0.5, 1.8, 0.6))


def igreja():
    P = "Igreja"
    W, D, H = 22.0, 30.0, 14.0
    box(P + "__Stone", (0, 0, 0.5), (W + 0.8, D + 0.8, 1.0))
    # the nave's walls (hollow: the side walls leave a gap for windows)
    for x in (-W / 2 + 0.6, W / 2 - 0.6):
        box(P + "__Stone", (x, 0, H / 2 + 0.5), (1.2, D, H))
        for k in range(4):
            y = -D / 2 + 5 + k * 7
            # buttresses
            box(P + "__Stone", (x + (1 if x > 0 else -1) * 1.0, y + 3.5, 3.5), (1.4, 1.6, 6.0))
            box(P + "__Stone", (x + (1 if x > 0 else -1) * 0.8, y + 3.5, 7.4), (1.0, 1.4, 2.0), rot=(0, (1 if x > 0 else -1) * -0.5, 0))
            # tall narrow windows
            box(P + "__Glass", (x + (1 if x > 0 else -1) * 0.55, y, 7.5), (0.2, 1.4, 4.4))
            box(P + "__Stone", (x + (1 if x > 0 else -1) * 0.65, y, 9.9), (0.3, 1.8, 0.5))
    for y in (-D / 2 + 0.6, D / 2 - 0.6):
        box(P + "__Stone", (0, y, H / 2 + 0.5), (W, 1.2, H))
    rise = roof_y(P + "__Roof", 0, 0, H + 0.5, W, D, 50, over=0.8, thick=0.5)
    gable_y(P + "__Stone", (-D / 2 + 0.6, D / 2 - 0.6), 0, H + 0.5, W, rise, steps=10)
    box(P + "__Stone", (0, D / 2 - 0.4, H + 0.5 + rise * 0.45), (2.4, 0.4, 2.4))  # round window (back)
    box(P + "__Glass", (0, D / 2 - 0.15, H + 0.5 + rise * 0.45), (1.8, 0.3, 1.8))
    # the tower at the front (its front face at y = -16)
    TY = -12.0
    T = 8.0
    for i in range(15):
        z = 1.0 + i * 2.0
        box(P + "__Stone", (0, TY, z + 1.0), (T - (0.0 if i % 3 else -0.3), T - (0.0 if i % 3 else -0.3), 2.0))
    # the door: a deep arch (stacked stones) over a dark opening; the two leaves are their own
    # piece (PortaIgreja), placed at x = -2 and x = 2, y = TY - T / 2 - 0.12, so they can swing
    box(P + "__Hole", (0, TY - T / 2 - 0.02, 4.0), (4.0, 0.2, 7.0))
    for i in range(7):
        a = math.pi * i / 6
        box(P + "__Stone", (math.cos(a) * 2.6, TY - T / 2 - 0.25, 7.0 + math.sin(a) * 1.4), (1.0, 0.5, 0.8), rot=(0, -a + math.pi / 2, 0))
    for side in (-1, 1):
        box(P + "__Stone", (side * 2.6, TY - T / 2 - 0.25, 3.5), (0.9, 0.5, 7.0))
    box(P + "__Stone", (0, TY - T / 2 - 0.5, 1.15), (6.0, 1.4, 0.3))  # the step
    window(P, 0, TY - T / 2, 13.0, w=1.0, h=2.4, shutters=False)
    window(P, 0, TY - T / 2, 23.0, w=1.0, h=2.4, shutters=False)
    # the belfry, over the nave's ridge (27.6): open on the four sides, under pointed arches. The
    # bell in it is the Order's own, a scene prop (Sino, SinoJugo: server/Brumavale hangs it, its
    # crown at 37.0)
    box(P + "__Stone", (0, TY, 31.2), (T + 0.8, T + 0.8, 0.5))
    q = T / 2 - 0.7
    for x in (-q, q):
        for y in (-q, q):
            box(P + "__Stone", (x, TY + y, 34.6), (1.4, 1.4, 6.4))
            box(P + "__Stone", (x * 1.06, TY + y * 1.06, 38.6), (1.1, 1.1, 1.6))
            spire(P + "__Roof", (x * 1.06, TY + y * 1.06, 39.4), 0.75, 2.2)
    for s in (-1, 1):
        for h in (-1, 1):
            box(P + "__Stone", (h * 1.5, TY + s * q, 36.9), (3.2, 0.8, 0.8), rot=(0, h * 0.62, 0))
            box(P + "__Stone", (s * q, TY + h * 1.5, 36.9), (0.8, 3.2, 0.8), rot=(-h * 0.62, 0, 0))
        box(P + "__Stone", (0, TY + s * q, 31.9), (5.4, 0.7, 1.0))  # the sills
        box(P + "__Stone", (s * q, TY, 31.9), (0.7, 5.4, 1.0))
    box(P + "__Stone", (0, TY, 38.1), (T + 0.6, T + 0.6, 0.7))
    spire(P + "__Roof", (0, TY, 38.4), T * 0.68, 11.0)
    box(P + "__Iron", (0, TY, 50.2), (0.24, 0.24, 3.0))  # the iron cross
    box(P + "__Iron", (0, TY, 50.8), (1.4, 0.24, 0.24))


# ------------------------------------------------------------------ the square
def poco():
    P = "Poco"
    for k in range(10):
        a = k / 10 * math.tau
        box(P + "__Stone", (math.cos(a) * 2.5, math.sin(a) * 2.5, 1.2), (1.0, 1.7, 2.4), rot=(0, 0, a))
        box(P + "__Stone", (math.cos(a) * 2.5, math.sin(a) * 2.5, 2.55), (1.3, 1.75, 0.35), rot=(0, 0, a))
    box(P + "__Hole", (0, 0, 2.2), (4.0, 4.0, 0.1))
    for x in (-2.6, 2.6):
        log(P + "__Timber", (x, 0, 2.4), (x, 0, 6.2), 0.22)
    log(P + "__Wood", (-2.8, 0, 4.6), (2.8, 0, 4.6), 0.18)  # the crank's axle
    box(P + "__Timber", (3.0, 0, 4.2), (0.15, 0.15, 0.9))
    box(P + "__Cloth", (0, 0, 3.6), (0.08, 0.08, 2.0))  # rope
    log(P + "__Wood", (0, 0, 2.3), (0, 0, 2.9), 0.35, 7, 0.42)  # bucket
    box(P + "__Iron", (0, 0, 2.95), (0.85, 0.08, 0.08))
    roof_x(P + "__Roof", 0, 0, 6.1, 6.0, 3.0, 35, over=0.5, thick=0.25)


def banquete():
    P = "Banquete"
    L = 11.0
    # the table along X: top at 3
    box(P + "__Wood", (0, 0, 2.95), (L, 2.8, 0.3))
    for x in (-L / 2 + 0.8, L / 2 - 0.8):
        for y in (-1.0, 1.0):
            box(P + "__Timber", (x, y, 1.4), (0.35, 0.35, 2.8))
    box(P + "__Cloth", (0, 0, 3.12), (L - 0.6, 2.2, 0.06))
    for y in (-1.15, 1.15):
        box(P + "__Cloth", (0, y, 2.85), (L - 0.6, 0.06, 0.6))
    # benches, one knocked over
    box(P + "__Wood", (0, -2.3, 1.7), (L - 1, 0.9, 0.25))
    for x in (-L / 2 + 1.2, 0, L / 2 - 1.2):
        box(P + "__Timber", (x, -2.3, 0.8), (0.3, 0.7, 1.6))
    box(P + "__Wood", (0.6, 2.9, 0.45), (L - 2, 0.9, 0.25), rot=(math.radians(80), 0, 0.05))
    for x in (-L / 2 + 1.6, L / 2 - 1.6):
        box(P + "__Timber", (x + 0.6, 3.6, 0.5), (0.3, 1.6, 0.7))
    # places set: plates, bread, cups; a jug, a roast, a cup tipped over
    for i in range(5):
        x = -L / 2 + 1.4 + i * 2.05
        for y in (-0.6, 0.6):
            log(P + "__Plate", (x, y, 3.15), (x, y, 3.25), 0.45, 8)
            box(P + "__Bread", (x + rng.uniform(-0.1, 0.1), y + rng.uniform(-0.1, 0.1), 3.4), (0.5, 0.35, 0.28), rot=(0, 0, rng.uniform(0, 3)))
            if (i + (1 if y > 0 else 0)) % 3 == 0:
                log(P + "__Iron", (x + 0.7, y * 1.3, 3.15), (x + 0.7, y * 1.3, 3.7), 0.18, 6)
    log(P + "__Iron", (1.2, 0.1, 3.3), (1.9, 0.3, 3.35), 0.18, 6)  # the tipped cup
    log(P + "__Bread", (-0.4, 0, 3.2), (-0.4, 0, 3.75), 0.55, 8, 0.3)  # a jug
    box(P + "__Plate", (3.2, 0, 3.2), (1.6, 1.0, 0.1))
    box(P + "__Bread", (3.2, 0, 3.55), (1.2, 0.7, 0.6))  # the roast


def barraca():
    P = "Barraca"
    W, D = 5.0, 3.0
    for x in (-W / 2, W / 2):
        for y in (-D / 2, D / 2):
            log(P + "__Timber", (x, y, 0), (x, y, 4.0 if y > 0 else 3.4), 0.14, 5)
    box(P + "__Plank", (0, -0.4, 2.4), (W, 1.4, 0.2))  # the counter
    box(P + "__Plank", (0, -1.05, 1.3), (W, 0.12, 2.2))
    ang = math.atan2(0.6, D)
    box(P + "__Banner", (0, 0, 3.8), (W + 0.6, D + 1.0, 0.1), rot=(ang, 0, 0))
    for i in range(6):  # the scalloped edge
        box(P + "__Banner", (-W / 2 + 0.4 + i * (W / 5.5), -D / 2 - 0.55, 3.3), (0.6, 0.06, 0.5))
    # baskets and a crate on the counter, spilled apples
    log(P + "__Wood", (-1.4, -0.4, 2.5), (-1.4, -0.4, 3.0), 0.5, 8, 0.6)
    log(P + "__Wood", (0.2, -0.4, 2.5), (0.2, -0.4, 2.9), 0.45, 8, 0.55)
    box(P + "__Plank", (1.6, -0.3, 2.85), (1.2, 0.9, 0.7))
    for i in range(5):
        box(P + "__Banner", (0.2 + rng.uniform(-0.3, 0.3), -0.4 + rng.uniform(-0.3, 0.3), 3.0), (0.25, 0.25, 0.25))


def poste():
    P = "Poste"
    log(P + "__Timber", (0, 0, 0), (0, 0, 7.0), 0.18, 6)
    box(P + "__Timber", (0.6, 0, 6.8), (1.4, 0.15, 0.15))
    box(P + "__Iron", (1.2, 0, 6.4), (0.5, 0.5, 0.1))
    box(P + "__Glass", (1.2, 0, 6.05), (0.4, 0.4, 0.6))
    box(P + "__Iron", (1.2, 0, 5.7), (0.5, 0.5, 0.1))
    box(P + "__Stone", (0, 0, 0.3), (0.8, 0.8, 0.6))


# ------------------------------------------------------------------ the clues
def diario():
    P = "Diario"
    # a porch bench (3 long) with the open diary on it, a candle burnt down
    box(P + "__Wood", (0, 0, 1.75), (3.2, 1.0, 0.22))
    for x in (-1.3, 1.3):
        box(P + "__Timber", (x, 0, 0.85), (0.25, 0.9, 1.7))
    box(P + "__Wood", (0, 0.45, 2.6), (3.2, 0.15, 0.7))  # the back rest
    for x in (-1.3, 1.3):
        box(P + "__Timber", (x, 0.45, 1.9), (0.2, 0.15, 1.6))
    box(P + "__Leather", (0.3, -0.05, 1.92), (1.2, 0.85, 0.1), rot=(0, 0, 0.25))
    box(P + "__Paper", (0.3 - 0.27 * math.cos(0.25), -0.05 - 0.27 * math.sin(0.25), 1.99), (0.55, 0.75, 0.04), rot=(0, 0.05, 0.25))
    box(P + "__Paper", (0.3 + 0.27 * math.cos(0.25), -0.05 + 0.27 * math.sin(0.25), 1.99), (0.55, 0.75, 0.04), rot=(0, -0.05, 0.25))
    log(P + "__Plate", (-0.9, 0, 1.86), (-0.9, 0, 1.92), 0.25, 8)
    log(P + "__Paper", (-0.9, 0, 1.92), (-0.9, 0, 2.15), 0.08, 6)


def alcapao():
    P = "Alcapao"
    # a cellar hatch against a wall: a stone frame, two slanted plank doors, an iron ring
    for x in (-1.9, 1.9):
        box(P + "__Stone", (x, 0, 0.35), (0.6, 4.0, 0.7))
    box(P + "__Stone", (0, -1.9, 0.25), (4.4, 0.6, 0.5))
    box(P + "__Stone", (0, 1.9, 0.6), (4.4, 0.6, 1.2))
    ang = math.atan2(0.7, 3.4)
    for x in (-0.82, 0.82):
        for i in range(3):
            box(P + "__Plank", (x - 0.5 + i * 0.5 + 0.25 * (1 if x < 0 else 0) - 0.25 * (0 if x < 0 else 1) + 0.25, 0, 0.65),
                (0.47, 3.5, 0.15), rot=(ang, 0, 0))
        box(P + "__Timber", (x, -0.9, 0.5), (1.5, 0.25, 0.12), rot=(ang, 0, 0))
        box(P + "__Timber", (x, 0.9, 0.85), (1.5, 0.25, 0.12), rot=(ang, 0, 0))
    log(P + "__Iron", (-0.25, -0.5, 0.75), (0.25, -0.5, 0.75), 0.18, 8)
    box(P + "__Iron", (0, -0.5, 0.65), (0.3, 0.15, 0.1))
    # a sack and potatoes spilled by it
    box(P + "__Cloth", (2.8, -0.8, 0.5), (1.0, 0.8, 1.0), rot=(0, 0, 0.3))


# ------------------------------------------------------------------ the cemetery
def lapides():
    # a rounded headstone, a cross, a broad slab
    P = "Lapide1"
    box(P + "__Stone", (0, 0, 1.0), (1.6, 0.4, 2.0))
    for i in range(5):
        a = math.pi * i / 4
        box(P + "__Stone", (math.cos(a) * 0.55, 0, 2.0 + math.sin(a) * 0.4), (0.6, 0.4, 0.4), rot=(0, -a, 0))
    box(P + "__Stone", (0, 0, 0.12), (2.0, 0.8, 0.24))
    P = "Lapide2"
    box(P + "__Stone", (0, 0, 1.4), (0.4, 0.4, 2.8))
    box(P + "__Stone", (0, 0, 2.1), (1.6, 0.38, 0.4))
    box(P + "__Stone", (0, 0, 0.15), (1.0, 1.0, 0.3))
    P = "Lapide3"
    box(P + "__Stone", (0, 0, 0.9), (2.0, 0.5, 1.8), rot=(0.08, 0.06, 0))
    box(P + "__Stone", (0, 0, 1.85), (2.2, 0.6, 0.2), rot=(0.08, 0.06, 0))


def cova():
    P = "Cova"
    # an open grave: a dark pit with earthen edges, the dirt heaped beside it, a shovel
    box(P + "__Hole", (0, 0, 0.05), (1.8, 3.2, 0.1))
    for x in (-1.1, 1.1):
        box(P + "__Dirt", (x, 0, 0.15), (0.4, 3.6, 0.3))
    for y in (-1.8, 1.8):
        box(P + "__Dirt", (0, y, 0.15), (2.6, 0.4, 0.3))
    for i in range(6):
        box(P + "__Dirt", (2.3 + rng.uniform(-0.3, 0.3), rng.uniform(-1.2, 1.2), 0.3 + i * 0.05),
            (rng.uniform(1.0, 1.6), rng.uniform(1.0, 1.6), rng.uniform(0.4, 0.8)), rot=(0, 0, rng.uniform(0, 3)))
    log(P + "__Wood", (2.6, 0.6, 0.6), (3.0, 1.4, 2.6), 0.07, 5)
    box(P + "__Iron", (2.55, 0.5, 0.45), (0.4, 0.1, 0.6), rot=(0.3, 0, 0.45))


def tumulo():
    P = "Tumulo"
    box(P + "__Dirt", (0, 0, 0.2), (1.8, 3.2, 0.4))
    box(P + "__Dirt", (0, 0, 0.45), (1.3, 2.8, 0.3))


def trapdoor():
    P = "Trapdoor"
    for x in (-1.7, 1.7):
        box(P + "__Stone", (x, 0, 0.25), (0.5, 3.9, 0.5))
    for y in (-1.7, 1.7):
        box(P + "__Stone", (0, y, 0.25), (3.9, 0.5, 0.5))
    box(P + "__Hole", (0, 0, 0.1), (2.9, 2.9, 0.1))
    # steps going down, seen through
    for i in range(3):
        box(P + "__Stone", (0, -0.9 + i * 0.6, -0.1 - i * 0.2), (2.6, 0.6, 0.2))
    # the lid, open, leaning back on its hinge (at +Y)
    box(P + "__Iron", (0, 1.95 + 0.4, 1.45), (3.0, 0.15, 2.9), rot=(math.radians(-15), 0, 0))
    for i in range(3):
        box(P + "__Iron", (-1 + i, 2.25 + 0.4, 1.45), (0.15, 0.1, 2.9), rot=(math.radians(-15), 0, 0))
    log(P + "__Iron", (-0.3, 2.0, 2.2), (0.3, 2.0, 2.2), 0.2, 8)


def muro():
    P = "MuroPedra"
    for i in range(4):
        box(P + "__Stone", (-1.5 + i + rng.uniform(-0.05, 0.05), 0, 0.4), (0.96, 0.9, 0.8), rot=(0, 0, rng.uniform(-0.05, 0.05)))
        box(P + "__Stone", (-1.0 + i * 0.95 if i < 3 else 1.5, 0, 1.1), (0.9, 0.8, 0.6), rot=(0, 0, rng.uniform(-0.08, 0.08)))
    box(P + "__Stone", (0, 0, 1.5), (4.0, 1.0, 0.2))


# ------------------------------------------------------------------ props
def cerca():
    P = "Cerca"
    for x in (-2.0, 0.0, 2.0):
        log(P + "__Timber", (x, 0, 0), (x, 0, 2.4), 0.13, 5)
    for z in (0.9, 1.9):
        box(P + "__Wood", (0, 0.1, z), (4.2, 0.12, 0.3), rot=(0, rng.uniform(-0.04, 0.04), 0))


def carroca():
    P = "Carroca"
    box(P + "__Plank", (0, 0, 1.9), (3.2, 5.0, 0.2))
    for x in (-1.6, 1.6):
        box(P + "__Plank", (x, 0, 2.4), (0.15, 5.0, 0.9))
    box(P + "__Plank", (0, 2.5, 2.4), (3.2, 0.15, 0.9))
    for x in (-1.85, 1.85):
        bm = bm_for(P + "__Wood")
        r = bmesh.ops.create_cone(bm, cap_ends=True, segments=10, radius1=1.2, radius2=1.2, depth=0.25)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((x, 0.6, 1.2)) @ Matrix.Rotation(math.pi / 2, 4, "Y"), verts=r["verts"])
    log(P + "__Iron", (-1.9, 0.6, 1.2), (1.9, 0.6, 1.2), 0.1, 6)
    for x in (-0.6, 0.6):
        log(P + "__Wood", (x, -2.4, 1.8), (x, -5.0, 0.3), 0.1, 5)  # the shafts, resting on the ground
    box(P + "__Hay", (0.3, 0.6, 2.4), (2.2, 2.6, 0.8), rot=(0, 0, 0.1))
    box(P + "__Cloth", (-0.6, -1.4, 2.35), (1.0, 0.8, 0.7), rot=(0, 0, 0.4))


def barril():
    P = "Barril"
    log(P + "__Wood", (0, 0, 0), (0, 0, 0.9), 0.8, 10, 0.95)
    log(P + "__Wood", (0, 0, 0.9), (0, 0, 1.8), 0.95, 10, 0.8)
    for z in (0.3, 1.5):
        log(P + "__Iron", (0, 0, z - 0.06), (0, 0, z + 0.06), 0.93, 10)
    log(P + "__Timber", (0, 0, 1.78), (0, 0, 1.84), 0.82, 10)


def caixote():
    P = "Caixote"
    box(P + "__Plank", (0, 0, 0.8), (1.6, 1.6, 1.6))
    for z in (0.15, 1.45):
        for y in (-0.82, 0.82):
            box(P + "__Timber", (0, y, z), (1.7, 0.08, 0.25))
        for x in (-0.82, 0.82):
            box(P + "__Timber", (x, 0, z), (0.08, 1.7, 0.25))


def feno():
    P = "Feno"
    box(P + "__Hay", (0, 0, 0.75), (2.8, 1.6, 1.5))
    for x in (-0.8, 0.8):
        box(P + "__Cloth", (x, 0, 0.75), (0.08, 1.65, 1.55))


def lenha():
    P = "Lenha"
    for row in range(4):
        for i in range(6 - row):
            x = -1.5 + i * 0.6 + row * 0.3
            log(P + "__Wood", (x, -0.9, 0.28 + row * 0.5), (x, 0.9, 0.28 + row * 0.5), 0.26, 5)
    for x in (-2.0, 2.0):
        log(P + "__Timber", (x, 0, 0), (x, 0, 2.4), 0.12, 5)


def varal():
    P = "Varal"
    for x in (-3.0, 3.0):
        log(P + "__Timber", (x, 0, 0), (x, 0, 4.0), 0.12, 5)
    box(P + "__Cloth", (0, 0, 3.8), (6.0, 0.04, 0.04))
    for x, w, h in ((-1.8, 1.2, 1.6), (-0.2, 1.6, 1.2), (1.5, 1.0, 1.8)):
        box(P + "__Cloth", (x, 0, 3.8 - h / 2), (w, 0.05, h), rot=(0, rng.uniform(-0.05, 0.05), 0))


def arvore():
    P = "ArvoreSeca"
    log(P + "__Timber", (0, 0, 0), (0.2, 0.1, 6.0), 0.55, 7, 0.3)
    branches = [((0.15, 0.05, 3.2), (-2.2, 0.4, 5.6), 0.22), ((0.2, 0.1, 4.4), (2.0, -0.8, 6.8), 0.18),
                ((0.2, 0.1, 5.6), (-0.8, -1.6, 7.8), 0.14), ((0.2, 0.1, 5.8), (1.2, 1.4, 8.0), 0.13),
                ((-1.4, 0.3, 4.9), (-2.8, 1.4, 6.0), 0.08), ((1.3, -0.5, 6.0), (2.6, 0.2, 7.2), 0.07)]
    for a, b, r in branches:
        log(P + "__Timber", a, b, r, 5, r * 0.5)
    for i in range(4):
        a = i / 4 * math.tau + 0.4
        log(P + "__Timber", (0, 0, 0.5), (math.cos(a) * 1.3, math.sin(a) * 1.3, 0.0), 0.2, 5, 0.08)


def porta_igreja():
    # one leaf of the church door; its origin is the hinge (at the ground), the leaf runs along +x
    # (2 wide) and is the same on both faces, so the other leaf is this one turned around
    P = "PortaIgreja"
    for i in range(2):
        box(P + "__Plank", (0.5 + i * 1.0, 0, 3.6), (0.96, 0.15, 6.2))
    for z in (1.8, 5.4):
        box(P + "__Iron", (1.0, 0, z), (1.9, 0.2, 0.16))  # straps, through both faces
    for side in (-1, 1):
        box(P + "__Iron", (1.6, side * 0.14, 3.4), (0.2, 0.1, 0.6))  # the handles


def placa():
    P = "Placa"
    log(P + "__Timber", (0, 0, 0), (0, 0, 4.2), 0.16, 6)
    box(P + "__Plank", (0.9, 0, 3.4), (2.6, 0.15, 0.8), rot=(0, 0.08, 0))
    box(P + "__Plank", (-0.6, 0, 2.6), (2.2, 0.15, 0.7), rot=(0, -0.12, 0))


for fn in (casa_a, casa_b, casa_c, ferraria, celeiro, igreja, poco, banquete, barraca, poste, diario, alcapao,
           lapides, cova, tumulo, trapdoor, muro, cerca, carroca, barril, caixote, feno, lenha, varal, arvore, placa, porta_igreja):
    fn()

col = bpy.context.scene.collection
objs = []
for key, b in meshes.items():
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    me = bpy.data.meshes.new(key)
    b.to_mesh(me)
    b.free()
    for p in me.polygons:
        p.use_smooth = False
    ob = bpy.data.objects.new(key, me)
    me.materials.append(MATS[key.split("__")[1]])
    col.objects.link(ob)
    objs.append(ob)

for name, loc in (("ANCHOR_O", (0, 0, 0)), ("ANCHOR_X", (2, 0, 0)), ("ANCHOR_Y", (0, 2, 0))):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=0.04)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    a = bpy.data.objects.new(name, me)
    a.location = loc
    col.objects.link(a)

tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
print("TRIS max", max(tris.items(), key=lambda kv: kv[1]), "total", sum(tris.values()))

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=str(HERE / "export" / "Village.glb"), use_selection=True, export_apply=True,
                          export_materials="NONE")
print("EXPORTED", len(objs))

# ------------------------------------------------------------------ previews
scene = bpy.context.scene
for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        pass
for o in bpy.data.objects:
    if o.name.startswith("ANCHOR"):
        o.hide_render = True
# a lineup: every piece in a grid, front toward the camera
order = ["CasaA", "CasaB", "CasaC", "Ferraria", "Celeiro", "Igreja", "Poco", "Banquete", "Barraca", "Poste",
         "Diario", "Alcapao", "Lapide1", "Lapide2", "Lapide3", "Cova", "Tumulo", "Trapdoor", "MuroPedra", "Cerca",
         "Carroca", "Barril", "Caixote", "Feno", "Lenha", "Varal", "ArvoreSeca", "Placa", "PortaIgreja"]
SPOT = {}
x = 0.0
row1 = order[:6]
for name in row1:
    w = {"Celeiro": 16, "Igreja": 26, "CasaA": 14}.get(name, 12)
    SPOT[name] = (x + w / 2, 30.0)
    x += w + 2
x = 0.0
for name in order[6:]:
    SPOT[name] = (x + 3, 0.0)
    x += 7
for o in objs:
    sx, sy = SPOT[o.name.split("__")[0]]
    o.location = (sx, sy, 0)
bpy.ops.mesh.primitive_plane_add(size=400, location=(70, 20, 0))
ground = bpy.context.active_object
gm = bpy.data.materials.new("Ground")
gm.use_nodes = True
next(n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.2, 0.21, 0.17, 1)
ground.data.materials.append(gm)
w = bpy.data.worlds.new("W")
scene.world = w
w.use_nodes = True
next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs["Color"].default_value = (0.55, 0.55, 0.55, 1)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 4
sun.rotation_euler = (math.radians(55), 0, math.radians(-30))
col.objects.link(sun)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
cam.data.lens = 35
col.objects.link(cam)
scene.camera = cam
scene.render.resolution_x, scene.render.resolution_y = 1600, 900


def shot(path, loc, look):
    cam.location = loc
    d = mathutils.Vector(look) - mathutils.Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(HERE / "out" / path)
    bpy.ops.render.render(write_still=True)


scene.render.resolution_x, scene.render.resolution_y = 1000, 700
for name in row1:
    sx, sy = SPOT[name]
    big = 2.2 if name == "Igreja" else 1.0
    shot("b_" + name + ".png", (sx - 10 * big, sy - 22 * big, 10 * big), (sx, sy, 4 * big))
for name in ("Poco", "Banquete", "Diario", "Alcapao", "Cova", "Trapdoor", "Carroca", "Barril", "Barraca"):
    sx, sy = SPOT[name]
    shot("p_" + name + ".png", (sx - 3, sy - 8, 5), (sx, sy, 1.2))
print("RENDERED")
