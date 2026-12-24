"""The combat field: an open meadow ringed by trees, where the party fights on a hex grid.
The pieces are modelled each at its own origin (its foot, the front toward -Y); the game places
them (server/CombatArena.luau): the ground once, the trees in a ring around the grid, a few
rocks, bushes, stumps and the fallen log in the field (they block hexes).

    blender -b --python field.py

Blocky and faceted like the rest of the game (cubes and octagons). 1 unit = 1 stud.
Spaces are Blender's (+Z up, the front toward -Y). Meshes are named "<Prop>__<Mat>"
(Mat: Grass, Dirt, Bark, Red, Orange, Yellow, Green, Pine, Stone, Moss, Wood); the import gives
each its Roblox material and colour. Exported with the anchors ANCHOR_O/X/Y (the frame).

  Ground   a meadow 240 across: flat inside 40 of the centre (the grid's floor, at z = 0), rising
           into low hills toward the edge so the trees beyond stand higher and fade in the fog;
           a dirt road crosses it west to east
  TreeA    broad autumn tree: a trunk and stacked leafy blocks (red and orange)
  TreeB    pine: dark tiers getting smaller toward the top
  TreeC    slim tree with a yellow crown
  Rock, RockSmall, Bush, Stump
  Log      the fallen trunk across the road (the ambush), about two hexes long
"""

import math
import random
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
(HERE / "export").mkdir(exist_ok=True)
(HERE / "out").mkdir(exist_ok=True)

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)

PREVIEW = {
    "Grass": (0.25, 0.32, 0.12), "Dirt": (0.42, 0.3, 0.17), "Bark": (0.2, 0.12, 0.07),
    "Red": (0.55, 0.12, 0.06), "Orange": (0.7, 0.3, 0.07), "Yellow": (0.75, 0.58, 0.15),
    "Green": (0.25, 0.35, 0.12), "Pine": (0.08, 0.17, 0.09), "Stone": (0.4, 0.39, 0.37),
    "Moss": (0.23, 0.3, 0.12), "Wood": (0.45, 0.3, 0.17),
}
MATS = {}
for name, rgb in PREVIEW.items():
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*rgb, 1)
    MATS[name] = m

meshes = {}
rng = random.Random(7)


def bm_for(key):
    if key not in meshes:
        meshes[key] = bmesh.new()
    return meshes[key]


def box(key, center, size, rot_z=0.0, tilt=(0.0, 0.0)):
    b = bm_for(key)
    r = bmesh.ops.create_cube(b, size=1.0)
    m = (Matrix.Translation(center) @ Matrix.Rotation(rot_z, 4, "Z") @ Matrix.Rotation(tilt[0], 4, "X")
         @ Matrix.Rotation(tilt[1], 4, "Y") @ Matrix.Diagonal((*size, 1)))
    bmesh.ops.transform(b, matrix=m, verts=r["verts"])


def ring(b, sides, r, z, turn=0.0, jitter=0.0):
    pts = []
    for i in range(sides):
        a = math.radians(turn + i * 360 / sides)
        k = 1 + (rng.uniform(-jitter, jitter) if jitter else 0)
        pts.append(b.verts.new((math.cos(a) * r * k, math.sin(a) * r * k, z)))
    return pts


def bridge(b, a, c):
    n = len(a)
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((a[i], a[j], c[j], c[i]))


def cylinder(key, sides, segments, turn=0.0, close=True):
    """segments: [(z, r, dx, dy)] from the bottom up"""
    b = bm_for(key)
    loops = []
    for z, r, dx, dy in segments:
        lp = ring(b, sides, r, z, turn)
        for v in lp:
            v.co.x += dx
            v.co.y += dy
        loops.append(lp)
    for a, c in zip(loops, loops[1:]):
        bridge(b, a, c)
    if close:
        b.faces.new(loops[0][::-1])
        b.faces.new(loops[-1])
    return loops


# ------------------------------------------------------------------ the ground
FLAT = 40.0  # flat inside this radius
EDGE = 120.0


def height(x, y):
    d = math.hypot(x, y)
    if d <= FLAT:
        return 0.0
    t = min(1.0, (d - FLAT) / (EDGE - FLAT))
    hills = 0.5 + 0.5 * math.sin(x * 0.07 + 1.3) * math.cos(y * 0.06 - 0.4)
    return (t ** 1.6) * (6 + 10 * hills)


def road_y(x):
    return 6.0 * math.sin(x * 0.035 + 0.8) - 4.0


