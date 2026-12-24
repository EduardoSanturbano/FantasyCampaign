"""Hair decorations (feminine): a ribbon BOW, a BARRETTE clip and a pair of crossed hair PINS,
plus where each one sits on every feminine hair of the game.

    blender -b --python hair_decor.py -- <catalog mesh dir> [render]

- Builds the three pieces (blocky, faceted, no round parts, like the outfits) in their own frame:
  Roblox axes, contact point at the origin, the front facing -Z, up +Y.
- Loads each feminine catalog hair (decompressed Roblox .mesh files, downloaded from the asset's
  MeshId) with the same fit the game applies, and finds the anchor of each slot by casting a ray at
  the hair from outside: the outermost hit, facing along the hair surface's normal.
  Slots: "side" (the barrette: character's left, above the ear) and "back" (bow and pins: back of
  the head, or the knot/bun when the hair has one).
- Prints the anchors as Luau (pasted into CharacterOptions.HairDecorAnchors) and exports
  export/<Decor>.glb for each piece; with "render", a check sheet per hair into out/.
Blender is only the workbench here: every position is computed in Roblox head space (origin at the
head's centre, +Y up, -Z front, +X the character's right) and mapped to Blender (x -> -x, y <-> z,
z -> y) only to build, render and export.
"""

import math
import re
import struct
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

args = sys.argv[sys.argv.index("--") + 1:]
MESH_DIR = Path(args[0])
RENDER = len(args) > 1 and args[1] == "render"
HERE = Path(__file__).resolve().parent
(HERE / "export").mkdir(exist_ok=True)
(HERE / "out").mkdir(exist_ok=True)


def to_b(v):  # Roblox head space -> Blender (head centre at the Blender origin)
    return Vector((-v.x, v.z, v.y))


def to_r(v):
    return Vector((-v.x, v.z, v.y))


# ------------------------------------------------------------------ catalog hairs (Roblox .mesh)
def load_mesh(path):
    d = path.read_bytes()
    if d.startswith(b"version 1"):
        t = d.decode("latin1").split("\n", 2)
        nums = [list(map(float, x.split(","))) for x in re.findall(r"\[([^\]]*)\]", t[2])]
        k = 0.5 if d.startswith(b"version 1.00") else 1.0
        vs = [Vector(nums[i]) * k for i in range(0, len(nums), 3)]
        return vs, [(i, i + 1, i + 2) for i in range(0, len(vs), 3)]
    nl = d.index(b"\n") + 1
    hs, vsz, fsz, nv, nf = struct.unpack_from("<HBBII", d, nl)
    o = nl + hs
    vs = [Vector(struct.unpack_from("<3f", d, o + i * vsz)) for i in range(nv)]
    o += nv * vsz
    return vs, [struct.unpack_from("<3I", d, o + i * 12) for i in range(nf)]


# id: (mesh file, SpecialMesh scale, HairAttachment position, attachment pitch deg, fit)
# fit = (offset, scale, depth, tilt) exactly as CharacterOptions.Hair
HAIRS = {
    "Headband": ("Headband", (1, 1, 1), (0, 0.999476, -0.0102213), -5.71, None),
    "BlondStraight": ("BlondStraight", (0.5, 0.5, 0.5), (0, 0.9, -0.0202722), 0, None),
    "Auburn": ("Auburn", (1, 1, 1), (0, 0.9, -0.000272), 0, None),
    "RedLong": ("RedLong", (1, 1, 1), (0.00837624, 0.928573, -0.184735), 0, None),
    "Ponytail": ("Ponytail", (0.5, 0.5, 0.5), (0, 0.73, -0.0402722), 0, None),
    "BraidBack": ("BraidBack", (1, 1, 1), (0, 1.18, -0.280272), 0, ((0, -0.1, 0.06), 0.95, 0.9, -12)),
    "MessyBun": ("MessyBun", (1.1, 1, 1), (0, 0.225, -0.325272), 0, None),
}


