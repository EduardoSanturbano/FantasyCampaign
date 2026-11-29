"""Feminine R6 torso (Roblox "Roblox Girl" torso, asset 48474356) as a width/depth profile,
measured by raycasting its mesh in Studio. Values are relative to the 2 x 1 block torso:
(height from torso center, width factor, depth factor).

Provides:
  hourglass_factors(h)        -> (kx, ky) at a height relative to the torso center
  conform_to_hourglass(ob)    -> squeezes a Torso-attached clothing piece to follow the shape
  build_feminine_dummy()      -> R6 dummy whose torso has the hourglass shape
"""

import bpy, bmesh, math
from mathutils import Matrix, Vector, Euler

PROFILE = [
    (-1.0, 0.947, 0.900), (-0.9, 0.985, 0.977), (-0.8, 0.941, 0.931), (-0.7, 0.898, 0.887),
    (-0.6, 0.855, 0.841), (-0.5, 0.812, 0.796), (-0.4, 0.769, 0.750), (-0.3, 0.725, 0.705),
    (-0.2, 0.720, 0.699), (-0.1, 0.761, 0.743), (0.0, 0.801, 0.786), (0.1, 0.842, 0.830),
    (0.2, 0.882, 0.873), (0.3, 0.922, 0.917), (0.4, 0.963, 0.960), (0.5, 1.0, 1.0),
    (0.9, 1.0, 1.0), (1.0, 0.949, 0.889),
]
TORSO_CENTER_Z = 3.0


def hourglass_factors(h):
    if h <= PROFILE[0][0]:
        # below the torso (hip flaps, hems): ease back to the full block width
        t = min(1.0, (PROFILE[0][0] - h) / 0.15)
        kx = PROFILE[1][1] + (1.0 - PROFILE[1][1]) * t
        return kx, kx
    if h >= PROFILE[-1][0]:
        return 1.0, 1.0  # collars and anything above the shoulders keep their size
    for (h0, x0, y0), (h1, x1, y1) in zip(PROFILE, PROFILE[1:]):
        if h0 <= h <= h1:
            t = (h - h0) / (h1 - h0)
            return x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
    return 1.0, 1.0


def conform_to_hourglass(ob):
    """Scale the piece's vertices, in world space, by the torso profile at their height.
    The very bottom of the torso (the narrow -1.0 row) is skipped so hems stay wide."""
    world = Matrix.Translation(ob.location) @ ob.rotation_euler.to_matrix().to_4x4()
    inverse = world.inverted()
    me = ob.data
    for v in me.vertices:
        w = world @ v.co
        h = w.z - TORSO_CENTER_Z
        kx, ky = hourglass_factors(h if h > -0.95 else -1.2)
        w.x *= kx
        w.y *= ky
        v.co = inverse @ w
    me.update()


def build_feminine_dummy():
    """Copy of R6_Dummy whose torso follows the hourglass profile."""
    name = "R6_Dummy_F"
    col = bpy.data.collections.get(name)
    if col:
        for ob in list(col.objects):
            bpy.data.objects.remove(ob, do_unlink=True)
    else:
        col = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(col)
    src = bpy.data.collections["R6_Dummy"]
    for ob in src.objects:
        if ob.name == "Dummy_Torso":
            continue
        c = ob.copy(); c.data = ob.data; c.name = ob.name + "_F"
        col.objects.link(c)
    # Lofted torso: one rounded-rectangle ring per profile row
    bm = bmesh.new()
    rings = []
    corner = 0.12
    for h, kx, ky in PROFILE:
        hw, hd = 1.0 * kx, 0.5 * ky
        ring = []
        for cx, cy, a0 in ((hw - corner, hd - corner, 0), (-hw + corner, hd - corner, 90), (-hw + corner, -hd + corner, 180), (hw - corner, -hd + corner, 270)):
            for s in range(4):
                a = math.radians(a0 + s * 30)
                ring.append(bm.verts.new((cx + corner * math.cos(a), cy + corner * math.sin(a), TORSO_CENTER_Z + h)))
        rings.append(ring)
    for r0, r1 in zip(rings, rings[1:]):
        n = len(r0)
        for i in range(n):
            bm.faces.new((r0[i], r0[(i + 1) % n], r1[(i + 1) % n], r1[i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    me = bpy.data.meshes.new("Dummy_Torso_F")
    bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new("Dummy_Torso_F", me)
    ob.data.materials.append(bpy.data.materials["Dummy_Skin"])
    for p in me.polygons:
        p.use_smooth = False
    col.objects.link(ob)
    return col