def ground():
    g = bm_for("Ground__Grass")
    step = 6.0
    n = int(EDGE * 2 / step)
    verts = {}
    for i in range(n + 1):
        for j in range(n + 1):
            x = -EDGE + i * step
            y = -EDGE + j * step
            if math.hypot(x, y) > EDGE + step * 1.5:
                continue
            jx = rng.uniform(-1.2, 1.2) if math.hypot(x, y) > FLAT + 3 else 0
            jy = rng.uniform(-1.2, 1.2) if math.hypot(x, y) > FLAT + 3 else 0
            verts[(i, j)] = g.verts.new((x + jx, y + jy, height(x + jx, y + jy) - 0.02))
    for i in range(n):
        for j in range(n):
            q = [verts.get(k) for k in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
            if all(q):
                # two triangles, faceted
                g.faces.new((q[0], q[1], q[2]))
                g.faces.new((q[0], q[2], q[3]))
    # the road: a strip a little above the grass, following a gentle curve west to east
    d = bm_for("Ground__Dirt")
    left, right = [], []
    x = -EDGE + 4
    while x <= EDGE - 4:
        y = road_y(x)
        w = 3.2 + 0.4 * math.sin(x * 0.2)
        z = 0.04 if abs(x) < FLAT else height(x, y) + 0.06
        left.append(d.verts.new((x, y - w, z)))
        right.append(d.verts.new((x, y + w, z)))
        x += 4.0
    for k in range(len(left) - 1):
        d.faces.new((left[k], left[k + 1], right[k + 1], right[k]))


# ------------------------------------------------------------------ trees and the rest
def canopy(key, center, size):
    """a leafy cluster: a big block with smaller ones sticking out, slightly turned"""
    cx, cy, cz = center
    box(key, (cx, cy, cz), size, rot_z=rng.uniform(-0.3, 0.3))
    for _ in range(4):
        s = [v * rng.uniform(0.45, 0.65) for v in size]
        off = (rng.uniform(-0.45, 0.45) * size[0], rng.uniform(-0.45, 0.45) * size[1], rng.uniform(-0.1, 0.45) * size[2])
        box(key, (cx + off[0], cy + off[1], cz + off[2]), s, rot_z=rng.uniform(-0.6, 0.6))


def tree_a():
    cylinder("TreeA__Bark", 6, [(-0.5, 1.0, 0, 0), (3, 0.75, 0, 0), (7, 0.6, 0.3, 0), (9, 0.45, 0.4, 0.1)])
    box("TreeA__Bark", (1.4, 0, 6.6), (2.6, 0.5, 0.5), rot_z=0.2, tilt=(0, -0.6))  # a branch
    canopy("TreeA__Red", (0.3, 0, 10.5), (7.5, 7, 5))
    canopy("TreeA__Orange", (1.8, -1.2, 8.4), (4.4, 4.2, 3.2))
    canopy("TreeA__Orange", (-1.8, 1.4, 12.6), (3.8, 3.6, 3.0))


def tree_b():
    cylinder("TreeB__Bark", 6, [(-0.5, 0.7, 0, 0), (3, 0.55, 0, 0)])
    z = 2.0
    for k, (r, h) in enumerate(((4.2, 4.0), (3.4, 3.6), (2.6, 3.2), (1.7, 2.8), (0.9, 2.4))):
        lo = ring(bm_for("TreeB__Pine"), 8, r, z, turn=22.5 + k * 11)
        hi = ring(bm_for("TreeB__Pine"), 8, r * 0.35, z + h, turn=22.5 + k * 11)
        b = bm_for("TreeB__Pine")
        bridge(b, lo, hi)
        b.faces.new(lo[::-1])
        b.faces.new(hi)
        z += h * 0.62


def tree_c():
    cylinder("TreeC__Bark", 6, [(-0.5, 0.55, 0, 0), (5, 0.42, -0.2, 0), (9.5, 0.3, 0.1, 0.1)])
    canopy("TreeC__Yellow", (0, 0, 10.2), (4.6, 4.4, 5.2))
    canopy("TreeC__Green", (0.6, 0.5, 12.6), (2.6, 2.4, 2.4))


def rock(key_prefix, scale):
    b = bm_for(key_prefix + "__Stone")
    loops = []
    for z, r in ((0.0, 1.0), (0.45, 1.05), (0.9, 0.8), (1.2, 0.35)):
        lp = ring(b, 7, r * scale, z * scale * 1.4 - 0.2, turn=rng.uniform(0, 40), jitter=0.18)
        loops.append(lp)
    for a, c in zip(loops, loops[1:]):
        bridge(b, a, c)
    b.faces.new(loops[0][::-1])
    b.faces.new(loops[-1])
    # moss on top
    box(key_prefix + "__Moss", (0.1 * scale, 0, 1.38 * scale - 0.2), (0.9 * scale, 0.8 * scale, 0.14), rot_z=0.4)


def bush():
    canopy("Bush__Green", (0, 0, 0.9), (2.6, 2.4, 1.8))
    box("Bush__Orange", (0.6, -0.5, 1.6), (0.9, 0.9, 0.8), rot_z=0.5)


def stump():
    cylinder("Stump__Bark", 7, [(-0.3, 1.0, 0, 0), (0.3, 0.85, 0, 0), (1.1, 0.8, 0, 0)])
    lp = ring(bm_for("Stump__Wood"), 7, 0.72, 1.12)
    bm_for("Stump__Wood").faces.new(lp)


def log():
    # lying along X, about 9 long; centre at the origin, resting on the ground
    b = bm_for("Log__Bark")
    loops = []
    for x, r in ((-4.6, 0.85), (-1.5, 0.9), (1.5, 0.82), (4.4, 0.75)):
        lp = []
        for i in range(7):
            a = math.radians(i * 360 / 7 + 10)
            lp.append(b.verts.new((x, math.cos(a) * r, 0.8 + math.sin(a) * r)))
        loops.append(lp)
    for a, c in zip(loops, loops[1:]):
        bridge(b, a, c)
    # the cut ends show pale wood
    w = bm_for("Log__Wood")
    for lp, flip in ((loops[0], True), (loops[-1], False)):
        vs = [w.verts.new(v.co + Vector((-0.02 if flip else 0.02, 0, 0))) for v in lp]
        w.faces.new(vs[::-1] if flip else vs)
    b.faces.new(loops[0][::-1])
    b.faces.new(loops[-1])
    # broken branch stubs and moss
    box("Log__Bark", (-1.0, 0.7, 1.7), (0.4, 0.4, 1.4), tilt=(0.5, 0))
    box("Log__Bark", (2.2, -0.6, 1.5), (0.35, 0.35, 1.1), tilt=(-0.6, 0.2))
    box("Log__Moss", (-2.8, 0, 1.62), (1.6, 1.0, 0.12), rot_z=0.1)


ground()
tree_a()
tree_b()
tree_c()
rock("Rock", 1.6)
rock("RockSmall", 0.9)
bush()
stump()
log()

col = bpy.context.scene.collection
objs = []
for key, b in meshes.items():
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    if key.startswith("Ground__"):
        # an open surface: recalc can pick either side; Roblox draws one side only, so up it is
        for f in b.faces:
            f.normal_update()
            if f.normal.z < 0:
                f.normal_flip()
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

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=str(HERE / "export" / "CombatField.glb"), use_selection=True, export_apply=True,
                          export_materials="NONE")
