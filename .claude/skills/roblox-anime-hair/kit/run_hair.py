"""Builds one hairstyle on a standard Roblox R6 dummy and renders a preview sheet. Self-contained:
needs only Blender (4.2+). No .blend file, no Pillow.

    blender -b --python kit/run_hair.py -- path/to/my_style.py MyStyle [full|study]

The style script runs with these names available: col (the hair collection), MAT (the hair
material) and every builder from hair_lib.py (fringe, side_locks, long_back, root_cover,
ref_lock, head_point, round_out, strand, ...).
Output: <style dir>/out/<prefix>_sheet.png (+ <prefix>.blend with the built hair).
"""

import math
import sys
from pathlib import Path

import bpy
import numpy as np

args = sys.argv[sys.argv.index("--") + 1:]
style = Path(args[0]).resolve()
prefix = args[1]
mode = args[2] if len(args) > 2 else "full"
kit = Path(__file__).resolve().parent
out = style.parent / "out"
out.mkdir(exist_ok=True)

# --- clean scene ---------------------------------------------------------------------------
for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)
for c in list(bpy.data.collections):
    bpy.data.collections.remove(c)
scene = bpy.context.scene

exec((kit / "hair_lib.py").read_text(encoding="utf-8"))


# --- strand texture (grayscale, 4 tone columns; see notes.md "Shape and color") ---------------
def make_texture(path, tones=(0.74, 0.86, 0.98, 1.1), col_w=128, h=1024):
    rng = np.random.default_rng(7)
    v = np.linspace(0, 1, h)[:, None]
    u = np.linspace(0, 1, col_w, endpoint=False)[None, :]
    outer = u < 0.5
    ridge = np.where(outer, 0.62 + 0.5 * np.sin(np.pi * np.clip(u / 0.5, 0, 1)) ** 0.8, 0.5)
    cols = []
    for tone in tones:
        strands = np.zeros(col_w)
        x = 0
        while x < col_w:
            w = int(rng.integers(2, 5))
            strands[x:x + w] = rng.normal(0.0, 0.08)
            x += w
        drift = (np.sin(v[:, 0] * 7 + rng.uniform(0, 6)) * 2).astype(int)
        lines = np.stack([np.roll(strands, d) for d in drift])
        root = 0.5 + 0.5 * np.clip(v / 0.2, 0, 1) ** 0.7
        sheen = 0.34 * np.exp(-((v - 0.2) / 0.045) ** 2) * outer * (0.6 + 3 * np.clip(lines, 0, None))
        tips = 0.14 * np.clip((v - 0.6) / 0.4, 0, 1) ** 1.4
        cols.append(np.clip(tone * ridge * (0.9 + lines) * root + sheen + tips, 0, 1))
    g = np.concatenate(cols, axis=1)[::-1]  # Blender pixel rows go bottom-up
    rgba = np.dstack([g, g, g, np.ones_like(g)]).astype(np.float32)
    img = bpy.data.images.new("hair_strands", g.shape[1], g.shape[0])
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()


texture = kit / "textures" / "hair_strands.png"
if not texture.exists():
    texture.parent.mkdir(exist_ok=True)
    make_texture(texture)


# --- R6 dummy with the rounded Roblox head --------------------------------------------------
def box(name, size, loc, mat):
    bpy.ops.mesh.primitive_cube_add(location=loc)
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    bev = ob.modifiers.new("Bevel", "BEVEL")
    bev.width, bev.segments = 0.04, 3
    ob.data.materials.append(mat)
    return ob


skin = bpy.data.materials.new("Skin")
skin.use_nodes = True
next(n for n in skin.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.75, 0.66, 0.55, 1)
box("Torso", (2, 1, 2), (0, 0, 3), skin)
for x in (-1.5, 1.5):
    box("Arm", (1, 1, 2), (x, 0, 3), skin)
for x in (-0.5, 0.5):
    box("Leg", (1, 1, 2), (x, 0, 1), skin)
