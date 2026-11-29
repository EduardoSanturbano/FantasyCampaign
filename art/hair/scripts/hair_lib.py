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
    bsdf.inputs["Roughness"].default_value = 0.38
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def _catmull(pts, n):
    """Catmull-Rom through pts, resampled to n+1 points evenly spaced by arc length (uneven
    spacing put sharp bends on too few segments and folded the ribbons there)."""
    pts = [Vector(p) for p in pts]
    pts = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    segs = len(pts) - 3
    dense = []
    m = max(200, n * 8)
    for i in range(m + 1):
        t = i / m * segs
        k = min(int(t), segs - 1)
        u = t - k
        p0, p1, p2, p3 = pts[k:k + 4]
        dense.append(0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u
                            + (-p0 + 3 * p1 - 3 * p2 + p3) * u ** 3))
    acc = [0.0]
    for a, b in zip(dense, dense[1:]):
        acc.append(acc[-1] + (b - a).length)
    total = acc[-1] or 1.0
    out, j = [], 0
    for i in range(n + 1):
        target = total * i / n
        while j < len(acc) - 2 and acc[j + 1] < target:
            j += 1
        span = (acc[j + 1] - acc[j]) or 1.0
        out.append(dense[j].lerp(dense[j + 1], (target - acc[j]) / span))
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
            loop[uv_layer].uv = (((math.atan2(co.x, co.y) / math.pi + 1) * 2 % 1) * 0.5 / TONES, (5.35 - co.z) * 0.6)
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


# ---------------------------------------------------------------------------------------------
# Shell strands (anime-style hair modeling): thin, cupped like a leaf, very sharp tips.
# ---------------------------------------------------------------------------------------------
DOME_C = Vector((0, 0, 4.68))
DOME_R = Vector((0.78, 0.8, 0.76))  # puffier than the head: volume is the hair's identity


def dome_point(theta, phi, lift=0.0):
    """Point on the scalp dome. theta: 0 at the crown, ~1.57 at the equator. phi: 0 = front (-Y),
    +90 deg = +X side, 180 deg = back. lift pushes it outward (layers)."""
    s = math.sin(theta)
    d = Vector((s * math.sin(phi), -s * math.cos(phi), math.cos(theta)))
    return DOME_C + Vector((d.x * (DOME_R.x + lift), d.y * (DOME_R.y + lift), d.z * (DOME_R.z + lift)))


TONES = 4  # columns in hair_strands.png (see make_hair_texture.py)


