import bpy, math
s = bpy.context.scene
s.render.engine = "BLENDER_WORKBENCH"
s.display.shading.light = "STUDIO"; s.display.shading.color_type = "SINGLE"; s.display.shading.single_color = (0.8, 0.8, 0.8)
cam = s.camera; s.render.resolution_x, s.render.resolution_y = 600, 1100
for name, loc, rot in (("solid_front34", (4.2, -4.6, 3.8), (85, 0, 42)), ("solid_sideR", (6.5, 0.0, 3.6), (90, 0, 90))):
    cam.location = loc; cam.rotation_euler = [math.radians(a) for a in rot]; cam.data.lens = 50
    s.render.filepath = "C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/out/W4_" + name + ".png"
    bpy.ops.render.render(write_still=True)
