"""Checks for a new hair study (<prefix>.blend): pieces coloured by group, head in red (any red
between pieces = scalp showing), torso/arm intersections, triangle count."""
import bpy, math, os
s = bpy.context.scene; s.render.engine = "BLENDER_WORKBENCH"
s.display.shading.light = "STUDIO"; s.display.shading.color_type = "OBJECT"
groups = {"Body": (0.6, 0.7, 0.95), "Back": (0.45, 0.55, 0.9), "Rib": (0.95, 0.4, 0.8), "Cap": (0.6, 0.6, 0.62), "BackU": (0.45, 0.55, 0.9), "BackT": (0.6, 0.75, 1.0), "Fringe": (0.95, 0.65, 0.35),
          "Sides": (0.75, 0.6, 0.95), "Side": (0.45, 0.85, 0.5), "Acc": (0.95, 0.4, 0.8)}
tris, inside = 0, 0
for ob in bpy.data.objects:
    ob.color = (0.85, 0.85, 0.85, 1)
    if ob.type == "MESH" and "_" in ob.name and ob.name.split("_")[0].isupper():
        tris += sum(len(p.vertices) - 2 for p in ob.data.polygons)
        for g, c in groups.items():
            if ob.name.split("_")[1].startswith(g):
                ob.color = (*c, 1)
        for v in ob.data.vertices:
            p = ob.matrix_world @ v.co
            if 2.0 < p.z < 3.99 and abs(p.y) < 0.49 and abs(p.x) < 1.99:
                inside += 1
if "Head" in bpy.data.objects: bpy.data.objects["Head"].color = (0.9, 0.15, 0.1, 1)
print("TRIS", tris, "BODY_HITS", inside)
cam = s.camera; s.render.resolution_x, s.render.resolution_y = 700, 700
tag = os.environ.get("TAG", "new")
for name, loc, rot in (("front", (0, -6.2, 4.4), (88, 0, 0)), ("34", (3.8, -4.4, 4.8), (82, 0, 40)),
                       ("side", (6.2, 0, 4.2), (88, 0, 90)), ("back", (0, 6.2, 4.2), (88, 0, 180)),
                       ("top", (0, 0, 9.0), (0, 0, 0)), ("back34", (3.6, 4.6, 5.0), (78, 0, 142))):
    cam.location = loc; cam.rotation_euler = [math.radians(a) for a in rot]; cam.data.lens = 62
    s.render.filepath = os.path.join(os.path.dirname(bpy.data.filepath), f"{tag}_{name}.png")
    bpy.ops.render.render(write_still=True)
