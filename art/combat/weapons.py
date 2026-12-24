"""Every weapon in the game: the party's kit (until equipment exists, everyone carries the same:
an arming sword, the Runic Blade Hilda forges in Chapter 2, throwing knives at the belt and one
alone for the throw), the five classes' weapons (docs/DESIGN.md: the class is the weapon) - a
dagger (Ladino), the sword, an axe (Guerreiro), a bow (Patrulheiro), a staff (Mago) and a mace
(Clerigo) - and the dwarves' war hammer (the taken miners, Councillor Thrain). The grey hoods' own
sword and bow are in art/npc/bandits.py.

    blender -b --python weapons.py

Blocky and faceted like the rest of the game. Spaces (as in art/npc/bandits.py):
  Espada, Runica, Adaga, Machado, Maca, Martelo, Cajado
                   right-arm space: origin at the centre of the R6 arm (1 x 1 x 2), the fist at
                   z = -1; held like a tool, pointing forward (-Y)
  Arco             left-arm space: upright in the fist, the belly toward the front
  Faca             torso space: two knives in a sheath on the right hip
  FacaVoo          the knife alone, centred, pointing forward (-Y): the thrown one
Meshes are named "<Piece>__<Mat>" (Mat: Steel, Dark, Leather, Brass, Rune, Wood, Crystal, Gold).
Exported with the
anchors ANCHOR_O/X/Y.
"""

import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix

HERE = Path(__file__).resolve().parent
(HERE / "export").mkdir(exist_ok=True)
(HERE / "out").mkdir(exist_ok=True)

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)

PREVIEW = {"Steel": (0.6, 0.6, 0.62), "Dark": (0.08, 0.08, 0.09), "Leather": (0.2, 0.1, 0.05),
           "Brass": (0.55, 0.4, 0.15), "Rune": (1.0, 0.4, 0.08), "Wood": (0.3, 0.18, 0.09),
           "Crystal": (0.35, 0.65, 1.0), "Gold": (0.75, 0.6, 0.2)}
MATS = {}
for name, rgb in PREVIEW.items():
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    MATS[name] = m

meshes = {}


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


def prism(key, pts, z0, z1, xform=None):
    """a slab from an outline (x, y) between two heights"""
    b = bm_for(key)
    lo = [b.verts.new((x, y, z0)) for x, y in pts]
    hi = [b.verts.new((x, y, z1)) for x, y in pts]
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((lo[i], lo[j], hi[j], hi[i]))
    b.faces.new(lo[::-1])
    b.faces.new(hi)
    if xform is not None:
        bmesh.ops.transform(b, matrix=xform, verts=lo + hi)


def sword(piece, blade_mat, width, length, runes):
    z = -1.0  # the fist
    box(f"{piece}__Leather", (0, 0, z), (0.22, 0.66, 0.22))  # grip through the fist
    box(f"{piece}__Brass", (0, 0.42, z), (0.3, 0.2, 0.3))  # pommel
    box(f"{piece}__Brass", (0, -0.4, z), (1.1, 0.16, 0.2))  # crossguard
    box(f"{piece}__Brass", (0.6, -0.36, z), (0.18, 0.24, 0.24))
    box(f"{piece}__Brass", (-0.6, -0.36, z), (0.18, 0.24, 0.24))
    w = width / 2
    tip = -0.48 - length
    prism(f"{piece}__{blade_mat}", [(-w, -0.48), (w, -0.48), (w * 0.85, tip + 0.5), (0.0, tip), (-w * 0.85, tip + 0.5)], z - 0.06, z + 0.06)
    if runes:
        # glowing runes down the blade's middle, on both faces
        for k in range(5):
            y = -0.9 - k * (length - 0.9) / 5
            for side in (-1, 1):
                box(f"{piece}__Rune", (0, y, z + side * 0.065), (0.14, 0.32, 0.02), rot=(0, 0, math.radians(25 if k % 2 else -25)))
    else:
        box(f"{piece}__Dark", (0, -0.48 - length * 0.45, z), (0.06, length * 0.7, 0.13))  # the fuller


