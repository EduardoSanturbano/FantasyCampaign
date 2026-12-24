"""The Guide's own pieces (the one NPC who leads the party): a wide-brimmed traveller's hat with
a pinched crown, a leather band and a long feather, and a walking staff. Nobody else wears them,
so he reads apart from the players at a glance.

    blender -b --python guide.py

Blocky and faceted like the rest of the game (octagons, no smooth curves). Spaces:
  Hat    head space: origin at the centre of the R6 head (1.2 x 1.2 x 1.2), the head's top at
         z = +0.6, the face toward -Y. Tipped a little down over the eyes and to his left.
  Staff  right-arm space: origin at the centre of the R6 right arm (1 x 2 x 1), the hand at
         z = -1; held upright in the hand, its foot on the floor.
Meshes are named "<Piece>__<Mat>" (Mat: Felt, Band, Feather, Wood, Iron, Leather); the import
gives each its Roblox material and colour. Exported with the anchors ANCHOR_O/X/Y (the frame).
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

PREVIEW = {"Felt": (0.12, 0.08, 0.05), "Band": (0.05, 0.03, 0.02), "Feather": (0.55, 0.12, 0.05),
           "Wood": (0.25, 0.14, 0.07), "Iron": (0.06, 0.06, 0.07), "Leather": (0.18, 0.1, 0.05)}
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


def ring(b, sides, r, z, rx=1.0, ry=1.0, turn=22.5, dz=None):
    pts = []
    for i in range(sides):
        a = math.radians(turn + i * 360 / sides)
        p = Vector((math.cos(a) * r * rx, math.sin(a) * r * ry, z))
        if dz:
            p.z += dz(a)
        pts.append(b.verts.new(p))
    return pts


def bridge(b, a, c):
    n = len(a)
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((a[i], a[j], c[j], c[i]))


def cap(b, loop, up):
    b.faces.new(loop if up else loop[::-1])


# ------------------------------------------------------------------ the hat
def hat():
    felt = bm_for("Hat__Felt")
    band = bm_for("Hat__Band")
    feather = bm_for("Hat__Feather")
    before = {k: set(v.verts) for k, v in meshes.items()}
    S = 8
    # brim: a wide octagonal plate, thicker near the crown, its edge rolled up a touch at the sides
    def brim_lift(a):
        return 0.07 * abs(math.cos(a))  # the sides turn up
    top_in = ring(felt, S, 0.66, 0.62)
    top_out = ring(felt, S, 1.18, 0.6, dz=brim_lift)
    bot_out = ring(felt, S, 1.18, 0.55, dz=brim_lift)
    bot_in = ring(felt, S, 0.66, 0.53)
    bridge(felt, top_in, top_out)
    bridge(felt, top_out, bot_out)
    bridge(felt, bot_out, bot_in)
    bridge(felt, bot_in, top_in)
    # crown: tapering up from the brim, the top pinched front-to-back (a dent down the middle)
    base = ring(felt, S, 0.64, 0.6)
    mid = ring(felt, S, 0.58, 1.0)
    def pinch(a):
        return -0.12 * abs(math.sin(a)) ** 2  # the left and right sides of the top dip
    top = ring(felt, S, 0.48, 1.28, ry=0.92, dz=pinch)
    bridge(felt, base, mid)
    bridge(felt, mid, top)
    centre = felt.verts.new((0, 0, 1.16))  # the crease down the top
    for i in range(S):
        felt.faces.new((top[i], top[(i + 1) % S], centre))
    cap(felt, base, False)
    # band round the crown's foot
    b1 = ring(band, S, 0.655, 0.62)
    b2 = ring(band, S, 0.62, 0.8)
    bridge(band, b1, b2)
    # the feather: a long thin vane tucked in the band at his left side, sweeping back and up
    root = Vector((0.6, 0.1, 0.72))
    tip = Vector((0.95, 0.95, 1.55))
    n = 7
    along = (tip - root).normalized()
    across = along.cross(Vector((1, 0, 0))).normalized()
    thick = along.cross(across).normalized() * 0.02
    rows = []
    for k in range(n + 1):
        t = k / n
        p = root.lerp(tip, t) + Vector((0, 0, math.sin(math.pi * t) * 0.12))
        w = 0.13 * math.sin(math.pi * min(1.0, t * 1.15)) + 0.01
        rows.append([feather.verts.new(p + across * w + thick), feather.verts.new(p - across * w + thick),
                     feather.verts.new(p - across * w - thick), feather.verts.new(p + across * w - thick)])
    for k in range(n):
        a, c = rows[k], rows[k + 1]
        for i in range(4):
            j = (i + 1) % 4
            feather.faces.new((a[i], a[j], c[j], c[i]))
    feather.faces.new(rows[0][::-1])
    feather.faces.new(rows[-1])
    # tip the whole hat a little forward and to his left (rakish, worn by someone who knows the road)
    m = Matrix.Rotation(math.radians(-6), 4, "X") @ Matrix.Rotation(math.radians(5), 4, "Y")
    for k, b in meshes.items():
        new = [v for v in b.verts if v not in before.get(k, set())]
        bmesh.ops.transform(b, matrix=m, verts=new)


# ------------------------------------------------------------------ the staff
def staff():
    wood = bm_for("Staff__Wood")
    iron = bm_for("Staff__Iron")
    leather = bm_for("Staff__Leather")
    S = 6
    # from the floor (z = -3, the arm's centre is 3 above the feet... the hand at z = -1) up past
    # the head; it bends a little and thickens into a knot at the top
    pts = [(-3.0, 0.11, 0.0), (-1.5, 0.12, 0.03), (0.0, 0.12, 0.0), (1.6, 0.13, -0.04), (2.7, 0.16, 0.0)]
    loops = []
    for z, r, x in pts:
        loops.append(ring(wood, S, r, z, turn=0))
        for v in loops[-1]:
            v.co.x += x
    for a, c in zip(loops, loops[1:]):
        bridge(wood, a, c)
    cap(wood, loops[0], False)
    knot = ring(wood, S, 0.2, 2.95, turn=15)
    bridge(wood, loops[-1], knot)
    top = ring(wood, S, 0.12, 3.15, turn=30)
    bridge(wood, knot, top)
    cap(wood, top, True)
    # an iron ferrule at the foot and a ring below the knot
    for z0, z1, r in ((-3.02, -2.8, 0.135), (2.45, 2.58, 0.17)):
        a = ring(iron, S, r, z0, turn=0)
        c = ring(iron, S, r, z1, turn=0)
        bridge(iron, a, c)
        cap(iron, a, False)
        cap(iron, c, True)
    # a leather grip where the hand holds it
    a = ring(leather, S, 0.15, -1.35, turn=0)
    c = ring(leather, S, 0.15, -0.6, turn=0)
    bridge(leather, a, c)
    cap(leather, a, False)
    cap(leather, c, True)
    # built with its foot at z = -3 (the floor, 3 below the arm's centre): only move it a little in
    # front of the arm and lean it forward
    m = Matrix.Translation((0, -0.55, 0)) @ Matrix.Rotation(math.radians(-6), 4, "X")
    for b in (wood, iron, leather):
        bmesh.ops.transform(b, matrix=m, verts=b.verts)


hat()
staff()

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
bpy.ops.export_scene.gltf(filepath=str(HERE / "export" / "Guide.glb"), use_selection=True, export_apply=True,
                          export_materials="NONE")
print("EXPORTED", [o.name for o in objs])

# preview: the hat on a head-sized block, the staff beside an arm-sized block
scene = bpy.context.scene
for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        pass
skin = bpy.data.materials.new("Skin")
skin.diffuse_color = (0.8, 0.65, 0.5, 1)
skin.use_nodes = True
next(n for n in skin.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.8, 0.65, 0.5, 1)
for nm, size, loc in (("HeadBlock", (1.2, 1.2, 1.2), (0, 0, 0)), ("ArmBlock", (1, 1, 2), (0, 0, 0)), ("Torso", (2, 1, 2), (-1.5, 0, -1.6))):
    bpy.ops.mesh.primitive_cube_add(location=loc)
    o = bpy.context.active_object
    o.name = nm
    o.scale = [s / 2 for s in size]
    o.data.materials.append(skin)
# lay out: head at (0,0,4.6) world, staff with the arm at (1.5,0,3)
for o in bpy.data.objects:
    if o.name.startswith("Hat__") or o.name == "HeadBlock":
        o.location = (0, 0, 4.6)
    elif o.name.startswith("Staff__") or o.name == "ArmBlock":
        o.location = (1.5, 0, 3)
    elif o.name == "Torso":
        o.location = (0, 0, 3)
        o.scale = (1, 0.5, 1)
    elif o.name.startswith("ANCHOR"):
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
for vn, loc, rot in (("front", (0.8, -9, 4), (88, 0, 5)), ("side", (9, 0.5, 4), (88, 0, 90)), ("q", (6, -6, 6.5), (70, 0, 45))):
    cam.location = loc
    cam.rotation_euler = [math.radians(a) for a in rot]
    scene.render.filepath = str(HERE / "out" / f"_guide_{vn}.png")
    bpy.ops.render.render(write_still=True)
print("RENDERED")