def strand(name, col, mat, pts, width, *, thick=0.03, cup=0.3, swell=1.2, peak=0.25, taper_from=0.35,
           taper_pow=1.15, segs=12, across=5, out_hint=None, curl=0.0, tone=2, root_round=0.0, lean=0.0,
           chevron=0.0, fold=0.0):
    """A cupped ribbon following pts (root -> tip): convex side faces outward from the head,
    widest near `peak`, tapering from `taper_from` to a needle tip. curl bends the tip outward.
    root_round: fraction of the length over which the root opens from a point in a round arc
    (the outline leaves a point and comes back to it; no square cut at the top).
    lean: shifts the ribbon sideways off its spine mid-length, so the two edges curve differently
    (never one straight edge).
    chevron: if > 0, the cross-section is a V-folded plank (like a roof) instead of a smooth cup:
    a crease down the middle raised by chevron * half-width, even thickness, and sharp edges along
    the length, so the lock reads like folded paper, not a round tube (the anime hair technique)."""
    if fold:  # folded paper: two flat faces meeting at an angle of `fold` degrees
        chevron = chevron or 1.0
    if chevron:
        across = 3
    path = _catmull(pts, segs)
    bm = bmesh.new()
    rings = []
    prev_side = None
    for i, p in enumerate(path):
        t = i / segs
        tangent = (path[min(i + 1, segs)] - path[max(i - 1, 0)]).normalized()
        if out_hint:
            out = Vector(out_hint)
        elif p.z > 4.3:
            out = p - DOME_C
        else:
            out = Vector((p.x, p.y, 0))
        if out.length < 1e-4:
            out = Vector((0, 1, 0))
        out = (out - tangent * out.dot(tangent)).normalized()
        side = tangent.cross(out).normalized()
        if prev_side is not None and side.dot(prev_side) < 0:  # never flip between rings (twisted tips)
            side = -side
        prev_side = side
        if curl:
            p = p + out * curl * max(0.0, t - 0.6) ** 2
        grow = 1 + (swell - 1) * math.sin(math.pi * 0.5 * min(t / max(peak, 1e-3), 1))
        if t > taper_from:
            k = (t - taper_from) / (1 - taper_from)
            grow *= (1 - k) ** taper_pow
        if root_round > 0:
            r = min(t / root_round, 1.0)
            grow *= max(0.08, (1 - (1 - r) ** 2) ** 0.5)
        w = width * grow / 2
        th = thick * (0.4 + 0.6 * min(grow, 1.0))
        if lean:
            p = p + side * (width / 2 * lean * math.sin(math.pi * t))
        outer, inner = [], []
        if fold:
            # a sheet of paper folded down the middle: the ridge faces out, both wings slope back
            # toward the head at (180 - fold) / 2 degrees; even, thin thickness, closing at the tip
            b = math.radians((180 - fold) / 2)
            dir_r, dir_l = side * math.cos(b) - out * math.sin(b), -side * math.cos(b) - out * math.sin(b)
            n_r, n_l = side * math.sin(b) + out * math.cos(b), -side * math.sin(b) + out * math.cos(b)
            th_f = thick * min(1.0, 2.5 * w / max(width / 2, 1e-6))
            outer = [p + dir_l * w, p, p + dir_r * w]
            inner = [p + dir_r * w - n_r * th_f, p - out * (th_f / max(math.cos(b), 0.2)), p + dir_l * w - n_l * th_f]
            rings.append([bm.verts.new(v) for v in outer + inner])
            continue
        if chevron:
            crease = out * (chevron * w)
            outer = [p - side * w, p + crease, p + side * w]
            # thickness thins with the width and closes at the tip; a constant thickness left a
            # backward "fin" at the end of every lock that looked folded wherever the tip hooks
            th_c = thick * min(1.0, 2.5 * w / max(width / 2, 1e-6))
            inner = [p - side * (w * 0.9) - out * th_c, p + crease - out * th_c, p + side * (w * 0.9) - out * th_c]
            rings.append([bm.verts.new(v) for v in outer + list(reversed(inner))])
            continue
        for a in range(across):
            x = -1 + 2 * a / (across - 1)
            bulge = cup * w * (1 - x * x)
            outer.append(p + side * (x * w) + out * bulge)
            inner.append(p + side * (x * w * 0.92) + out * (bulge - th))
        rings.append([bm.verts.new(v) for v in outer + list(reversed(inner))])
    n = across * 2
    uv_layer = bm.loops.layers.uv.new("UVMap")
    for i in range(segs):
        for s in range(n):
            s2 = (s + 1) % n
            f = bm.faces.new((rings[i][s], rings[i][s2], rings[i + 1][s2], rings[i + 1][s]))
            u0, u1 = (tone + s / n) / TONES, (tone + (s + 1) / n) / TONES
            for loop, uv in zip(f.loops, ((u0, i / segs), (u1, i / segs), (u1, (i + 1) / segs), (u0, (i + 1) / segs))):
                loop[uv_layer].uv = uv
    if chevron:  # sharp along the length (crease and edges), smooth across the rings
        for i in range(segs):
            for s in range(n):
                e = bm.edges.get((rings[i][s], rings[i + 1][s]))
                if e:
                    e.smooth = False
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for poly in me.polygons:
        poly.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    ob.data.materials.append(mat)
    col.objects.link(ob)
    return ob


def fall_path(phi, *, theta0=0.18, leave=1.45, lift=0.0, tip_z=2.0, flare=1.15, back_y=0.66, front=False, sway=0.0):
    """Path for a lock rooted near the crown that runs over the dome along `phi`, leaves the head
    at polar angle `leave`, then falls. Back and side locks route behind the shoulders (y >= back_y);
    front locks (front=True) fall in front of the chest instead."""
    pts = [dome_point(theta0, phi, lift - 0.05), dome_point((theta0 + leave) * 0.5, phi, lift + 0.03),
           dome_point(leave, phi, lift + 0.05)]
    p = pts[-1]
    if tip_z >= p.z - 0.05:
        return pts
    x = p.x
    if front:
        # a "C" around the cheek: bow outward, then come back in toward the chest
        steps = [(x * 1.07, -0.82 - lift, max(tip_z + 0.7, 4.35)), (x * 1.03, -0.86 - lift, max(tip_z + 0.3, 3.9)),
                 (x * 0.9, -0.88 - lift, tip_z)]
    else:
        y_shoulder = max(p.y, back_y + lift) if p.z > 4.0 else back_y + lift
        z1 = min(p.z - 0.45, 4.0)
        steps = [(x * 1.05, y_shoulder, z1),
                 (x * (1 + (flare - 1) * 0.35) + sway, back_y + 0.1 + lift, z1 + (tip_z - z1) * 0.4),
                 (x * (1 + (flare - 1) * 0.75) - sway, back_y + 0.2 + lift, z1 + (tip_z - z1) * 0.75),
                 (x * flare + sway * 0.5, back_y + 0.26 + lift, tip_z)]
    return pts + [Vector(s) for s in steps if s[2] < p.z - 0.05]
