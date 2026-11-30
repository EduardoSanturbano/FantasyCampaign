import bpy, math
# the fringe locks: left block orange tones, middle green tones, right blue tones; head in red
s = bpy.context.scene; s.render.engine = "BLENDER_WORKBENCH"
s.display.shading.light = "STUDIO"; s.display.shading.color_type = "OBJECT"
base = {"W6_A": (0.95, 0.6, 0.3), "W6_B": (0.4, 0.8, 0.45), "W6_C": (0.35, 0.55, 0.95)}
for ob in bpy.data.objects:
    ob.color = (0.85, 0.85, 0.85, 1)
    for k, c in base.items():
        if ob.name.startswith(k):
            f = 0.75 + 0.1 * int(ob.name[-1])
            ob.color = (c[0] * f, c[1] * f, c[2] * f, 1)
if "Head" in bpy.data.objects: bpy.data.objects["Head"].color = (0.9, 0.15, 0.1, 1)
cam = s.camera; s.render.resolution_x, s.render.resolution_y = 700, 700
for name, loc, rot, lens in (("fr_front", (0, -5.5, 4.7), (90, 0, 0), 70), ("fr_34R", (2.6, -2.4, 5.6), (68, 0, 45), 60),
                             ("fr_34L", (-2.6, -2.4, 5.6), (68, 0, -45), 60), ("fr_top", (0, -0.1, 8.0), (0, 0, 0), 70)):
    cam.location = loc; cam.rotation_euler = [math.radians(a) for a in rot]; cam.data.lens = lens
    s.render.filepath = "C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/out/W6_" + name + ".png"
    bpy.ops.render.render(write_still=True)
