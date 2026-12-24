"""Dragonborn horns, run as a style script through the hair kit (R6 dummy with the rounded head,
preview sheet):

    blender -b --python .claude/skills/roblox-anime-hair/kit/run_hair.py -- art/races/dragon_horns.py Horns_Dragon study

Head: rounded 1.2 cube centered at (0, 0, 4.6), front is -Y, the character's right is +X.
Two main horns rise from the top of the head and sweep back, curling slightly down at the tips;
a smaller pair grows behind the temples. Each horn is a ridged, tapering tube (ring segments read
as horn growth). Not skin colored: horn material, set in game.
"""

import bmesh
from mathutils import Vector

SIDES = 8
horn_mat = bpy.data.materials.new("Horn")
horn_mat.use_nodes = True
next(n for n in horn_mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.12, 0.09, 0.07, 1)


def bezier(p0, p1, p2, p3, t):
    u = 1 - t
    return p0 * u ** 3 + p1 * 3 * u * u * t + p2 * 3 * u * t * t + p3 * t ** 3


def horn(name, pts, r_root, rings=14, ridge=0.12, flatten=0.8):
    """Tube along a cubic bezier; radius tapers to a point, with a ridge bump every ring."""
    p0, p1, p2, p3 = [Vector(p) for p in pts]
    bm = bmesh.new()
    loops = []
    prev_n = None
    for i in range(rings + 1):
        t = i / rings
        c = bezier(p0, p1, p2, p3, t)
        tangent = (bezier(p0, p1, p2, p3, min(t + 0.01, 1)) - bezier(p0, p1, p2, p3, max(t - 0.01, 0))).normalized()
        n = prev_n if prev_n else Vector((0, 0, 1)).cross(tangent).normalized()
        n = (n - n.dot(tangent) * tangent).normalized()   # parallel transport, no twist
        prev_n = n
        b = tangent.cross(n).normalized()
        taper = (1 - t) ** 0.85
        bump = 1 + ridge * (1 if i % 2 == 0 else 0) * (1 - t * 0.7)
        r = r_root * taper * bump + 0.004
        loop = []
        for k in range(SIDES):
            a = 2 * math.pi * k / SIDES
            loop.append(bm.verts.new(c + n * math.cos(a) * r + b * math.sin(a) * r * flatten))
        loops.append(loop)
    for i in range(rings):
        for k in range(SIDES):
            j = (k + 1) % SIDES
            bm.faces.new((loops[i][k], loops[i][j], loops[i + 1][j], loops[i + 1][k]))
    bm.faces.new(list(reversed(loops[0])))
    tip = bm.verts.new(p3 + (p3 - p2).normalized() * 0.03)
    for k in range(SIDES):
        bm.faces.new((loops[-1][k], loops[-1][(k + 1) % SIDES], tip))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    col.objects.link(ob)
    me.materials.append(horn_mat)
    for p in me.polygons:
        p.use_smooth = True
    return ob


for s in (1, -1):
    side = "R" if s > 0 else "L"
    # main horn: rooted in the top of the head, rising and leaning out, then sweeping back with a
    # slight downward curl at the tip (reads from the front as well as from the side)
    horn(f"Horn_{side}", [(0.3 * s, 0.0, 4.98), (0.44 * s, 0.12, 5.55), (0.6 * s, 0.62, 5.72), (0.62 * s, 1.02, 5.48)],
         0.2, rings=12, ridge=0.12)
    # short thick spike behind the temple, pointing back and a little out
    horn(f"HornSmall_{side}", [(0.5 * s, 0.14, 4.68), (0.66 * s, 0.32, 4.74), (0.74 * s, 0.48, 4.72), (0.78 * s, 0.6, 4.64)],
         0.11, rings=6, ridge=0.12)
