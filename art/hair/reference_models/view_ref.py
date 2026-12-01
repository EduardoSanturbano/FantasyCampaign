"""Views of a loaded reference hair (REF_<name>.blend): each piece in its own colour, with the mesh
edges drawn over it (a thin wireframe copy), from the front, 3/4, side, back and top."""
import bpy, math, os, colorsys
s = bpy.context.scene
s.render.engine = "BLENDER_WORKBENCH"
s.display.shading.light = "STUDIO"; s.display.shading.color_type = "OBJECT"
parts = [o for o in bpy.data.objects if o.name.startswith("P") and o.type == "MESH"]
for i, o in enumerate(sorted(parts, key=lambda o: o.name)):
    r, g, b = colorsys.hsv_to_rgb((i * 0.618) % 1.0, 0.45, 0.95)
    o.color = (r, g, b, 1)
    w = o.copy(); w.data = o.data.copy(); w.name = "W_" + o.name
    bpy.context.collection.objects.link(w)
    m = w.modifiers.new("wire", "WIREFRAME"); m.thickness = 0.006; m.use_replace = True
    w.color = (0.1, 0.1, 0.1, 1)
for o in bpy.data.objects:
    if o.name in ("Torso", "Arm", "Leg") or o.name.startswith(("Torso", "Arm", "Leg", "Head")):
        o.color = (0.85, 0.8, 0.75, 1)
cam = s.camera; s.render.resolution_x, s.render.resolution_y = 800, 800
tag = os.environ.get("TAG", "ref")
for name, loc, rot in (("front", (0, -6, 5.0), (88, 0, 0)), ("34", (3.6, -4.4, 5.6), (78, 0, 40)),
                       ("side", (6, 0, 5.0), (88, 0, 90)), ("back", (0, 6, 5.0), (88, 0, 180)),
                       ("top", (0, 0, 9.0), (0, 0, 0))):
    cam.location = loc; cam.rotation_euler = [math.radians(a) for a in rot]; cam.data.lens = 70
    s.render.filepath = os.path.join(os.path.dirname(bpy.data.filepath), f"{tag}_{name}.png")
    bpy.ops.render.render(write_still=True)
