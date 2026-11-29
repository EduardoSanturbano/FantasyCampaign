"""Exports one built outfit for Roblox (run headless, after run_outfit.py has built it):

    blender -b casual_outfits.blend --python export_outfit.py -- F1_Miller

Pieces are joined per (R6 body part, material): every material is one fabric in one color
slot, so each resulting mesh can be recolored in game (MeshPart.Color shows through a shared,
semi-transparent fabric texture). UVs use a fixed scale (cube projection, UV_STUDS studs per
texture tile) so the same fabric texture has the same weave size on every outfit.

Writes export/<prefix>.glb (meshes only, plain materials, plus tiny ANCHOR__<part> markers at
each body part's center) and export/<prefix>.json with each mesh's slot, fabric and color.
The .blend is not saved.
"""

import json
import sys
from pathlib import Path

import bpy
from mathutils import Vector

prefix = sys.argv[sys.argv.index("--") + 1:][0]
folder = Path(bpy.data.filepath).parent
out_dir = folder / "export"
out_dir.mkdir(exist_ok=True)

PARTS = {
    "Torso": Vector((0, 0, 3)), "Left Arm": Vector((-1.5, 0, 3)), "Right Arm": Vector((1.5, 0, 3)),
    "Left Leg": Vector((-0.5, 0, 1)), "Right Leg": Vector((0.5, 0, 1)),
}
TRI_BUDGET = 6000   # per mesh (Roblox limit is 20k)
UV_STUDS = 1.0      # one fabric texture tile covers this many studs

for layer in bpy.context.view_layer.layer_collection.children:
    layer.exclude = layer.name != prefix
col = bpy.data.collections[prefix]
depsgraph = bpy.context.evaluated_depsgraph_get()
export_col = bpy.data.collections.new("EXPORT_" + prefix)
bpy.context.scene.collection.children.link(export_col)


def tri_count(me):
    return sum(len(p.vertices) - 2 for p in me.polygons)


def srgb_hex(mat):
    """The color the material was authored with (sRGB 0-255), read back from the linear node."""
    rgb = next(n for n in mat.node_tree.nodes if n.type == "RGB").outputs[0].default_value
    def to_srgb(c):
        return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055
    return "#" + "".join(f"{round(max(0, min(1, to_srgb(c))) * 255):02x}" for c in rgb[:3])


meta = {}
groups = {}
for ob in col.objects:
    if ob.type != "MESH" or not ob.get("attach") or not ob.data.materials:
        continue
    mat = ob.data.materials[0]
    groups.setdefault((ob["attach"], mat.name), []).append(ob)

for (part, mat_name), pieces in groups.items():
    mat = bpy.data.materials[mat_name]
    copies = []
    for ob in pieces:
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(depsgraph))
        me.transform(ob.matrix_world)
        c = bpy.data.objects.new(ob.name + "_x", me)
        export_col.objects.link(c)
        copies.append(c)
    bpy.ops.object.select_all(action="DESELECT")
    for c in copies:
        c.select_set(True)
    bpy.context.view_layer.objects.active = copies[0]
    if len(copies) > 1:
        bpy.ops.object.join()
    joined = bpy.context.view_layer.objects.active
    short = mat_name.split("_", 1)[1] if "_" in mat_name else mat_name
    joined.name = f"{prefix}__{part.replace(' ', '')}__{short}"
    joined.data.name = joined.name

    tris = tri_count(joined.data)
    if tris > TRI_BUDGET:
        dec = joined.modifiers.new("Decimate", "DECIMATE")
        dec.ratio = TRI_BUDGET / tris
        bpy.ops.object.modifier_apply(modifier=dec.name)

    # Fixed-scale UVs so the tiled fabric texture keeps the same weave size everywhere
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=UV_STUDS, correct_aspect=False, clip_to_bounds=False, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")

    plain = bpy.data.materials.new(joined.name)
    joined.data.materials.clear()
    joined.data.materials.append(plain)

    meta[joined.name] = {
        "part": part,
        "slot": pieces[0].get("color_slot", "primary"),
        "fabric": mat.get("fabric", "linen"),
        "color": srgb_hex(mat),
        "tris": tri_count(joined.data),
    }
    print(f"MESH {joined.name}: {meta[joined.name]}")

for part, center in PARTS.items():
    bpy.ops.mesh.primitive_cube_add(size=0.04, location=center)
    a = bpy.context.active_object
    a.name = f"ANCHOR__{part.replace(' ', '')}"
    for c in list(a.users_collection):
        c.objects.unlink(a)
    export_col.objects.link(a)

bpy.ops.object.select_all(action="DESELECT")
for ob in export_col.objects:
    ob.select_set(True)
path = out_dir / f"{prefix}.glb"
bpy.ops.export_scene.gltf(filepath=str(path), use_selection=True, export_format="GLB", export_apply=True)
(out_dir / f"{prefix}.json").write_text(json.dumps(meta, indent=1), encoding="utf-8")
print("EXPORTED", path, path.stat().st_size // 1024, "KB,", len(meta), "meshes")
