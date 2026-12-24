"""The road merchant's own pieces (Story/Travel, "mercador": an old pedlar whose cart broke on the
road). Built on the players' look code (an old bald man with a grey beard, in wine and leather),
plus what makes him a pedlar at a glance:

  Cap    a soft felt cap with a rolled brim, its top flopping over to his right
  Pack   a pedlar's frame on his back: a tall wooden frame, a canvas bundle tied with rope, a
         rolled blanket on top, a pot and a pan hanging at the sides; straps over the shoulders
  Pouch  a fat coin purse on his right hip

    blender -b --python merchant.py

Blocky and faceted like the rest of the game. Spaces (as art/npc/guide.py):
  Cap         head space: origin at the centre of the R6 head (1.2 cube), top at z = +0.6, face -Y
  Pack/Pouch  torso space: origin at the centre of the R6 torso (2 wide, 1 deep, 2 tall), face -Y
              (his back at y = +0.5), +X = his left
Meshes are named "<Piece>__<Mat>" (Mat: Felt, Cloth, Rope, Wood, Leather, Iron, Brass); the import
(import_merchant.luau) gives each its Roblox material and colour. Anchors ANCHOR_O/X/Y = the frame.
"""

import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
(HERE / "export").mkdir(exist_ok=True)
(HERE / "out").mkdir(exist_ok=True)

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)

PREVIEW = {"Felt": (0.35, 0.08, 0.08), "Cloth": (0.55, 0.48, 0.36), "Rope": (0.5, 0.4, 0.22),
           "Wood": (0.3, 0.18, 0.09), "Leather": (0.25, 0.13, 0.06), "Iron": (0.08, 0.08, 0.09),
           "Brass": (0.6, 0.45, 0.15)}
MATS = {}
for name, rgb in PREVIEW.items():
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*rgb, 1)
    MATS[name] = m

meshes = {}


def bm_for(key):
    if key not in meshes:
        meshes[key] = bmesh.new()
    return meshes[key]


def ring(b, sides, r, z, rx=1.0, ry=1.0, turn=22.5, off=(0, 0)):
    pts = []
    for i in range(sides):
        a = math.radians(turn + i * 360 / sides)
        pts.append(b.verts.new((off[0] + math.cos(a) * r * rx, off[1] + math.sin(a) * r * ry, z)))
    return pts


def bridge(b, a, c):
    n = len(a)
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((a[i], a[j], c[j], c[i]))


def cap(b, loop, up):
    b.faces.new(loop if up else loop[::-1])


def box(key, center, size, rot=(0, 0, 0)):
    b = bm_for(key)
    r = bmesh.ops.create_cube(b, size=1.0)
    verts = r["verts"]
    m = (Matrix.Translation(center) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y")
         @ Matrix.Rotation(rot[0], 4, "X") @ Matrix.Diagonal((*size, 1)))
    bmesh.ops.transform(b, matrix=m, verts=verts)


def rod(key, a, c, r, sides=6):
    """A faceted cylinder from a to c."""
    b = bm_for(key)
    a, c = Vector(a), Vector(c)
    d = c - a
    q = d.to_track_quat("Z", "Y")
    m = Matrix.Translation(a) @ q.to_matrix().to_4x4()
    l0 = ring(b, sides, r, 0, turn=0)
    l1 = ring(b, sides, r, d.length, turn=0)
    bridge(b, l0, l1)
    cap(b, l0, False)
    cap(b, l1, True)
    bmesh.ops.transform(b, matrix=m, verts=l0 + l1)


# ------------------------------------------------------------------ the cap
def felt_cap():
    felt = bm_for("Cap__Felt")
    S = 8
    # the rolled brim: a thick ring hugging the head just above the brows
    b0 = ring(felt, S, 0.64, 0.3)
    b1 = ring(felt, S, 0.71, 0.36)
    b2 = ring(felt, S, 0.71, 0.52)
    b3 = ring(felt, S, 0.64, 0.58)
    bridge(felt, b0, b1)
    bridge(felt, b1, b2)
    bridge(felt, b2, b3)
    inner = ring(felt, S, 0.6, 0.3)
    bridge(felt, inner, b0)
    # the crown: puffs up and leans, its top flopping over to his right (-X)
    c1 = ring(felt, S, 0.64, 0.72, off=(-0.04, 0))
    c2 = ring(felt, S, 0.56, 0.92, off=(-0.16, 0.02))
    c3 = ring(felt, S, 0.38, 1.02, off=(-0.4, 0.04))
    bridge(felt, b3, c1)
    bridge(felt, c1, c2)
    bridge(felt, c2, c3)
    tip = felt.verts.new((-0.8, 0.05, 0.78))  # the floppy end, hanging down at the side
    for i in range(S):
        felt.faces.new((c3[i], c3[(i + 1) % S], tip))
    cap(felt, inner, False)