def knife(key_prefix, xform):
    """a small throwing knife along -Y, centred, its grip at +Y"""
    def add(mat, center, size, rot=(0.0, 0.0, 0.0)):
        b = bm_for(f"{key_prefix}__{mat}")
        r = bmesh.ops.create_cube(b, size=1.0)
        m = xform @ (Matrix.Translation(center) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Diagonal((*size, 1)))
        bmesh.ops.transform(b, matrix=m, verts=r["verts"])
    add("Leather", (0, 0.35, 0), (0.12, 0.5, 0.12))
    add("Brass", (0, 0.08, 0), (0.32, 0.06, 0.1))
    prism(f"{key_prefix}__Steel", [(-0.09, 0.05), (0.09, 0.05), (0.07, -0.5), (0.0, -0.72), (-0.07, -0.5)], -0.03, 0.03, xform)


def haft(piece, length, radius=0.11):
    """a wooden handle through the fist (z = -1), forward along -Y, a little behind it too"""
    box(f"{piece}__Wood", (0, -(length / 2) + 0.55, -1.0), (radius * 2, length, radius * 2))
    box(f"{piece}__Leather", (0, 0, -1.0), (radius * 2 + 0.06, 0.6, radius * 2 + 0.06))  # the grip wrap


def axe():
    # a long haft and a broad single blade at its end, its edge toward the top
    haft("Machado", 3.0)
    tip = -2.35
    prism("Machado__Steel", [(-0.55, -0.05), (0.55, -0.05), (0.75, 0.9), (0.0, 1.05), (-0.75, 0.9)], -0.07, 0.07,
          Matrix.Translation((0, tip, -1.0)) @ Matrix.Rotation(math.radians(90), 4, "Y") @ Matrix.Rotation(math.radians(90), 4, "Z"))
    box("Machado__Dark", (0, tip, -1.0), (0.3, 0.5, 0.36))  # the socket
    box("Machado__Steel", (0, tip, -1.45), (0.14, 0.3, 0.5))  # the back spike


def mace():
    # a short haft and a flanged iron head
    haft("Maca", 2.2)
    tip = -1.5
    box("Maca__Dark", (0, tip, -1.0), (0.5, 0.6, 0.5))
    for k in range(4):
        a = k * math.pi / 2
        box("Maca__Steel", (math.cos(a) * 0.32, tip, -1.0 + math.sin(a) * 0.32), (0.12 + abs(math.cos(a)) * 0.2, 0.55, 0.12 + abs(math.sin(a)) * 0.2))
    box("Maca__Gold", (0, tip - 0.4, -1.0), (0.18, 0.25, 0.18))  # the knob at the end


def hammer():
    # the dwarves' war hammer: a haft and a heavy block head across it
    haft("Martelo", 2.6, 0.12)
    tip = -1.85
    box("Martelo__Dark", (0, tip, -1.0), (0.62, 0.62, 1.3))
    box("Martelo__Steel", (0, tip, -0.25), (0.7, 0.7, 0.22))  # the striking faces
    box("Martelo__Steel", (0, tip, -1.75), (0.7, 0.7, 0.22))
    box("Martelo__Brass", (0, tip, -1.0), (0.66, 0.66, 0.2))  # a band


def staff():
    # the mage's staff: a long knotted shaft with a crystal held in a fork at its tip
    box("Cajado__Wood", (0, -1.35, -1.0), (0.18, 4.0, 0.18))
    box("Cajado__Leather", (0, 0, -1.0), (0.26, 0.6, 0.26))
    for side in (-1, 1):
        box("Cajado__Wood", (side * 0.18, -3.5, -1.0), (0.1, 0.6, 0.1), rot=(0, 0, math.radians(side * -20)))
    box("Cajado__Crystal", (0, -3.75, -1.0), (0.3, 0.55, 0.3), rot=(0, math.radians(45), 0))


