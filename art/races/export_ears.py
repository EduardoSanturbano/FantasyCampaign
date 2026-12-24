"""Exports built ears for Roblox (run headless on the .blend the kit saved):

    blender -b art/races/out/Ears_Elf.blend --python art/races/export_ears.py -- Ears_Elf

Both ears are joined into one mesh with its origin at the head's center, so in game the part is
welded to the Head with no offset. Units are studs (1 Blender unit = 1 stud).
Writes art/races/export/<prefix>.glb.

In Studio the mesh lives at ServerStorage/RaceParts/<race id>/Head (a MeshPart named after the
R6 part it hangs on), with an "Offset" attribute from the Head: the mesh's bounds center,
(0, 0.003, 0.066) for Ears_Elf, and NO rotation (the importer's 180-degree turn points the tips
forward; checked by raycast). Ears_Elf = Model asset 103030439401558.
Horns_Dragon = Model asset 91315835479254, ServerStorage/RaceParts/Dragonborn/Head, Offset
(0, 0.517, 0.422), attribute Skin = false (keeps its horn color).
"""

import sys
from pathlib import Path

import bpy
from mathutils import Vector

prefix = sys.argv[sys.argv.index("--") + 1:][0]
out_dir = Path(__file__).resolve().parent / "export"
out_dir.mkdir(exist_ok=True)
HEAD = Vector((0, 0, 4.6))

col = bpy.data.collections[prefix]
depsgraph = bpy.context.evaluated_depsgraph_get()
meshes = []
for ob in col.objects:
    if ob.type == "MESH":
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(depsgraph))
        me.transform(ob.matrix_world)
        meshes.append(me)

import bmesh
bm = bmesh.new()
for me in meshes:
    bm.from_mesh(me)
for v in bm.verts:
    v.co -= HEAD
joined = bpy.data.meshes.new(prefix)
bm.to_mesh(joined)
bm.free()
joined.materials.append(col.objects[0].data.materials[0])
ob = bpy.data.objects.new(prefix, joined)
bpy.context.scene.collection.objects.link(ob)

for o in bpy.context.scene.objects:
    o.select_set(o == ob)
bpy.context.view_layer.objects.active = ob
path = out_dir / f"{prefix}.glb"
bpy.ops.export_scene.gltf(filepath=str(path), use_selection=True, export_apply=True, export_yup=True)
tris = sum(len(p.vertices) - 2 for p in joined.polygons)
lo = Vector([min(v.co[i] for v in joined.vertices) for i in range(3)])
hi = Vector([max(v.co[i] for v in joined.vertices) for i in range(3)])
print("EXPORTED", path, tris, "tris, size", tuple(round(c, 3) for c in hi - lo), "center", tuple(round(c, 3) for c in (hi + lo) / 2))
