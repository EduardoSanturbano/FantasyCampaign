"""Hair building blocks (exec'd inside Blender by run_hair.py).

Coordinates match the outfit dummy: the R6 head is a 1.2 cube centered at HEAD (z 4.6), the
torso spans z 2..4 with its front at y -0.5 (front is -Y), arms sit at |x| 1..2.

A hair is a scalp cap plus many locks. A lock is a tube with a flattened lens cross-section that
follows a smooth path, widens a little, then tapers to a point. UV: u across, v root -> tip.
"""

import math

import bmesh
import bpy
from mathutils import Vector

HEAD = Vector((0, 0, 4.6))
HEAD_HALF = 0.6


def hair_collection(name):
    col = bpy.data.collections.get(name)
    if col:
        for ob in list(col.objects):
            bpy.data.objects.remove(ob, do_unlink=True)
    else:
        col = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(col)
    return col


def hair_material(name, rgb, texture_path):
    """Strand texture multiplied by the hair color (sRGB 0-255), like the in-game tint."""
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(texture_path), check_existing=True)
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    lin = [((c / 255) / 12.92 if c / 255 <= 0.04045 else (((c / 255) + 0.055) / 1.055) ** 2.4) for c in rgb]
    mix.inputs["A"].default_value = (*lin, 1)
    nt.links.new(tex.outputs["Color"], mix.inputs["B"])
    nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.55
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def _catmull(pts, n):
    pts = [Vector(p) for p in pts]
    pts = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    out = []
    segs = len(pts) - 3
    for i in range(n + 1):
        t = i / n * segs
        k = min(int(t), segs - 1)
        u = t - k
        p0, p1, p2, p3 = pts[k:k + 4]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u
                          + (-p0 + 3 * p1 - 3 * p2 + p3) * u ** 3))
    return out


def lock(name, col, mat, pts, width, thick, *, swell=1.15, taper_from=0.6, tip=0.0, segs=14, sides=6,
         out_hint=None, twist=0.0, taper_pow=1.4, peak=0.3):
    """One strand clump.
    pts: path control points root -> tip. width/thick: at the root.
    swell: how much it widens around the middle. taper_from: t where it starts to taper to `tip`.
    out_hint: direction the flat side faces (defaults to away from the head's vertical axis)."""
    path = _catmull(pts, segs)
    bm = bmesh.new()
    rings = []
    uv_rows = []
    for i, p in enumerate(path):
        t = i / segs
        tangent = (path[min(i + 1, segs)] - path[max(i - 1, 0)]).normalized()
        out = Vector(out_hint) if out_hint else Vector((p.x - HEAD.x, p.y - HEAD.y, 0))
        if out.length < 1e-4:
            out = Vector((0, 1, 0))
        out = (out - tangent * out.dot(tangent)).normalized()
        side = tangent.cross(out).normalized()
        if twist:
            a = twist * t
            side, out = side * math.cos(a) + out * math.sin(a), out * math.cos(a) - side * math.sin(a)
        # width profile: swell in the middle, taper to a point at the tip
        grow = 1 + (swell - 1) * math.sin(math.pi * 0.5 * min(t / max(peak, 1e-3), 1))
        if t > taper_from:
            k = (t - taper_from) / (1 - taper_from)
            grow *= (1 - k) ** taper_pow * (1 - tip) + tip
        w, th = width * grow / 2, thick * (0.35 + 0.65 * min(grow, 1.0)) / 2
        ring = []
        for s in range(sides):
            a = 2 * math.pi * s / sides
            c, sn = math.cos(a), math.sin(a)
            lens = math.copysign(abs(sn) ** 0.75, sn)  # pointed edges, full belly
            ring.append(bm.verts.new(p + side * (c * w) + out * (lens * th)))
        rings.append(ring)
    uv_layer = bm.loops.layers.uv.new("UVMap")
    for i in range(segs):
        for s in range(sides):
            s2 = (s + 1) % sides
            f = bm.faces.new((rings[i][s], rings[i][s2], rings[i + 1][s2], rings[i + 1][s]))
            uvs = ((s / sides, i / segs), ((s + 1) / sides, i / segs), ((s + 1) / sides, (i + 1) / segs), (s / sides, (i + 1) / segs))
            for loop, uv in zip(f.loops, uvs):
                loop[uv_layer].uv = uv
    bm.faces.new(list(reversed(rings[0])))  # close the root
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for poly in me.polygons:
        poly.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    ob.data.materials.append(mat)
    col.objects.link(ob)
    return ob


def scalp(name, col, mat, *, size=(1.36, 1.4, 1.38), center_z=4.7, hairline_z=4.98, front_y=-0.22, side_low_z=4.2):
    """Rounded cap over the head; open over the face below the hairline and under the jaw."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=7, use_grid_fill=True)
    for v in bm.verts:  # cube -> dome (mostly spherical, a hint of the blocky head)
        d = v.co.copy()
        v.co = d * 0.5 * 0.25 + d.normalized() * 0.5 * 0.9
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])) + Vector((0, 0, center_z))
    kill = []
    for f in bm.faces:
        c = f.calc_center_median()
        if c.z < side_low_z:
            kill.append(f)
        elif c.y < front_y and c.z < hairline_z:
            kill.append(f)
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    uv_layer = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for loop in f.loops:
            co = loop.vert.co
            loop[uv_layer].uv = ((math.atan2(co.x, co.y) / math.pi + 1) * 2, (5.35 - co.z) * 0.6)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for poly in me.polygons:
        poly.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    ob.data.materials.append(mat)
    s = ob.modifiers.new("Thickness", "SOLIDIFY")
    s.thickness = 0.04
    s.offset = 1
    col.objects.link(ob)
    return ob
