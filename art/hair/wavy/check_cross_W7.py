import bpy
# fringe vertices close to / inside the 1st back lock on the right (W4_R4) and W4_R3
from mathutils.bvhtree import BVHTree
for back in ("W4_R4", "W4_R3"):
    b = bpy.data.objects[back]
    tree = BVHTree.FromObject(b, bpy.context.evaluated_depsgraph_get())
    for ob in bpy.data.objects:
        if not ob.name.startswith("W7_"): continue
        n = sum(1 for v in ob.data.vertices if (lambda h: h[0] is not None and h[3] < 0.01)(tree.find_nearest(ob.matrix_world @ v.co)))
        if n: print("CROSS", ob.name, back, n)
print("CROSS done")