def place_hair(spec):
    fn, msc, att, pitch, fit = spec
    vs, fs = load_mesh(MESH_DIR / f"{fn}.mesh")
    off, k, depth, tilt = fit if fit else ((0, 0, 0), 1.0, 1.0, 0.0)
    a = Vector(att) * k - Vector(off)
    # attachment frame = translate(a) * rot(tilt) * rot(pitch); handle = HairAttachment * att^-1
    R = Matrix.Rotation(math.radians(tilt), 3, "X") @ Matrix.Rotation(math.radians(pitch), 3, "X")
    sc = Vector((msc[0] * k, msc[1] * k, msc[2] * k * depth))
    pts = [Vector((0, 0.6, 0)) + R.transposed() @ (Vector((v.x * sc.x, v.y * sc.y, v.z * sc.z)) - a) for v in vs]
    return pts, fs


# ------------------------------------------------------------------ the decorations (Roblox frame)
def prism(bm, outline, depth, z0=0.0, pinch=0.0):
    """Extrudes a closed outline (x, y) toward -Z from z0 by depth. pinch pushes the middle of the
    front face forward (a folded ribbon reads as a ridge, not a flat plate)."""
    back = [bm.verts.new((x, y, z0)) for x, y in outline]
    front = [bm.verts.new((x, y, z0 - depth)) for x, y in outline]
    n = len(outline)
    bm.faces.new(back[::-1])
    bm.faces.new(front)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((back[i], back[j], front[j], front[i]))
    if pinch:
        c = sum((v.co for v in front), Vector()) / n
        mid = bm.verts.new((c.x, c.y, z0 - depth - pinch))
        f = [f for f in front[0].link_faces if len(f.verts) == n and all(v in front for v in f.verts)][0]
        bmesh.ops.delete(bm, geom=[f], context="FACES_ONLY")
        for i in range(n):
            bm.faces.new((front[i], front[(i + 1) % n], mid))
    return back + front


def box(bm, size, center, rot=None):
    m = Matrix.Translation(center) @ (rot.to_4x4() if rot else Matrix())
    geom = bmesh.ops.create_cube(bm, size=1.0)["verts"]
    for v in geom:
        v.co = m @ Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    return geom


def make_bow(bm):
    # two folded wings from the knot (narrow at the knot, wide and pinched at the far end)
    for s in (-1, 1):
        wing = [(0.03 * s, -0.04), (0.23 * s, -0.11), (0.27 * s, 0.0), (0.23 * s, 0.11), (0.03 * s, 0.04)]
        prism(bm, wing, 0.05, z0=-0.01, pinch=0.025)
    # the knot in the middle, standing a little proud
    box(bm, (0.085, 0.1, 0.07), Vector((0, 0, -0.045)))
    # two tails hanging down and out with V-cut ends
    for s in (-1, 1):
        tail = [(0.015 * s, -0.03), (0.07 * s, -0.04), (0.14 * s, -0.24), (0.1 * s, -0.21), (0.075 * s, -0.25)]
        prism(bm, tail, 0.022, z0=-0.015)


def make_barrette(bm):
    # an elongated hexagon bar with a raised diamond in the middle and a clasp tab at one end
    bar = [(-0.19, 0.0), (-0.15, -0.045), (0.15, -0.045), (0.19, 0.0), (0.15, 0.045), (-0.15, 0.045)]
    prism(bm, bar, 0.035, z0=-0.005, pinch=0.012)
    prism(bm, [(-0.065, 0), (0, -0.055), (0.065, 0), (0, 0.055)], 0.03, z0=-0.03, pinch=0.015)
    box(bm, (0.05, 0.07, 0.03), Vector((0.2, 0, -0.02)))


def make_pins(bm):
    # two square sticks crossed in an X, half buried in the hair, a small block cap on each
    for s in (-1, 1):
        r = Matrix.Rotation(math.radians(28 * s), 3, "Z") @ Matrix.Rotation(math.radians(-12), 3, "X")
        box(bm, (0.035, 0.6, 0.035), r @ Vector((0, 0.05, 0)) + Vector((0, 0, -0.03)), r)
        box(bm, (0.065, 0.065, 0.065), r @ Vector((0, 0.36, 0)) + Vector((0, 0, -0.03)), r)