print("EXPORTED", sorted(o.name for o in objs))

# preview: the field with a ring of trees, as the game will lay it out
scene = bpy.context.scene
for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        pass
props = {}
for o in objs:
    props.setdefault(o.name.split("__")[0], []).append(o)
for o in bpy.data.objects:
    if o.name.startswith("ANCHOR"):
        o.hide_render = True


def place(prop, loc, rz=0.0, s=1.0):
    for o in props[prop]:
        c = o.copy()
        c.location = (loc[0], loc[1], loc[2])
        c.rotation_euler = (0, 0, rz)
        c.scale = (s, s, s)
        c.hide_render = False
        col.objects.link(c)


for prop in props:
    if prop != "Ground":
        for o in props[prop]:
            o.hide_render = True
pr = random.Random(3)
for k in range(46):
    a = k / 46 * math.tau + pr.uniform(-0.05, 0.05)
    d = pr.uniform(31, 40)
    x, y = math.cos(a) * d, math.sin(a) * d
    if abs(y - road_y(x)) < 5:
        continue
    place(pr.choice(["TreeA", "TreeA", "TreeB", "TreeC"]), (x, y, height(x, y)), pr.uniform(0, 6), pr.uniform(0.9, 1.25))
place("Log", (4, road_y(4), 0), 0.15)
place("Rock", (-10, 9, 0), 0.4)
place("RockSmall", (12, -12, 0), 1.0)
place("Bush", (-14, -8, 0), 0.0)
place("Stump", (9, 11, 0), 0.0)
w = bpy.data.worlds.new("W")
scene.world = w
w.use_nodes = True
next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs["Color"].default_value = (0.6, 0.55, 0.45, 1)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 4
sun.rotation_euler = (math.radians(50), 0, math.radians(35))
col.objects.link(sun)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
cam.data.lens = 24
col.objects.link(cam)
scene.camera = cam
scene.render.resolution_x, scene.render.resolution_y = 900, 600
for vn, loc, rot in (("over", (0, -52, 40), (52, 0, 0)), ("low", (-20, -30, 6), (84, 0, -30))):
    cam.location = loc
    cam.rotation_euler = [math.radians(a) for a in rot]
    scene.render.filepath = str(HERE / "out" / f"_field_{vn}.png")
    bpy.ops.render.render(write_still=True)
print("RENDERED")