def bow():
    # the party's bow (left-arm space): a recurve, upright in the fist, the string behind
    z0 = -1.0
    segs = []
    n = 10
    for k in range(n + 1):
        t = k / n * 2 - 1  # -1 bottom .. 1 top
        z = z0 + t * 2.1
        y = -0.5 * (1 - t * t) + 0.05 + (0.18 * abs(t) ** 6)  # the tips curl back a little
        segs.append((z, y))
    for (za, ya), (zb, yb) in zip(segs, segs[1:]):
        mid = (0, (ya + yb) / 2, (za + zb) / 2)
        length = math.hypot(zb - za, yb - ya)
        ang = math.atan2(yb - ya, zb - za)
        box("Arco__Wood", mid, (0.15, 0.15, length + 0.05), rot=(-ang, 0, 0))
    box("Arco__Leather", (0, -0.47, z0), (0.22, 0.22, 0.55))
    for z, y in (segs[0], segs[-1]):
        box("Arco__Brass", (0, y, z), (0.2, 0.2, 0.2))
    box("Arco__Dark", (0, segs[0][1] + 0.02, z0), (0.03, 0.03, 4.15))  # the string


sword("Espada", "Steel", 0.32, 2.4, False)
sword("Adaga", "Steel", 0.24, 1.05, False)
axe()
mace()
hammer()
staff()
bow()
sword("Runica", "Steel", 0.44, 2.8, True)
# two knives in a sheath on the right hip (torso space: right = -X in Blender like the guide/bandits)
box("Faca__Leather", (-0.85, -0.4, -0.75), (0.3, 0.25, 0.75))
for i, dx in enumerate((-0.05, 0.08)):
    knife("Faca", Matrix.Translation((-0.85 + dx, -0.4, -0.2 + i * 0.06)) @ Matrix.Rotation(math.radians(90), 4, "X"))
knife("FacaVoo", Matrix.Identity(4))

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
bpy.ops.export_scene.gltf(filepath=str(HERE / "export" / "Weapons.glb"), use_selection=True, export_apply=True,
                          export_materials="NONE")
print("EXPORTED", sorted(o.name for o in objs))

# preview: the three side by side on blocky bodies
scene = bpy.context.scene
for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        pass
skin = bpy.data.materials.new("Skin")
skin.use_nodes = True
next(n for n in skin.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.6, 0.45, 0.33, 1)
for o in bpy.data.objects:
    if o.name.startswith("ANCHOR"):
        o.hide_render = True
for x, piece in ((-24, "Espada"), (-18, "Runica"), (-12, "Adaga"), (-6, "Machado"), (0, "Maca"), (6, "Martelo"), (12, "Cajado"), (18, "Arco")):
    bpy.ops.mesh.primitive_cube_add(location=(x, 0, 3))
    arm = bpy.context.active_object
    arm.scale = (0.5, 0.5, 1)
    arm.data.materials.append(skin)
    for o in objs:
        if o.name.startswith(piece + "__"):
            o.location = (x, 0, 3)
            o.rotation_euler = (0, 0, math.radians(-90))  # blades sideways, to read in the picture
bpy.ops.mesh.primitive_cube_add(location=(24, 0, 3))
torso = bpy.context.active_object
torso.scale = (1, 0.5, 1)
torso.data.materials.append(skin)
for o in objs:
    if o.name.startswith("Faca__"):
        o.location = (24, 0, 3)
    if o.name.startswith("FacaVoo__"):
        o.location = (28, 0, 3)
        o.scale = (2, 2, 2)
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
scene.render.resolution_x, scene.render.resolution_y = 1400, 600
cam.location = (0, -50, 12)
cam.rotation_euler = (math.radians(80), 0, 0)
scene.render.filepath = str(HERE / "out" / "_weapons.png")
bpy.ops.render.render(write_still=True)
print("RENDERED")