DECORS = {"Bow": (make_bow, "back"), "Barrette": (make_barrette, "side"), "Pins": (make_pins, "back")}
SIZE = {"Bow": 1.25, "Barrette": 1.3, "Pins": 1.15}  # they read as specks at game distance otherwise


def decor_object(name, builder, frame, col, mat):
    """frame: 4x4 in Roblox head space (origin on the hair, -Z out of the hair)."""
    bm = bmesh.new()
    builder(bm)
    k = SIZE[name.split("_")[-1]]
    for v in bm.verts:
        v.co *= k
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for v in bm.verts:
        v.co = to_b(frame @ v.co)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    me.materials.append(mat)
    col.objects.link(ob)
    return ob


# ------------------------------------------------------------------ anchors
# Ray directions FROM the head centre (Roblox head space) for each hair and slot. The ray starts
# far out along the direction and comes back in: the first hit is the hair's outer surface.
SIDE = Vector((-0.92, 0.36, -0.12))   # the character's left, above the ear
BACK = Vector((0, 0.2, 1))
SLOTS = {
    "Headband": {"side": SIDE, "back": BACK},
    "BlondStraight": {"side": SIDE, "back": BACK},
    "Auburn": {"side": SIDE, "back": BACK},
    "RedLong": {"side": SIDE, "back": Vector((0, 0.05, 1))},
    # the side ponytail is tied on the character's right: bow and pins go on the tie
    "Ponytail": {"side": SIDE, "back": Vector((1, 0.05, 0.45)), "back_aim": Vector((0.5, -0.28, 0.2))},
    # the braid starts at the nape: bow at the top of the braid
    "BraidBack": {"side": Vector((-0.9, 0.62, 0.05)), "back": Vector((0, -0.45, 1)), "back_aim": Vector((0, -0.45, 0.62))},
    # the bun sits high at the back: bow under it, pins through it
    "MessyBun": {"side": SIDE, "back": Vector((0, 0.42, 1)), "back_aim": Vector((0, 0.5, 0.75))},
}
ROLL = {"side": 70.0, "back": 0.0}  # the barrette lies along the hair's fall, slanted back


def anchor(tree, direction, aim=None, roll=0.0):
    d = direction.normalized()
    target = aim if aim is not None else Vector()
    origin = target + d * 3.0
    hit = tree.ray_cast(to_b(origin), to_b(target - origin).normalized(), 6.0)
    if hit[0] is None:
        return None
    p, n = to_r(hit[0]), to_r(hit[1]).normalized()
    if n.dot(d) < 0:
        n = -n
    # frame: -Z = out of the hair (along the normal), +Y as close to up as possible, then roll
    back_axis = -n
    up = Vector((0, 1, 0))
    x = up.cross(back_axis).normalized() if abs(up.dot(back_axis)) < 0.95 else Vector((1, 0, 0))
    y = back_axis.cross(x).normalized()
    m = Matrix((x, y, back_axis)).transposed()
    m = m @ Matrix.Rotation(math.radians(roll), 3, "Z")
    return Matrix.Translation(p) @ m.to_4x4()


for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob)


def material(name, rgb):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*rgb, 1)
    return m


skin, hair_mat = material("Skin", (0.8, 0.7, 0.58)), material("Hair", (0.25, 0.12, 0.05))
decor_mat = material("Decor", (0.24, 0.02, 0.03))
anchors = {}
scene = bpy.context.scene
for hid, spec in HAIRS.items():
    col = bpy.data.collections.new(hid)
    scene.collection.children.link(col)
    pts, fs = place_hair(spec)
    me = bpy.data.meshes.new(hid)
    me.from_pydata([to_b(p) for p in pts], [], [tuple(f) for f in fs])
    me.update()
    hob = bpy.data.objects.new(hid + "_hair", me)
    me.materials.append(hair_mat)
    col.objects.link(hob)
    tree = BVHTree.FromPolygons([to_b(p) for p in pts], [tuple(f) for f in fs])
    anchors[hid] = {}
    for slot in ("side", "back"):
        f = anchor(tree, SLOTS[hid][slot], SLOTS[hid].get(slot + "_aim"), ROLL[slot])
        if f is None:
            print("NO HIT", hid, slot)
            continue
        anchors[hid][slot] = f

