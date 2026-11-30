import bpy, math
s = bpy.context.scene; s.render.engine = "BLENDER_WORKBENCH"
s.display.shading.light = "STUDIO"; s.display.shading.color_type = "SINGLE"; s.display.shading.single_color = (0.8, 0.8, 0.8)
cam = s.camera; s.render.resolution_x, s.render.resolution_y = 700, 700
for name, loc, rot in (("close_R", (4.6, 1.2, 4.4), (90, 0, 105)), ("close_L", (-4.6, 1.2, 4.4), (90, 0, -105))):
    cam.location = loc; cam.rotation_euler = [math.radians(a) for a in rot]; cam.data.lens = 60
    s.render.filepath = "C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/out/W4_" + name + ".png"
    bpy.ops.render.render(write_still=True)
