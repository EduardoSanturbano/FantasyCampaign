import bpy, math
s = bpy.context.scene; s.render.engine = "BLENDER_WORKBENCH"
s.display.shading.light = "STUDIO"; s.display.shading.color_type = "OBJECT"
for ob in bpy.data.objects: ob.color = (0.85, 0.85, 0.85, 1)
for nm, c in (("W5_FA", (0.95, 0.6, 0.3, 1)), ("W5_FB", (0.4, 0.8, 0.45, 1)), ("W5_FC", (0.35, 0.55, 0.95, 1))):
    bpy.data.objects[nm].color = c
bpy.data.objects["Head"].color = (0.9, 0.15, 0.1, 1)
cam = s.camera; s.render.resolution_x, s.render.resolution_y = 700, 700
for name, loc, rot in (("fa_front_top", (0, -3.6, 5.9), (62, 0, 0)), ("fa_left34", (-2.6, -2.4, 5.6), (68, 0, -45))):
    cam.location = loc; cam.rotation_euler = [math.radians(a) for a in rot]; cam.data.lens = 60
    s.render.filepath = "C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/out/W5_" + name + ".png"
    bpy.ops.render.render(write_still=True)