# --- Luau for CharacterOptions.HairDecorAnchors (CFrame in head space)
print("LUAU_BEGIN")
for hid, slots in anchors.items():
    parts = []
    for slot, f in slots.items():
        p = f.translation
        r = f.to_3x3()
        nums = [p.x, p.y, p.z, r[0][0], r[0][1], r[0][2], r[1][0], r[1][1], r[1][2], r[2][0], r[2][1], r[2][2]]
        parts.append(f"{slot} = CFrame.new({', '.join(f'{v:.3f}' for v in nums)})")
    print(f"\t{hid} = {{ {', '.join(parts)} }},")
print("LUAU_END")

# --- export each decoration alone, in its own frame (Roblox axes mapped to Blender)
for name, (builder, slot) in DECORS.items():
    col = bpy.data.collections.new("EXPORT_" + name)
    scene.collection.children.link(col)
    ob = decor_object(f"Decor_{name}", builder, Matrix(), col, decor_mat)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    bpy.ops.export_scene.gltf(filepath=str(HERE / "export" / f"{name}.glb"), use_selection=True, export_apply=True)
    print("EXPORTED", name, tris, "tris", [round(x, 3) for x in ob.dimensions])
    scene.collection.children.unlink(col)

if not RENDER:
    sys.exit(0)

# --- check sheet: every hair with all three decorations, from the side, back and three quarters
for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        scene.render.engine = eng
        break
    except TypeError:
        pass
scene.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("W")
scene.world = w
w.use_nodes = True
next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs["Color"].default_value = (0.35, 0.35, 0.35, 1)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 3.5
sun.rotation_euler = (math.radians(40), 0, math.radians(-25))
scene.collection.objects.link(sun)
bpy.ops.mesh.primitive_uv_sphere_add(segments=48, radius=1.0)
head = bpy.context.active_object
for v in head.data.vertices:
    x, y, z = v.co
    r = (x * x + y * y) ** 0.5
    kk = (r ** 0.6) / r if r > 1e-6 else 0
    v.co = (x * kk * 0.6, y * kk * 0.6, math.copysign(abs(z) ** 0.45, z) * 0.6)
for p in head.data.polygons:
    p.use_smooth = True
head.data.materials.append(skin)
bpy.ops.mesh.primitive_cube_add(location=(0, 0, -1.5))
torso = bpy.context.active_object
for o in (head, torso):
    for c in list(o.users_collection):
        c.objects.unlink(o)
    scene.collection.objects.link(o)
torso.scale = (1, 0.5, 1)
torso.data.materials.append(skin)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.type = "ORTHO"
cam.data.ortho_scale = 2.9
scene.render.resolution_x, scene.render.resolution_y = 480, 480
VIEWS = {"left": ((7, 0, 0.1), (90, 0, 90)), "back": ((0, 7, 0.1), (90, 0, 180)),
         "right": ((-7, 0, 0.1), (90, 0, -90)), "q": ((4.6, -4.6, 2.2), (72, 0, 45))}
SHOTS = [("left", ("Bow", "Barrette")), ("back", ("Bow", "Barrette")), ("right", ("Bow", "Barrette")),
         ("q", ("Bow", "Barrette")), ("back", ("Pins",)), ("q", ("Pins",))]
for hid in HAIRS:
    for c in scene.collection.children:
        c.hide_render = c.name != hid
    col = bpy.data.collections[hid]
    made = {}
    for name, (builder, slot) in DECORS.items():
        if slot in anchors[hid]:
            made[name] = decor_object(f"{hid}_{name}", builder, anchors[hid][slot], col, decor_mat)
    for i, (vn, show) in enumerate(SHOTS):
        for name, ob in made.items():
            ob.hide_render = name not in show
        loc, rot = VIEWS[vn]
        cam.location = loc
        cam.rotation_euler = [math.radians(a) for a in rot]
        scene.render.filepath = str(HERE / "out" / f"_{hid}_{i}.png")
        bpy.ops.render.render(write_still=True)
print("RENDERED")
