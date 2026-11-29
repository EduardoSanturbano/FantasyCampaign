import bpy, math
# matte check: no gloss or reflections, so lock edges and steps read clearly
for m in bpy.data.materials:
    if m.node_tree:
        for n in m.node_tree.nodes:
            if n.type == "BSDF_PRINCIPLED":
                n.inputs["Roughness"].default_value = 1.0
                for k in ("Specular IOR Level", "Specular"):
                    if k in n.inputs: n.inputs[k].default_value = 0.0
                if "Coat Weight" in n.inputs: n.inputs["Coat Weight"].default_value = 0.0
s = bpy.context.scene; cam = s.camera
out = "C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/out/W2_"
s.render.resolution_x, s.render.resolution_y = 600, 900
for name, loc, rot in (("back_low", (0, 7.5, 3.0), (90, 0, 180)), ("side_low", (7.5, 0, 3.0), (90, 0, 90))):
    cam.location = loc; cam.rotation_euler = [math.radians(a) for a in rot]; cam.data.lens = 50
    s.render.filepath = out + name + ".png"; bpy.ops.render.render(write_still=True)
cam.location = (0, 0.15, 8.0); cam.rotation_euler = (0, 0, 0); cam.data.lens = 70
s.render.resolution_x, s.render.resolution_y = 900, 900
s.render.filepath = out + "top.png"; bpy.ops.render.render(write_still=True)