bpy.ops.mesh.primitive_uv_sphere_add(segments=48, radius=1.0, location=(0, 0, 4.6))
head = bpy.context.active_object
for v in head.data.vertices:  # sphere -> puffy cylinder (the R6 head): round in plan, squarer profile
    x, y, z = v.co
    r = (x * x + y * y) ** 0.5
    k = (r ** 0.6) / r if r > 1e-6 else 0
    v.co = (x * k * 0.6, y * k * 0.6, math.copysign(abs(z) ** 0.45, z) * 0.6)
for p in head.data.polygons:
    p.use_smooth = True
head.data.materials.append(skin)
head.name = "Head"
# the body in its own collection, apart from the hair (hide it with the eye icon to see the hair alone)
dummy_col = bpy.data.collections.new("Dummy")
scene.collection.children.link(dummy_col)
for ob in [o for o in scene.collection.objects if o.type == "MESH"]:
    scene.collection.objects.unlink(ob)
    dummy_col.objects.link(ob)

# --- camera, lights, world ---------------------------------------------------------------------
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 3.5
sun.rotation_euler = (math.radians(45), math.radians(10), math.radians(-30))
scene.collection.objects.link(sun)
fill = bpy.data.objects.new("Fill", bpy.data.lights.new("Fill", "SUN"))
fill.data.energy = 1.2
fill.rotation_euler = (math.radians(60), 0, math.radians(150))
scene.collection.objects.link(fill)
world = scene.world or bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.25, 0.25, 0.25, 1)
for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE", "CYCLES"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        continue
scene.view_settings.view_transform = "Standard"

# --- build the hairstyle ----------------------------------------------------------------------
PREVIEW = (88, 54, 34)  # chestnut; in game the texture is multiplied by the player's hair color
MAT = hair_material(f"{prefix}_Hair", PREVIEW, texture)
col = hair_collection(prefix)
exec(style.read_text(encoding="utf-8"))
tris = sum(sum(len(p.vertices) - 2 for p in ob.data.polygons) for ob in col.objects)
print("HAIR", len(col.objects), "locks,", tris, "triangles")

# --- render views and compose the sheet ------------------------------------------------------------
if mode == "study":
    rows = [[("face", (0, -3.6, 4.72), (90, 0, 0)), ("face_34", (2.5, -2.6, 4.85), (87, 0, 44)),
             ("face_side", (3.6, 0, 4.72), (90, 0, 90))],
            [("top", (0, -0.9, 8.6), (6, 0, 0)), ("back", (0, 6.2, 4.0), (90, 0, 180)),
             ("side", (6.2, 0, 4.0), (90, 0, 90))]]
else:
    rows = [[("front", (0, -9, 3.9), (88, 0, 0)), ("three_quarter", (6.2, -6.6, 4.4), (84, 0, 43)),
             ("side", (9, 0, 3.9), (88, 0, 90))],
            [("back", (0, 9, 3.9), (88, 0, 180)), ("top", (0, -0.9, 8.6), (6, 0, 0)),
             ("closeup", (1.6, -4.2, 5.0), (86, 0, 20))]]
scene.render.resolution_x, scene.render.resolution_y = 700, 600
grid = []
for row in rows:
    imgs = []
    for name, loc, rot in row:
        cam.location = loc
        cam.rotation_euler = [math.radians(a) for a in rot]
        cam.data.lens = 50
        path = out / f"_{prefix}_{name}.png"
        scene.render.filepath = str(path)
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(str(path))
        a = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
        imgs.append(a)
        bpy.data.images.remove(im)
        path.unlink()
    grid.append(np.concatenate(imgs, axis=1))
sheet = np.concatenate(grid[::-1], axis=0)  # first row on top (pixel rows are bottom-up)
img = bpy.data.images.new(f"{prefix}_sheet", sheet.shape[1], sheet.shape[0])
img.pixels.foreach_set(sheet.ravel())
img.filepath_raw = str(out / f"{prefix}_sheet.png")
img.file_format = "PNG"
img.save()
bpy.ops.wm.save_as_mainfile(filepath=str(out / f"{prefix}.blend"))
print("SHEET", out / f"{prefix}_sheet.png")
