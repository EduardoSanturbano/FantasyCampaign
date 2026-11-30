import bpy, math
# scalp check: head in red, hair gray, 2nd lock blue; any red between locks = bare scalp
s = bpy.context.scene; s.render.engine = "BLENDER_WORKBENCH"
s.display.shading.light = "STUDIO"; s.display.shading.color_type = "OBJECT"
for ob in bpy.data.objects:
    ob.color = (0.85, 0.85, 0.85, 1)
if "Head" in bpy.data.objects: bpy.data.objects["Head"].color = (0.9, 0.15, 0.1, 1)
for nm in ("W4_R3", "W4_L3"):
    if nm in bpy.data.objects: bpy.data.objects[nm].color = (0.35, 0.55, 0.95, 1)
cam = s.camera; s.render.resolution_x, s.render.resolution_y = 700, 700
for name, loc, rot, lens in (("scalp_top", (0, 0.1, 8.0), (0, 0, 0), 90), ("scalp_back", (0, 5.5, 5.0), (80, 0, 180), 70),
                             ("scalp_R", (5.5, 0.8, 4.6), (90, 0, 98), 70), ("scalp_back34", (3.6, 4.2, 4.6), (84, 0, 140), 70)):
    cam.location = loc; cam.rotation_euler = [math.radians(a) for a in rot]; cam.data.lens = lens
    s.render.filepath = "C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/out/W4_" + name + ".png"
    bpy.ops.render.render(write_still=True)
