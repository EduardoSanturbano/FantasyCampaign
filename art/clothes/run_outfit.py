"""Builds one outfit headless and renders its preview views.

    blender -b casual_outfits.blend --python run_outfit.py -- outfit_F3 F3_Brawler

Loads the shared library and the outfit script from art/clothes/scripts/ into the .blend
(so the file stays self-contained), runs the outfit, renders front / three-quarter /
back / top / side to _<prefix>_<view>.png and saves the .blend.
"""

import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
outfit_text, prefix = args[0], args[1]
folder = Path(bpy.data.filepath).parent
scripts = folder / "scripts"

for name in ("clothing_lib2", outfit_text):
    source = (scripts / f"{name}.py").read_text(encoding="utf-8")
    text = bpy.data.texts.get(name) or bpy.data.texts.new(name)
    text.from_string(source)

exec(bpy.data.texts[outfit_text].as_string())

# Feminine outfits are fitted to the hourglass torso (Roblox Girl torso) and previewed on it.
dummy = "R6_Dummy"
if prefix.startswith("F"):
    exec((scripts / "hourglass.py").read_text(encoding="utf-8"))
    build_feminine_dummy()
    dummy = "R6_Dummy_F"
    for ob in bpy.data.collections[prefix].objects:
        if ob.get("attach") == "Torso" and ob.type == "MESH":
            conform_to_hourglass(ob)

# A piece whose top ends flush with (or just past) a body part's top face lets skin flicker
# through, and mid-stride the leg's top face turns toward the camera. Lift those tops clear.
LIMB_TOP_Z = {"Torso": 4.0, "Left Arm": 4.0, "Right Arm": 4.0, "Left Leg": 2.0, "Right Leg": 2.0}
CLEARANCE = 0.045
bpy.context.view_layer.update()
lifted = []
for ob in bpy.data.collections[prefix].objects:
    part = ob.get("attach")
    if ob.type != "MESH" or part not in LIMB_TOP_Z:
        continue
    mw = ob.matrix_world
    top = max((mw @ v.co).z for v in ob.data.vertices)
    gap = top - LIMB_TOP_Z[part]
    if -0.03 <= gap < CLEARANCE:
        local_up = mw.inverted().to_3x3() @ Vector((0, 0, CLEARANCE - gap))
        for v in ob.data.vertices:
            if (mw @ v.co).z >= top - 0.015:
                v.co += local_up
        lifted.append(f"{ob.name}({gap:+.3f})")
print("LIFTED", lifted)

# Only the outfit being built and its dummy are visible.
for layer in bpy.context.view_layer.layer_collection.children:
    layer.exclude = layer.name not in (prefix, dummy)

scene = bpy.context.scene
cam = scene.camera
scene.render.resolution_x, scene.render.resolution_y = 900, 1100
views = {
    "front": ((0, -13, 2.6), (90, 0, 0)),
    "three_quarter": ((8.2, -9.8, 4.2), (80, 0, 40)),
    "back": ((0, 13, 2.6), (90, 0, 180)),
    "side": ((13, 0, 2.6), (90, 0, 90)),
    "top": ((0, -2.5, 13), (12, 0, 0)),
}
for name, (loc, rot) in views.items():
    cam.location = loc
    cam.rotation_euler = [math.radians(a) for a in rot]
    cam.data.lens = 50
    scene.render.filepath = str(folder / f"_{prefix}_{name}.png")
    bpy.ops.render.render(write_still=True)

stray = [o.name for o in scene.collection.objects if o.type == "MESH"]
print("STRAY", stray)
bpy.ops.wm.save_mainfile()
print("DONE", prefix)
