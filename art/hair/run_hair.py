"""Builds one hairstyle on the feminine/masculine dummy and renders a preview sheet.

    blender -b art/clothes/casual_outfits.blend --python art/hair/run_hair.py -- hair_F1 H_F1 F

Opens the outfit .blend only for its R6 dummy and saves the result to art/hair/hair.blend
(the outfit file is not modified). Writes art/hair/<prefix>_sheet.png.
"""

import math
import sys
from pathlib import Path

import bpy

args = sys.argv[sys.argv.index("--") + 1:]
script, prefix, body = args[0], args[1], args[2]
here = Path(__file__).parent
exec((here / "scripts" / "hair_lib.py").read_text(encoding="utf-8"))

texture = here / "export" / "hair_strands.png"
PREVIEW = {"Black": (22, 20, 20), "Chestnut": (88, 54, 34), "Blond": (205, 170, 110), "Ash": (176, 164, 140)}
MAT = hair_material(f"{prefix}_Hair", PREVIEW["Chestnut"], texture)
exec((here / "scripts" / f"{script}.py").read_text(encoding="utf-8"))

dummy = "R6_Dummy_F" if body == "F" else "R6_Dummy"


def round_head():
    """The Roblox R6 head is rounded (a puffy cylinder), not a cube: previewing on it shows the
    real silhouette and makes misplaced locks stand out."""
    import bmesh
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=24, radius=1.0)
    for v in bm.verts:
        x, y, z = v.co
        r = (x * x + y * y) ** 0.5
        zz = math.copysign(abs(z) ** 0.45, z)        # flatter top and bottom
        rr = r ** 0.6 if r > 0 else 0                  # fuller sides (rounded-square profile)
        k = rr / r if r > 1e-6 else 0
        v.co = (x * k * 0.6, y * k * 0.6, zz * 0.6)
    me = bpy.data.meshes.new("RoundHead")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    for name in ("Dummy_Head_F", "Dummy_Head"):
        ob = bpy.data.objects.get(name)
        if ob:
            mats = list(ob.data.materials)
            ob.data = me.copy()
            for m in mats:
                ob.data.materials.append(m)
            ob.location = (0, 0, 4.6)


round_head()
for layer in bpy.context.view_layer.layer_collection.children:
    layer.exclude = layer.name not in (prefix, dummy)

tris = sum(sum(len(p.vertices) - 2 for p in ob.data.polygons) for ob in bpy.data.collections[prefix].objects)
print("TRIS", tris)

scene = bpy.context.scene
cam = scene.camera
scene.render.resolution_x, scene.render.resolution_y = 700, 900
views = {
    "front": ((0, -9, 3.9), (88, 0, 0)),
    "three_quarter": ((6.2, -6.6, 4.4), (84, 0, 43)),
    "side": ((9, 0, 3.9), (88, 0, 90)),
    "back": ((0, 9, 3.9), (88, 0, 180)),
    "closeup": ((1.6, -4.2, 5.0), (86, 0, 20)),
    "top": ((0, -0.6, 9.5), (4, 0, 0)),
}
shots = []


def shoot(name, loc, rot):
    cam.location = loc
    cam.rotation_euler = [math.radians(a) for a in rot]
    cam.data.lens = 50
    path = here / f"_{prefix}_{name}.png"
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    shots.append(path)


if len(args) > 3 and args[3] == "study":
    # close views of the head only, for studying a single lock
    views = {
        "face": ((0, -3.6, 4.72), (90, 0, 0)),
        "face_34": ((2.5, -2.6, 4.85), (87, 0, 44)),
        "face_side": ((3.6, 0, 4.72), (90, 0, 90)),
        "face_top": ((0, -0.9, 8.6), (6, 0, 0)),
        "face_low": ((0.55, -1.75, 4.32), (100, 0, 22)),
        "back_study": ((0, 6.2, 4.0), (90, 0, 180)),
        "side_study": ((6.2, 0, 4.0), (90, 0, 90)),
    }
    for name, (loc, rot) in views.items():
        shoot(name, loc, rot)
    print("SHOTS", ";".join(str(p) for p in shots))
    raise SystemExit
for name, (loc, rot) in views.items():
    shoot(name, loc, rot)
# the same front view in other hair colors
bsdf_mix = next(n for n in MAT.node_tree.nodes if n.type == "MIX")
for cname in ("Black", "Blond", "Ash"):
    rgb = PREVIEW[cname]
    bsdf_mix.inputs["A"].default_value = (*[((c / 255) / 12.92 if c / 255 <= 0.04045 else (((c / 255) + 0.055) / 1.055) ** 2.4) for c in rgb], 1)
    shoot(f"front_{cname}", *views["three_quarter"])

bpy.ops.wm.save_as_mainfile(filepath=str(here / "hair.blend"))

print("SHOTS", ";".join(str(p) for p in shots))
