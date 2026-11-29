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
           chevron=0.0, fold=0.0, edge_wave=0.0, edge_wave_from=0.5, edge_waves=1.0, root_v=False,
           taper_s=False, dip=0.0, dip_at=0.5, width_profile=None):
    """A cupped ribbon following pts (root -> tip): convex side faces outward from the head,
    widest near `peak`, tapering from `taper_from` to a needle tip. curl bends the tip outward.
    root_round: fraction of the length over which the root opens from a point in a round arc
    (the outline leaves a point and comes back to it; no square cut at the top).
    width_profile: a function t (0 root .. 1 tip) -> width multiplier that replaces swell, taper,
    dip and root rounding entirely (e.g. a full-length peanut).
    out_hint: the direction the lock's ridge faces (default: away from the head); a vector, or a
    function (p, t) -> vector, e.g. to face away from a sheet the lock is glued into.
    taper_s: the narrowing follows an S (smoothstep) so the tip closes inside an S movement.
    dip: a small narrowing (depression) of the width around dip_at, e.g. where an S begins.
    root_v: the root opens in straight lines from the point (a V, like an arrow tip) instead of a
    round arc (a U).
    lean: shifts the ribbon sideways off its spine mid-length, so the two edges curve differently
    (never one straight edge).
    edge_wave: both edges undulate as mirror images from `edge_wave_from` on (width swells and
    pinches), so a lock on the symmetry axis shows an S from the back while staying symmetric.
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
        if callable(out_hint):   # per point: out_hint(p, t) -> the direction the lock faces
            out = Vector(out_hint(p, t))
        elif out_hint:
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
            grow *= (1 - k * k * (3 - 2 * k)) if taper_s else (1 - k) ** taper_pow
        if dip and not width_profile:
            grow *= 1 - dip * math.exp(-((t - dip_at) / 0.07) ** 2)
        if width_profile:
            grow = width_profile(t)
        if edge_wave and t > edge_wave_from:
            k = (t - edge_wave_from) / (1 - edge_wave_from)
            grow *= 1 + edge_wave * math.sin(2 * math.pi * edge_waves * k)
        if root_round > 0 and not width_profile:
            r = min(t / root_round, 1.0)
            grow *= max(0.03, r) if root_v else max(0.08, (1 - (1 - r) ** 2) ** 0.5)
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


# =============================================================================================
# APPROVED BUILDERS (use these). Everything above is the low-level lock/strand machinery; the
# functions below encode what the user taught step by step (see ../notes.md).
# =============================================================================================
import random as _random

# --- the rounded Roblox R6 head (centre z 4.6, 1.2 tall): round in plan, rounded square in profile
HEAD_C, HEAD_R, HEAD_P = 4.6, 0.6, 3.2
LOCK_W, FOLD = 0.2, 115  # the reference lock: ~0.2 wide, a sheet of paper folded at ~115 degrees


def wing_gap(width=LOCK_W, fold=FOLD):
    """Ridge distance from the skin so the folded wings (which slope back toward the head) clear it."""
    return width / 2 * math.sin(math.radians((180 - fold) / 2)) + 0.035


GAP = wing_gap()


def head_point(theta_deg, phi_deg, gap=GAP):
    """Point on the real head surface. theta: 0 top, 90 middle of the face, >90 below.
    phi: 0 front (-Y), +90 the character's right (+X), 180 back. Pushed out along the normal."""
    t, f = math.radians(theta_deg), math.radians(phi_deg)
    s, c = math.sin(t), math.cos(t)
    rho = HEAD_R * abs(s) ** (2 / HEAD_P)
    z = HEAD_R * math.copysign(abs(c) ** (2 / HEAD_P), c)
    n_rho = abs(rho / HEAD_R) ** (HEAD_P - 1)
    n_z = math.copysign(abs(z / HEAD_R) ** (HEAD_P - 1), z)
    nl = math.hypot(n_rho, n_z) or 1.0
    rho += gap * n_rho / nl
    z += gap * n_z / nl
    return Vector((rho * math.sin(f), -rho * math.cos(f), z + HEAD_C))


# --- the hair's outer surface is a ROUND DOME (the head is flat-topped; following it = square look)
HAIR_DOME_C = Vector((0, 0, 4.6))
HAIR_DOME_R = Vector((0.78, 0.8, 0.76))


def round_out(p, gap=GAP):
    """Place p exactly on the round hair dome along its direction from the dome centre."""
    d = p - HAIR_DOME_C
    r = Vector((HAIR_DOME_R.x + gap * 0.3, HAIR_DOME_R.y + gap * 0.3, HAIR_DOME_R.z + gap * 0.3))
    k = (d.x / r.x) ** 2 + (d.y / r.y) ** 2 + (d.z / r.z) ** 2
    return HAIR_DOME_C + d / math.sqrt(k) if k > 0 else p


def ref_lock(name, col, mat, pts, width=LOCK_W, *, taper_from=0.18, thick=0.016, segs=40, tone=2,
             root_round=0.05):
    """The approved lock: folded paper, thin, one gentle curve (given by pts), tapering from early."""
    return strand(name, col, mat, pts, width, thick=thick, fold=FOLD, swell=1.0, peak=0.05,
                  taper_from=taper_from, taper_pow=0.85, segs=segs, root_round=root_round, tone=tone)


