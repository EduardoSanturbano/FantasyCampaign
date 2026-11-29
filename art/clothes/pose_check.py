"""Renders an already-built outfit mid-stride (legs and arms swung like R6 walking) to catch
skin showing through when limbs move. Does not save the .blend.

    blender -b casual_outfits.blend --python pose_check.py -- F1_Miller [swing_degrees]
"""

import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
prefix = args[0]
swing = float(args[1]) if len(args) > 1 else 74.0
folder = Path(bpy.data.filepath).parent
dummy = "R6_Dummy_F" if prefix.startswith("F") else "R6_Dummy"
for layer in bpy.context.view_layer.layer_collection.children:
    layer.exclude = layer.name not in (prefix, dummy)

# R6 hips sit at the top of each leg, shoulders near the top of each arm; front is -Y.
PIVOTS = {"Left Leg": (Vector((-0.5, 0, 2)), swing), "Right Leg": (Vector((0.5, 0, 2)), -swing),
          "Left Arm": (Vector((-1.5, 0, 3.5)), -swing * 0.6), "Right Arm": (Vector((1.5, 0, 3.5)), swing * 0.6)}


def part_of(ob):
    if ob.get("attach"):
        return ob["attach"]
    for name in PIVOTS:
        if name.replace(" ", "") in ob.name.replace(" ", "").replace("_", ""):
            return name
    return None


for ob in list(bpy.data.collections[prefix].all_objects) + list(bpy.data.collections[dummy].all_objects):
    part = part_of(ob)
    if part in PIVOTS and ob.parent is None:
        pivot, deg = PIVOTS[part]
        ob.matrix_world = Matrix.Translation(pivot) @ Matrix.Rotation(math.radians(deg), 4, "X") @ Matrix.Translation(-pivot) @ ob.matrix_world

scene = bpy.context.scene
cam = scene.camera
scene.render.resolution_x, scene.render.resolution_y = 900, 1100
views = {"front": ((0, -13, 2.6), (90, 0, 0)), "low_front": ((3, -11, 0.6), (95, 0, 15)),
         "side": ((13, 0, 2.6), (90, 0, 90)), "back": ((0, 13, 2.6), (90, 0, 180))}
for name, (loc, rot) in views.items():
    cam.location = loc
    cam.rotation_euler = [math.radians(a) for a in rot]
    cam.data.lens = 50
    scene.render.filepath = str(folder / f"_{prefix}_pose_{name}.png")
    bpy.ops.render.render(write_still=True)
print("POSED", prefix, [o.name for o in bpy.data.collections[dummy].all_objects])