# ------------------------------------------------------------------ the pack
def pack():
    # the frame: two uprights behind his back, from the hips to above the head, and cross bars
    for x in (-0.75, 0.75):
        rod("Pack__Wood", (x, 0.62, -1.0), (x, 0.66, 2.1), 0.07)
    for z in (-0.85, 0.4, 1.9):
        rod("Pack__Wood", (-0.82, 0.64, z), (0.82, 0.64, z), 0.06)
    # the canvas bundle tied to it, bulging out, with rope across
    box("Pack__Cloth", (0, 1.15, 0.35), (1.5, 0.95, 1.9))
    box("Pack__Cloth", (0, 1.25, 0.35), (1.3, 0.95, 1.6))  # the bulge
    for z in (-0.25, 0.95):
        box("Pack__Rope", (0, 1.16, z), (1.56, 1.0, 0.1))
    box("Pack__Rope", (0, 1.16, 0.35), (0.1, 1.0, 1.96))
    # a rolled blanket across the top
    rod("Pack__Felt", (-0.85, 1.0, 1.55), (0.85, 1.0, 1.55), 0.28, sides=8)
    for x in (-0.5, 0.5):
        rod("Pack__Rope", (x, 1.0, 1.25), (x, 1.0, 1.85), 0.3, sides=8)
    # a pot hanging on his left side, a pan on his right
    pot = bm_for("Pack__Iron")
    p0 = ring(pot, 8, 0.26, -0.2, off=(1.0, 1.0))
    p1 = ring(pot, 8, 0.3, 0.05, off=(1.0, 1.0))
    p2 = ring(pot, 8, 0.28, 0.28, off=(1.0, 1.0))
    bridge(pot, p0, p1)
    bridge(pot, p1, p2)
    cap(pot, p0, False)
    cap(pot, p2, True)
    rod("Pack__Iron", (1.0, 1.0, 0.28), (0.85, 0.8, 0.7), 0.025, sides=4)
    box("Pack__Iron", (-1.0, 1.0, 0.0), (0.06, 0.5, 0.5))  # the pan
    box("Pack__Iron", (-1.0, 1.0, 0.45), (0.05, 0.08, 0.5))  # its handle up
    # a little brass lantern swinging off the top bar
    box("Pack__Brass", (0.82, 0.75, 1.55), (0.22, 0.22, 0.3))
    # the straps: over the shoulders and down his chest
    for x in (-0.55, 0.55):
        box("Pack__Leather", (x, 0.0, 1.03), (0.24, 1.12, 0.08))  # over the shoulder
        box("Pack__Leather", (x, -0.53, 0.45), (0.24, 0.06, 1.2))  # down the chest
        box("Pack__Leather", (x, 0.53, 0.45), (0.24, 0.06, 1.2))  # down the back to the frame


# ------------------------------------------------------------------ the purse
def pouch():
    box("Pouch__Leather", (-0.72, -0.56, -0.72), (0.42, 0.34, 0.46))
    box("Pouch__Leather", (-0.72, -0.56, -0.44), (0.3, 0.26, 0.14))  # the gathered neck
    box("Pouch__Brass", (-0.72, -0.74, -0.7), (0.12, 0.04, 0.12))  # a clasp


felt_cap()
pack()
pouch()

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
bpy.ops.export_scene.gltf(filepath=str(HERE / "export" / "Merchant.glb"), use_selection=True, export_apply=True,
                          export_materials="NONE")
print("EXPORTED", [o.name for o in objs])

# preview: on an R6 body of blocks
scene = bpy.context.scene
for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        pass
skin = bpy.data.materials.new("Skin")
skin.use_nodes = True
next(n for n in skin.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.7, 0.55, 0.42, 1)
coat = bpy.data.materials.new("Coat")
coat.use_nodes = True
next(n for n in coat.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.3, 0.08, 0.1, 1)
for nm, size, loc, mat in (("Head", (1.2, 1.2, 1.2), (0, 0, 4.6), skin), ("Torso", (2, 1, 2), (0, 0, 3), coat),
                           ("LArm", (1, 1, 2), (1.5, 0, 3), coat), ("RArm", (1, 1, 2), (-1.5, 0, 3), coat),
                           ("LLeg", (1, 1, 2), (0.5, 0, 1), coat), ("RLeg", (1, 1, 2), (-0.5, 0, 1), coat)):
    bpy.ops.mesh.primitive_cube_add(location=loc)
    o = bpy.context.active_object
    o.name = nm
    o.scale = [s / 2 for s in size]
    o.data.materials.append(mat)
for o in objs:
    o.location = (0, 0, 4.6) if o.name.startswith("Cap__") else (0, 0, 3)
for o in bpy.data.objects:
    if o.name.startswith("ANCHOR"):
        o.hide_render = True
w = bpy.data.worlds.new("W")
scene.world = w
w.use_nodes = True
next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs["Color"].default_value = (0.5, 0.5, 0.5, 1)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 4
sun.rotation_euler = (math.radians(45), 0, math.radians(30))
col.objects.link(sun)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
col.objects.link(cam)
scene.camera = cam
scene.render.resolution_x, scene.render.resolution_y = 600, 700


def shot(path, loc, look):
    cam.location = loc
    d = Vector(look) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(HERE / "out" / path)
    bpy.ops.render.render(write_still=True)


shot("_merchant_front.png", (3, -11, 4.5), (0, 0, 3.2))
shot("_merchant_back.png", (-5, 10, 5.5), (0, 0.6, 3.2))
shot("_merchant_side.png", (11, 1, 4.5), (0, 0.4, 3.2))
print("RENDERED")