# --- FRINGE: two mirrored blocks from the centre part, locks in order, tips along the block edge
# (root angle, tip angle, tip theta, tone), inner -> outer. 7 per block = calm masculine fringe;
# ~5 per block is the recommended feminine start; more locks = messier.
FRINGE_CALM_7 = [(2, 5, 89, 3), (6, 12, 90, 2), (10, 19, 91, 1), (14, 26, 92, 2), (18, 33, 93, 3),
                 (22, 40, 95, 1), (26, 48, 97, 2)]
_FRINGE_THETAS = [6, 28, 50, 68, 84, 96]


def fringe(col, mat, prefix="Fringe", block=FRINGE_CALM_7, gap=GAP):
    for s in (-1, 1):
        side = "L" if s < 0 else "R"
        for k, (pr, pt, te, tone) in enumerate(block):
            thetas = [th for th in _FRINGE_THETAS if th < te - 5] + [te]  # the path only descends
            n = len(thetas)
            pts = []
            for j, th in enumerate(thetas):
                t = j / (n - 1)
                phi = pr + (pt - pr) * math.sin(math.pi / 2 * t)  # curvature fades toward the tip
                pts.append(head_point(th, s * phi, gap + 0.012 * (k % 3)))
            ref_lock(f"{prefix}_{side}{k}", col, mat, pts, tone=tone)


# --- SIDE LOCKS at the front corners of the face (not the sides of the head)
# style "wavy": a parenthesis arc with a bulge mid-way (reads wavy); "straight": one smooth arc.
# Each: (phi at top, phi at the face corner, tip z, bulge, forward y, width, extra gap, tone)
SIDE_WAVY = [(26, 42, 3.72, 0.15, -0.66, 0.3, 0.03, 1), (32, 52, 3.98, 0.11, -0.6, 0.28, 0.015, 2)]
SIDE_STRAIGHT = [(26, 42, 3.78, 0.0, -0.66, 0.3, 0.03, 1)]


def side_locks(col, mat, prefix="Side", locks=SIDE_WAVY, gap=GAP):
    for s in (-1, 1):
        side = "L" if s < 0 else "R"
        for k, (ptop, pcorner, tip_z, bow, front_y, width, extra, tone) in enumerate(locks):
            g = gap + extra
            pts = [head_point(6, s * ptop * 0.4, g), head_point(28, s * ptop, g),
                   head_point(52, s * (ptop + pcorner) / 2, g), head_point(72, s * pcorner, g),
                   head_point(88, s * pcorner, g)]
            start = pts[-1]
            for j in range(1, 5):
                t = j / 4
                if bow:   # out over the cheek, then clearly back in (wavy)
                    x = start.x + s * bow * math.sin(math.pi * t) - s * 0.16 * t ** 1.5
                else:     # one smooth arc easing inward (straight hair)
                    x = start.x - s * 0.08 * t ** 2
                pts.append(Vector((x, start.y + (front_y - start.y) * t, start.z + (tip_z - start.z) * t)))
            strand(f"{prefix}_{side}{k}", col, mat, pts, width, thick=0.016, fold=FOLD, swell=1.0, peak=0.05,
                   taper_from=0.22, taper_pow=0.85, segs=48, root_round=0.05, tone=tone)


# --- LONG BACK: wider locks from the shared root at the top, on the round dome, then one soft
# convex arc (swell, then close) behind the back; full width until the tips (taper ~ last 15%).
HANG_Y = 0.7
BACK_LONG = [(112, 2.15, 0.32, 2), (124, 2.05, 0.34, 1), (136, 1.98, 0.34, 3), (148, 1.92, 0.34, 2),
             (160, 1.88, 0.34, 1)]               # (phi, tip z, width, tone) per side; past the waist
EARS_LONG = [(66, 2.6, 0.3, 2), (78, 2.5, 0.32, 3), (90, 2.4, 0.32, 1), (101, 2.3, 0.32, 2)]
CENTRE_LONG = (1.85, 0.34, 3)


def _hanging_lock(name, col, mat, phi, tip_z, width, gap, tip_curl, tone, *, behind=True, bulge=0.16,
                  close=0.2, volume=0.1, leave_theta=90):
    head = [round_out(head_point(th, phi, gap + volume * math.sin(math.pi * min(th, 90) / 120)), gap)
            for th in (0.5, 22, 42, 62, 78, leave_theta)]
    leave = head[-1]
    y_end = max(leave.y, HANG_Y) if behind else leave.y + 0.05

    def arc(f):  # one soft convex arc: no S
        x = leave.x * (1.0 + bulge * math.sin(math.pi * f) - close * f)
        y = leave.y + (y_end - leave.y) * math.sin(math.pi / 2 * f)
        return Vector((x, y, leave.z + (tip_z - leave.z) * f))

    pts = head + [arc(f) for f in (0.2, 0.4, 0.6, 0.8)]
    end = arc(1.0)
    end.x += tip_curl
    end.z += 0.04
    pts.append(end)
    strand(name, col, mat, pts, width, thick=0.02, fold=FOLD, swell=1.0, peak=0.05, taper_from=0.86,
           taper_pow=1.0, segs=72, root_round=0.012, tone=tone)


