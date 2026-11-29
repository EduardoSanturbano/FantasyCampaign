"""Practice P1, stage 1 (short part) of a twin-tail hairstyle, built from scratch.

Reading of the reference: a centre part from front to back; everything on top is combed sideways
from the part toward two tail roots high on the back sides of the head (the grooves converge
there); pointed bangs with the centre lock dropping between the eyes; long side locks down to
the chin; a short, tucked nape. Stage 2 (the tails) is added later from the tail roots."""

import math
import random

from mathutils import Vector

rnd = random.Random("P1")
col = hair_collection("H_P1")
mat = MAT  # set by run_hair.py
D = math.radians

TAIL_THETA, TAIL_PHI = 0.95, D(118)  # tail roots: high on the back sides of the head


def dir_of(theta, phi):
    s = math.sin(theta)
    return Vector((s * math.sin(phi), -s * math.cos(phi), math.cos(theta)))


def on_dome(direction, lift):
    d = direction.normalized()
    return DOME_C + Vector((d.x * (DOME_R.x + lift), d.y * (DOME_R.y + lift), d.z * (DOME_R.z + lift)))


def dome_arc(a, b, n=5, lift0=0.0, lift1=0.04, bulge=0.03):
    """Points along the dome from direction a to direction b (slerp), rising slightly (lift)
    with a little extra in the middle so the lock arches over the skull instead of cutting in."""
    pts = []
    for i in range(n):
        t = i / (n - 1)
        d = a.lerp(b, t)  # good enough for the short arcs here; on_dome re-projects
        pts.append(on_dome(d, lift0 + (lift1 - lift0) * t + bulge * math.sin(math.pi * t)))
    return pts


scalp("H_P1_Scalp", col, mat)

# --- Combed top: one continuous grooved sheet per side, from the centre part into the tail root.
# Separate locks converging on one point cross each other and flicker; a sheet with sculpted
# grooves (strand ridges that merge as they near the root) reads smooth, like the reference.
import bmesh  # noqa: E402

N_ALONG, N_TO_ROOT, GROOVES = 40, 14, 11


def combed_sheet(name, s):
    root = dir_of(TAIL_THETA, s * TAIL_PHI)
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    grid = []
    for i in range(N_ALONG + 1):
        u = -1 + 2 * i / N_ALONG  # -1 front hairline .. +1 back of the crown
        part = dir_of(u * -0.98, 0) if u < 0 else dir_of(u * 1.3, math.pi)
        part = (part + Vector((s * 0.015, 0, 0))).normalized()
        row = []
        for j in range(N_TO_ROOT + 1):
            t = j / N_TO_ROOT
            d = part.lerp(root, t).normalized()
            ridge = abs(math.sin(math.pi * GROOVES * i / N_ALONG)) ** 0.6 * (1 - t) ** 0.7
            lift = 0.02 + 0.05 * math.sin(math.pi * t) * 0.8 + 0.035 * t + 0.022 * ridge
            row.append(bm.verts.new(on_dome(d, lift)))
        grid.append(row)
    for i in range(N_ALONG):
        for j in range(N_TO_ROOT):
            f = bm.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]))
            # tone column 2, u across the strands, v from the part (root of the hair) to the tail
            for loop, (a, b) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                loop[uv_layer].uv = ((2 + (a % 4) / 8) / TONES, b / N_TO_ROOT * 0.55)
    # face away from the dome centre on both sides
    for f in bm.faces:
        if f.normal.dot(f.calc_center_median() - DOME_C) < 0:
            f.normal_flip()
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for poly in me.polygons:
        poly.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    ob.data.materials.append(mat)
    sol = ob.modifiers.new("Thickness", "SOLIDIFY")
    sol.thickness = 0.03
    sol.offset = -1  # grows inward from the outer surface
    col.objects.link(ob)


for s in (-1, 1):
    combed_sheet(f"H_P1_Top{'L' if s < 0 else 'R'}", s)

def face_y(x, gap=0.08):
    """y of the front of the (rounded) head at height ~4.8, plus a gap so locks float over it."""
    k = min(abs(x) / 0.74, 0.99)
    return -0.62 * (1 - k ** 3) ** (1 / 3) - gap


# --- Bangs: down to the eyes, sweeping sideways away from a part just right of centre -------------
PART_DEG = 4
BANGS = [(-42, 0.24), (-32, 0.28), (-21, 0.3), (-10, 0.28), (0, 0.24), (10, 0.28), (21, 0.3), (32, 0.28), (42, 0.24)]
for i, (deg, w) in enumerate(BANGS):
    away = 1 if deg >= PART_DEG else -1
    d = abs(deg - PART_DEG) / 46                     # 0 at the part .. 1 at the temple
    tip_z = 4.6 + 0.2 * d + rnd.uniform(-0.03, 0.03)  # centre ones drop between the eyes
    sweep = away * (0.05 + 0.26 * d)                 # outer locks sweep toward the temples
    phi = D(deg)
    p0, p1, p2 = dome_point(0.32, phi, -0.03), dome_point(0.78, phi, 0.05), dome_point(1.1, phi, 0.07)
    mid_x = p2.x + sweep * 0.35
    mid = Vector((mid_x, face_y(mid_x), (p2.z + tip_z) / 2 + 0.04))
    tip_x = p2.x + sweep
    tip = Vector((tip_x, face_y(tip_x, 0.06), tip_z))
    strand(f"H_P1_Bang{i}", col, mat, [p0, p1, p2, mid, tip], w, thick=0.03, cup=0.4, peak=0.3,
           taper_from=0.45, segs=12, curl=0.05, tone=rnd.randint(2, 3))

# --- Side locks: from the bang line at the temples, hanging beside the cheeks past the chin ---------
for s in (-1, 1):
    for k, (deg, x, tip_z, w) in enumerate(((50, 0.6, 3.7, 0.3), (60, 0.7, 3.95, 0.26))):
        pts = [dome_point(0.42, D(s * deg), -0.02), dome_point(1.05, D(s * (deg + 4)), 0.08),
               Vector((s * x, -0.44 + 0.06 * k, 4.62)), Vector((s * (x - 0.02), -0.5 + 0.06 * k, 4.2)),
               Vector((s * (x - 0.04), -0.66 + 0.04 * k, tip_z))]
        strand(f"H_P1_Side{'L' if s < 0 else 'R'}{k}", col, mat, pts, w, thick=0.03, cup=0.38, peak=0.3,
               taper_from=0.5, segs=14, out_hint=(s * 0.35, -1, 0), tone=(2, 1)[k])

# --- Nape: short locks tucked in under the tail roots ----------------------------------------------
for i in range(9):
    deg = 140 + 80 * i / 8 + rnd.uniform(-4, 4)
    top = dome_point(1.25, D(deg), 0.02)
    strand(f"H_P1_Nape{i}", col, mat, [top, dome_point(1.6, D(deg), 0.05), Vector((top.x * 0.85, 0.72, 4.12))],
           rnd.uniform(0.28, 0.34), thick=0.03, cup=0.3, peak=0.3, taper_from=0.45, segs=8, curl=-0.05,
           tone=rnd.randint(0, 1))
print("HAIR", len(col.objects), "objects")
