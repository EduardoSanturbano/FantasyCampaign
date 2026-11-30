import bpy, math
# the fringe draft: gray solid, each fringe block in its own color
s = bpy.context.scene; s.render.engine = "BLENDER_WORKBENCH"
s.display.shading.light = "STUDIO"; s.display.shading.color_type = "OBJECT"
for ob in bpy.data.objects: ob.color = (0.85, 0.85, 0.85, 1)
for nm, c in (("W5_FA", (0.95, 0.6, 0.3, 1)), ("W5_FB", (0.4, 0.8, 0.45, 1)), ("W5_FC", (0.35, 0.55, 0.95, 1))):
    if nm in bpy.data.objects: bpy.data.objects[nm].color = c
if "Head" in bpy.data.objects: bpy.data.objects["Head"].color = (0.93, 0.82, 0.7, 1)
cam = s.camera; s.render.resolution_x, s.render.resolution_y = 700, 700
for name, loc, rot in (("fr_front", (0, -5.5, 4.7), (90, 0, 0)), ("fr_34", (3.6, -4.0, 5.0), (84, 0, 42)),
                       ("fr_side", (5.5, 0, 4.7), (90, 0, 90)), ("fr_top", (0, -0.1, 8.0), (0, 0, 0))):
    cam.location = loc; cam.rotation_euler = [math.radians(a) for a in rot]; cam.data.lens = 70
    s.render.filepath = "C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/out/W5_" + name + ".png"
    bpy.ops.render.render(write_still=True)