def long_back(col, mat, prefix="Back", back=BACK_LONG, ears=EARS_LONG, centre=CENTRE_LONG, gap=GAP):
    tz, w, tone = centre
    _hanging_lock(f"{prefix}_C", col, mat, 180, tz, w, gap + 0.02, 0.0, tone)
    for s in (-1, 1):
        side = "L" if s < 0 else "R"
        for k, (phi, tz, w, tone) in enumerate(back):
            _hanging_lock(f"{prefix}_{side}{k}", col, mat, s * phi, tz, w, gap + 0.012 * ((k + 1) % 3),
                          -s * (0.03 + 0.01 * k), tone)
        for k, (phi, tz, w, tone) in enumerate(ears):  # over the ears; may pass into the arm
            _hanging_lock(f"{prefix}_Ear{side}{k}", col, mat, s * phi, tz, w, gap + 0.012 * (k % 3), -s * 0.03,
                          tone, behind=False, bulge=0.03, close=0.12)


def root_cover(col, mat, prefix="Root", gap=GAP):
    """One short lock over the shared root, closing the slit between fringe roots and back roots."""
    strand(f"{prefix}_Cover", col, mat, [head_point(0.5, 180, gap + 0.03), head_point(6, 0, gap + 0.035),
                                         head_point(16, 0, gap + 0.03)],
           0.2, thick=0.016, fold=FOLD, swell=1.1, peak=0.5, taper_from=0.55, taper_pow=1.0, segs=12, tone=2)


# --- WAVY STYLE (style B in notes.md) ----------------------------------------------------------
WAVY_FOLD = 150  # less folded than the straight style's 115


def wavy_back_lock(col, mat, name, phi, width, tip_z, root_theta=30, *, wave=0.26, tone=2):
    """APPROVED wavy back lock (see notes.md, style B). phi 180 = the centre lock (symmetric peanut,
    S in depth from the waist); other phi = an edge lock (sideways S kept after a dip)."""
    MAT = mat
    gap = wing_gap(width, WAVY_FOLD) + 0.02
    head = [round_out(head_point(th, phi, gap + 0.1 * math.sin(math.pi * min(th, 90) / 120)), gap)
            for th in [root_theta + (90 - root_theta) * k for k in (0, 0.25, 0.5, 0.72, 0.88, 1.0)]]
    leave = head[-1]
    y_end = max(leave.y, HANG_Y)

    on_axis = abs(phi) >= 179
    toward_centre = -1 if leave.x > 0 else 1

    def smooth(k):
        k = min(max(k, 0.0), 1.0)
        return k * k * (3 - 2 * k)

    def path(f, pinch):
        x = leave.x * (1.0 + 0.12 * math.sin(math.pi * f) - 0.15 * f)
        y = leave.y + (y_end - leave.y) * math.sin(math.pi / 2 * f)
        if f > pinch:
            k = (f - pinch) / (1 - pinch)
            s = math.sin(math.pi * min(k / 0.9, 1.0))        # out, then back in (the S, seen from the side)
            flick = max(0.0, (k - 0.85) / 0.15) ** 2          # the tip turns outward at the very end
            if on_axis:
                y += wave * (0.9 * s + 0.6 * flick)
            else:
                x += toward_centre * wave * s * 0.8
                y += wave * 0.4 * flick
        return Vector((x, y, leave.z + (tip_z - leave.z) * f))

    def build(pinch):
        return head + [path(i / 16, pinch) for i in range(1, 17)]

    def lengths(pts):
        h = sum((b - a).length for a, b in zip(head, head[1:]))
        f = sum((b - a).length for a, b in zip(pts[len(head) - 1:], pts[len(head):]))
        return h, f

    if on_axis:
        # the waist of the peanut, and the start of the S, sit at EXACTLY half of the whole lock
        pts = build(0.5)
        h, fl = lengths(pts)
        pinch = (0.5 * (h + fl) - h) / fl
        pts = build(pinch)
        h, fl = lengths(pts)
        pinch = (0.5 * (h + fl) - h) / fl
        pts = build(pinch)

        def peanut(t):  # rounded from root to tip: two lobes and a waist at t = 0.5
            return math.sin(math.pi * t) ** 0.55 * (1 - 0.34 * math.exp(-((t - 0.5) / 0.11) ** 2))

        strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, width_profile=peanut,
               segs=120, tone=tone)
    else:  # the edge lock: unchanged
        pts = build(0.5)
        h, fl = lengths(pts)
        pinch_t = (h + fl * 0.5) / (h + fl)
        strand(name, col, MAT, pts, width, thick=0.022, fold=WAVY_FOLD, swell=1.0, peak=0.05,
               taper_from=0.88, taper_pow=1.0, dip=0.32, dip_at=pinch_t,
               segs=110, root_round=0.12, root_v=True, tone=tone)

