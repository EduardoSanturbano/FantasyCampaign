import bpy, math
s = bpy.context.scene
try:
    s.render.engine = "BLENDER_WORKBENCH"
except TypeError as e:
    print("ENG", e)
s.display.shading.light = "STUDIO"; s.display.shading.color_type = "SINGLE"
s.display.shading.single_color = (0.8, 0.8, 0.8)
cam = s.camera; s.render.resolution_x, s.render.resolution_y = 600, 1100
for name, loc, rot in (("solid_side", (3.6, 3.2, 3.6), (88, 0, 132)), ("solid_back", (0.0, 6.5, 3.4), (90, 0, 180))):
    cam.location = loc; cam.rotation_euler = [math.radians(a) for a in rot]; cam.data.lens = 50
    s.render.filepath = "C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/out/" + __import__("os").environ.get("HAIR_STUDY","W3") + "_" + name + ".png"
    bpy.ops.render.render(write_still=True)
