import bpy, math
# middle fringe blue, side fringe green (hatched ones darker); back gray; head skin
s = bpy.context.scene; s.render.engine = "BLENDER_WORKBENCH"
s.display.shading.light = "STUDIO"; s.display.shading.color_type = "OBJECT"
for ob in bpy.data.objects:
    ob.color = (0.88, 0.88, 0.88, 1)
    if ob.name.startswith("W7_M"): ob.color = (0.3, 0.35, 0.95, 1)
    if ob.name.startswith("W7_S"): ob.color = (0.3, 0.85, 0.3, 1) if not ob.name.endswith("h") else (0.15, 0.5, 0.15, 1)
if "Head" in bpy.data.objects: bpy.data.objects["Head"].color = (0.93, 0.82, 0.7, 1)
cam = s.camera; s.render.resolution_x, s.render.resolution_y = 700, 700
for name, loc, rot, lens in (("fr_front", (0, -6.5, 4.8), (90, 0, 0), 80), ("fr_34R", (3.2, -3.4, 5.3), (78, 0, 43), 65),
                             ("fr_side", (5.5, -0.3, 4.9), (90, 0, 90), 70), ("fr_top", (0, -0.1, 8.0), (0, 0, 0), 70)):
    cam.location = loc; cam.rotation_euler = [math.radians(a) for a in rot]; cam.data.lens = lens
    s.render.filepath = "C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/out/W8_" + name + ".png"
    bpy.ops.render.render(write_still=True)
