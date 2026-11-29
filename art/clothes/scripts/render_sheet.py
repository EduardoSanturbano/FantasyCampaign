
import bpy, math, os
def render_sheet(prefix):
    scene = bpy.context.scene
    folder = r"C:\Users\Eduardo\Documents\FantasyCampaign\art\clothes"
    cam = scene.camera
    scene.render.resolution_x, scene.render.resolution_y = 900, 1100
    shots = {"front": ((0, -13, 2.6), (90, 0, 0)), "three_quarter": ((8.2, -9.8, 4.2), (80, 0, 40)), "back": ((0, 13, 2.6), (90, 0, 180))}
    paths = []
    for name, (loc, rot) in shots.items():
        cam.location = loc; cam.rotation_euler = [math.radians(a) for a in rot]; cam.data.lens = 50
        scene.render.filepath = os.path.join(folder, f"_{prefix}_{name}.png")
        bpy.ops.render.render(write_still=True)
        paths.append(scene.render.filepath)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(folder, "casual_outfits.blend"))
    return paths
