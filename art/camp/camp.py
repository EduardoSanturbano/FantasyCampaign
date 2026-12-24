"""The night camp (the travel board's nights, server/Camp): a clearing in the woods with an old
log cabin, a fire pit, logs to sit on round it, a woodpile, a small tent and a lantern.

    blender -b --python camp.py

Blocky and faceted like the rest of the game. Each piece is modelled at its own origin (its foot,
the front toward -Y); the game places them. 1 unit = 1 stud. Meshes are named "<Prop>__<Mat>"
(Mat: Log, Dark, Plank, Stone, Roof, Cloth, Ember, Iron, Glass); exported with ANCHOR_O/X/Y.

  Cabin     a small log cabin: walls of stacked logs with crossed corners, a plank door toward
            -Y, a shuttered window, a steep plank roof and a stone chimney
  FirePit   a ring of stones, crossed logs and embers (the fire itself is added in the game)
  LogSeat   a split log to sit on, about 4 long
  Woodpile  stacked split logs
  Tent      a small A-frame canvas tent, its opening toward -Y
  Lantern   a lantern on a post
"""

import math
import random
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix

HERE = Path(__file__).resolve().parent
(HERE / "export").mkdir(exist_ok=True)
(HERE / "out").mkdir(exist_ok=True)

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)

PREVIEW = {"Log": (0.32, 0.2, 0.11), "Dark": (0.14, 0.09, 0.05), "Plank": (0.42, 0.28, 0.15),
           "Stone": (0.38, 0.37, 0.35), "Roof": (0.22, 0.15, 0.1), "Cloth": (0.65, 0.58, 0.44),
           "Ember": (1.0, 0.35, 0.05), "Iron": (0.1, 0.1, 0.11), "Glass": (1.0, 0.8, 0.4)}
MATS = {}
for name, rgb in PREVIEW.items():
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*rgb, 1)
    MATS[name] = m

meshes = {}
rng = random.Random(4)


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


def log(key, a, b, radius, sides=6):
    """a faceted log from point a to point b"""
    import mathutils
    a, b = mathutils.Vector(a), mathutils.Vector(b)
    axis = b - a
    length = axis.length
    bm = bm_for(key)
    r = bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=radius, radius2=radius, depth=length)
    rot = axis.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ rot @ Matrix.Rotation(rng.uniform(0, 1), 4, "Z"), verts=r["verts"])


# ------------------------------------------------------------------ the cabin (8 x 7, walls 5 high)
def cabin():
    W, D, H = 8.0, 7.0, 5.0
    k = 0
    z = 0.35
    while z < H:
        # the long walls run along X, the short ones along Y; they cross past the corners
        for y in (-D / 2, D / 2):
            if y < 0 and abs(z - 1.6) < 1.7 and k % 1 == 0:
                # the front wall leaves a gap for the door (x from -0.9 to 0.9)
                log("Cabin__Log", (-W / 2 - 0.5, y, z), (-0.95, y, z), 0.36)
                log("Cabin__Log", (0.95, y, z), (W / 2 + 0.5, y, z), 0.36)
            else:
                log("Cabin__Log", (-W / 2 - 0.5, y, z), (W / 2 + 0.5, y, z), 0.36)
        for x in (-W / 2, W / 2):
            if x > 0 and 1.8 < z < 3.6:
                # a window in the right wall
                log("Cabin__Log", (x, -D / 2 - 0.5, z + 0.35), (x, -0.9, z + 0.35), 0.36)
                log("Cabin__Log", (x, 0.9, z + 0.35), (x, D / 2 + 0.5, z + 0.35), 0.36)
            else:
                log("Cabin__Log", (x, -D / 2 - 0.5, z + 0.35), (x, D / 2 + 0.5, z + 0.35), 0.36)
        z += 0.7
        k += 1
    box("Cabin__Dark", (0, 0, 0.1), (W, D, 0.2))  # the floor
    # the door: planks and a dark frame
    for i in range(4):
        box("Cabin__Plank", (-0.66 + i * 0.44, -D / 2, 1.6), (0.4, 0.12, 3.2))
    box("Cabin__Dark", (0, -D / 2 - 0.05, 3.3), (2.1, 0.2, 0.25))
    # the window's shutters
    box("Cabin__Plank", (W / 2 + 0.1, -0.5, 2.7), (0.12, 0.8, 1.4), rot=(0, 0, math.radians(30)))
    box("Cabin__Plank", (W / 2 + 0.1, 0.5, 2.7), (0.12, 0.8, 1.4), rot=(0, 0, math.radians(-30)))
    box("Cabin__Glass", (W / 2, 0, 2.7), (0.05, 1.6, 1.2))
    # the roof: two plank slopes along X, the gable ends filled with planks
    pitch = math.radians(38)
    half = D / 2 + 0.8
    slope = half / math.cos(pitch)
    rise = half * math.tan(pitch)
    for side in (-1, 1):
        box("Cabin__Roof", (0, side * half / 2, H + rise / 2 + 0.1), (W + 1.6, slope, 0.3), rot=(-side * pitch, 0, 0))
    for x in (-W / 2, W / 2):
        for i in range(5):
            t = (i + 0.5) / 5
            box("Cabin__Plank", (x, 0, H + rise * t * 0.9), (0.15, D * (1 - t), rise / 5))
    # the stone chimney on the left side
    for i in range(9):
        box("Cabin__Stone", (-W / 2 - 0.6, 1.4, 0.6 + i * 0.9), (1.4 + (0.2 if i < 3 else 0), 1.4, 0.95), rot=(0, 0, rng.uniform(-0.05, 0.05)))


