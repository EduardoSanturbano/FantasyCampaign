
import bpy, bmesh, math
from mathutils import Vector

# R6 part centers (studs). Front is -Y.
PARTS = {
    "Torso": Vector((0, 0, 3)),
    "Left Arm": Vector((-1.5, 0, 3)),
    "Right Arm": Vector((1.5, 0, 3)),
    "Left Leg": Vector((-0.5, 0, 1)),
    "Right Leg": Vector((0.5, 0, 1)),
    "Head": Vector((0, 0, 4.6)),
}

def collection(name, parent=None):
    parent = parent or bpy.context.scene.collection
    col = bpy.data.collections.get(name)
    if not col:
        col = bpy.data.collections.new(name)
        parent.children.link(col)
    return col

def clear_collection(name):
    col = bpy.data.collections.get(name)
    if col:
        for ob in list(col.objects):
            bpy.data.objects.remove(ob, do_unlink=True)

def material(name, rgb, rough=0.9):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*[c / 255 for c in rgb], 1)
    bsdf.inputs["Roughness"].default_value = rough
    mat.diffuse_color = (*[c / 255 for c in rgb], 1)
    return mat

def _finish(ob, col, part, mat, slot, bevel, segments):
    if bevel:
        b = ob.modifiers.new("Bevel", "BEVEL"); b.width = bevel; b.segments = segments
        b.limit_method = "ANGLE"
    ob.data.materials.clear(); ob.data.materials.append(mat)
    ob["attach"] = part          # R6 part this piece is welded to in Roblox
    ob["color_slot"] = slot      # which color the player (or design) controls
    for c in list(ob.users_collection): c.objects.unlink(ob)
    col.objects.link(ob)
    return ob

def box(name, col, part, size, offset=(0, 0, 0), mat=None, slot="primary", bevel=0.05, segments=2, rot=(0, 0, 0)):
    loc = PARTS[part] + Vector(offset)
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=[math.radians(a) for a in rot])
    ob = bpy.context.active_object; ob.name = name
    ob.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    bpy.ops.object.transform_apply(scale=True)
    return _finish(ob, col, part, mat, slot, bevel, segments)

def cyl(name, col, part, r_top, r_bottom, depth, offset=(0, 0, 0), mat=None, slot="primary", verts=16, bevel=0.0, segments=2, rot=(0, 0, 0), scale=(1, 1, 1)):
    loc = PARTS[part] + Vector(offset)
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r_bottom, radius2=r_top, depth=depth, location=loc, rotation=[math.radians(a) for a in rot])
    ob = bpy.context.active_object; ob.name = name
    ob.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return _finish(ob, col, part, mat, slot, bevel, segments)

def sphere(name, col, part, radius, offset=(0, 0, 0), mat=None, slot="primary", scale=(1, 1, 1), segments=12, rings=8):
    loc = PARTS[part] + Vector(offset)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=radius, location=loc)
    ob = bpy.context.active_object; ob.name = name
    ob.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    bpy.ops.object.shade_smooth()
    return _finish(ob, col, part, mat, slot, 0, 0)

def cut(target, cutter):
    m = target.modifiers.new("Cut", "BOOLEAN"); m.object = cutter; m.operation = "DIFFERENCE"; m.solver = "EXACT"
    bpy.context.view_layer.objects.active = target
    bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.data.objects.remove(cutter, do_unlink=True)

def wedge(loc, size, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=[math.radians(a) for a in rot])
    ob = bpy.context.active_object
    ob.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    bpy.ops.object.transform_apply(scale=True)
    return ob
