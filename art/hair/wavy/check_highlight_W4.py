import bpy, math
s = bpy.context.scene; s.render.engine = "BLENDER_WORKBENCH"
s.display.shading.light = "STUDIO"; s.display.shading.color_type = "OBJECT"
for ob in bpy.data.objects:
    ob.color = (0.85, 0.85, 0.85, 1)
for nm, c in (("W4_R3", (0.35, 0.55, 0.95, 1)), ("W4_L3", (0.35, 0.55, 0.95, 1)), ("W4_R4", (0.95, 0.6, 0.3, 1)), ("W4_L4", (0.95, 0.6, 0.3, 1))):
    if nm in bpy.data.objects: bpy.data.objects[nm].color = c
cam = s.camera; s.render.resolution_x, s.render.resolution_y = 700, 800
for name, loc, rot in (("hl_R", (4.6, 0.6, 4.0), (88, 0, 98)), ("hl_back34", (3.4, 4.4, 3.9), (86, 0, 142)), ("hl_front34", (3.6, -4.0, 4.0), (86, 0, 42))):
    cam.location = loc; cam.rotation_euler = [math.radians(a) for a in rot]; cam.data.lens = 55
    s.render.filepath = "C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/out/W4_" + name + ".png"
    bpy.ops.render.render(write_still=True)