def fire_pit():
    for i in range(10):
        a = i / 10 * math.tau
        box("FirePit__Stone", (math.cos(a) * 1.5, math.sin(a) * 1.5, 0.25), (0.7, 0.6, 0.5), rot=(0, 0, a + rng.uniform(-0.3, 0.3)))
    for i in range(4):
        a = i / 4 * math.pi + 0.3
        log("FirePit__Dark", (math.cos(a) * 1.1, math.sin(a) * 1.1, 0.25), (-math.cos(a) * 0.3, -math.sin(a) * 0.3, 0.9), 0.17, 5)
    box("FirePit__Ember", (0, 0, 0.12), (1.6, 1.6, 0.2), rot=(0, 0, 0.4))


def log_seat():
    log("LogSeat__Log", (-2, 0, 0.55), (2, 0, 0.55), 0.55, 7)
    box("LogSeat__Plank", (0, 0, 1.05), (3.8, 0.75, 0.12))  # the flat split top


def woodpile():
    for row in range(3):
        for i in range(5 - row):
            x = -1.2 + i * 0.6 + row * 0.3
            log("Woodpile__Log", (x, -0.9, 0.28 + row * 0.5), (x, 0.9, 0.28 + row * 0.5), 0.26, 5)


def tent():
    pitch = math.radians(55)
    length = 4.0
    side = 2.2 / math.cos(pitch) * 1.0
    for s in (-1, 1):
        box("Tent__Cloth", (s * 0.6, 0, 1.1), (0.12, length, 2.5), rot=(0, -s * math.radians(28), 0))
    log("Tent__Dark", (0, -length / 2 - 0.2, 2.2), (0, length / 2 + 0.2, 2.2), 0.1, 5)
    for y in (-length / 2 - 0.2, length / 2 + 0.2):
        log("Tent__Dark", (0, y, 0), (0, y, 2.25), 0.08, 5)


def lantern():
    log("Lantern__Dark", (0, 0, 0), (0, 0, 3.2), 0.12, 6)
    box("Lantern__Dark", (0.45, 0, 3.15), (0.9, 0.1, 0.1))
    box("Lantern__Iron", (0.85, 0, 2.75), (0.4, 0.4, 0.08))
    box("Lantern__Glass", (0.85, 0, 2.5), (0.32, 0.32, 0.45))
    box("Lantern__Iron", (0.85, 0, 2.25), (0.4, 0.4, 0.08))


cabin()
fire_pit()
log_seat()
woodpile()
tent()
lantern()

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

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=str(HERE / "export" / "Camp.glb"), use_selection=True, export_apply=True,
                          export_materials="NONE")
print("EXPORTED", sorted(o.name for o in objs))

# preview: laid out as the game will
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
where = {"Cabin": ((0, 10, 0), 0), "FirePit": ((0, 0, 0), 0), "LogSeat": ((0, -3.6, 0), 0), "Woodpile": ((6, 9, 0), 0.3),
         "Tent": ((-7, 3, 0), 0.6), "Lantern": ((4, 6, 0), 0)}
for o in objs:
    prop = o.name.split("__")[0]
    loc, rz = where[prop]
    o.location = loc
    o.rotation_euler = (0, 0, rz)
bpy.ops.mesh.primitive_plane_add(size=60)
ground = bpy.context.active_object
gm = bpy.data.materials.new("Ground")
gm.use_nodes = True
next(n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.15, 0.2, 0.08, 1)
ground.data.materials.append(gm)
w = bpy.data.worlds.new("W")
scene.world = w
w.use_nodes = True
next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs["Color"].default_value = (0.5, 0.5, 0.5, 1)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 4
sun.rotation_euler = (math.radians(50), 0, math.radians(30))
col.objects.link(sun)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
cam.data.lens = 24
col.objects.link(cam)
scene.camera = cam
scene.render.resolution_x, scene.render.resolution_y = 900, 600
cam.location = (8, -16, 9)
cam.rotation_euler = (math.radians(68), 0, math.radians(28))
scene.render.filepath = str(HERE / "out" / "_camp.png")
bpy.ops.render.render(write_still=True)
print("RENDERED")
