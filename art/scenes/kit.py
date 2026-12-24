"""What the scene props' scripts share (sacro.py, anoes.py, ninho.py, mata.py): simple faceted
shapes in studs (Z up, a piece's front toward -Y, its foot at its own origin), one mesh per
"<Prop>__<Mat>", the export with the anchors and a picture of every piece.

    blender -b --python sacro.py        export/Sacro.glb and out/Sacro_*.png

The game: upload the .glb as a Model, load it as FC_<Set> and run import_scenes.luau
(-> ServerStorage/SceneProps/<Prop>); server/SceneKit places the pieces.
Blender (x, y, z) is the game's (x, z, -y) when a piece faces south (+Z).
"""
import math
import random
from contextlib import contextmanager
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

HERE = Path(__file__).resolve().parent
TAU = math.tau
rng = random.Random(7)

# preview colours (sRGB); the game's looks are in import_scenes.luau
COLORS = {
    "Stone": (128, 124, 118), "Dark": (74, 70, 68), "Pale": (176, 170, 158), "Brick": (104, 96, 90),
    "Hole": (16, 14, 14), "Iron": (62, 62, 68), "Steel": (150, 154, 162), "Bronze": (166, 122, 62), "Brass": (214, 172, 92),
    "Patina": (104, 128, 108), "Wood": (112, 78, 50), "Timber": (70, 48, 34), "Plank": (134, 98, 62),
    "Wax": (232, 222, 194), "Flame": (255, 176, 70), "Ember": (255, 110, 34), "Lava": (255, 104, 30),
    "Cloth": (92, 92, 98), "Red": (128, 40, 34), "Ash": (150, 147, 142), "Bone": (218, 206, 178), "Copper": (196, 108, 62),
    "Rock": (112, 102, 92), "Basalt": (60, 52, 52), "Snow": (232, 238, 246), "Scale": (138, 40, 32), "Belly": (196, 120, 72),
    "Spike": (66, 24, 24), "Scar": (226, 150, 128), "Eye": (255, 206, 60), "Window": (255, 188, 96), "Rune": (120, 200, 255),
    "RuneOff": (92, 104, 112), "Paper": (232, 218, 186), "Leather": (96, 56, 36), "Bark": (214, 206, 190), "BarkDark": (92, 66, 46),
    "Leaf": (128, 178, 112), "Leaf2": (168, 206, 134), "Moss": (96, 120, 62), "Pine": (52, 82, 62), "Glow": (190, 255, 220),
    "Flower": (196, 170, 255), "Coal": (34, 32, 34), "Gold": (232, 184, 78), "Mortar": (92, 74, 58),
}
meshes = {}
prop = ""
_stack = [Matrix.Identity(4)]


def start():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)


@contextmanager
def at(loc=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    """what is drawn inside is moved, turned (radians, x then y then z) and grown"""
    s = (scale,) * 3 if isinstance(scale, (int, float)) else scale
    _stack.append(_stack[-1] @ Matrix.Translation(loc) @ euler(rot) @ Matrix.Diagonal((*s, 1)))
    yield
    _stack.pop()


def euler(rot):
    return Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")


def new(name):
    global prop
    prop = name


def bm_for(mat):
    assert mat in COLORS, mat
    key = f"{prop}__{mat}"
    if key not in meshes:
        meshes[key] = bmesh.new()
    return meshes[key]


def put(b, verts, m=None):
    bmesh.ops.transform(b, matrix=_stack[-1] @ (m or Matrix.Identity(4)), verts=verts)


def box(mat, c, size, rot=(0, 0, 0), taper=1.0, taper_y=None):
    """a box; `taper` shrinks its top"""
    b = bm_for(mat)
    v = bmesh.ops.create_cube(b, size=1.0)["verts"]
    ty = taper if taper_y is None else taper_y
    for x in v:
        if x.co.z > 0:
            x.co.x *= taper
            x.co.y *= ty
    put(b, v, Matrix.Translation(c) @ euler(rot) @ Matrix.Diagonal((*size, 1)))


def bevel_box(mat, c, size, cut=0.25, rot=(0, 0, 0)):
    """a box with its upright edges cut (a dwarves' stone)"""
    w, d, h = size[0] / 2, size[1] / 2, size[2]
    k = cut
    pts = [(-w + k, -d), (w - k, -d), (w, -d + k), (w, d - k), (w - k, d), (-w + k, d), (-w, d - k), (-w, -d + k)]
    with at(c, rot):
        prism(mat, pts, -h / 2, h / 2)


def cyl(mat, a, b_, r, sides=8, r2=None, turn=0.0):
    a, b_ = Vector(a), Vector(b_)
    axis = b_ - a
    b = bm_for(mat)
    v = bmesh.ops.create_cone(b, cap_ends=True, segments=sides, radius1=r, radius2=r if r2 is None else r2, depth=axis.length)["verts"]
    put(b, v, Matrix.Translation((a + b_) / 2) @ axis.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4() @ Matrix.Rotation(turn, 4, "Z"))


def ball(mat, c, r, sub=1, squash=(1, 1, 1)):
    b = bm_for(mat)
    v = bmesh.ops.create_icosphere(b, subdivisions=sub, radius=r)["verts"]
    put(b, v, Matrix.Translation(c) @ Matrix.Diagonal((*squash, 1)))


def rock(mat, c, size, seed=0, sub=2, rough=0.28, rot=0.0, cap=None):
    """a faceted boulder standing on the ground (its foot at c); `cap` = a thin layer on its top (snow, moss)"""
    def shape(b, grow, only_top):
        v = bmesh.ops.create_icosphere(b, subdivisions=sub, radius=1.0)["verts"]
        for x in v:
            p = x.co.normalized()
            n = noise.noise(p * 1.3 + Vector((seed * 7.3, seed * 3.1, seed))) + 0.5 * noise.noise(p * 3.1 + Vector((seed, 0, seed * 5)))
            r = 1 + rough * 1.6 * n
            q = p * r
            q.x = math.copysign(abs(q.x) ** 0.8, q.x)
            q.y = math.copysign(abs(q.y) ** 0.8, q.y)
            q.z = max(-0.5, q.z)
            x.co = q * grow
        if only_top:
            low = [x for x in v if x.co.z < 0.42]
            bmesh.ops.delete(b, geom=low, context="VERTS")
            v = [x for x in v if x.is_valid]
            for x in v:
                x.co.z += 0.03
        h = 1.5
        put(b, v, Matrix.Translation(c) @ Matrix.Rotation(rot, 4, "Z") @ Matrix.Diagonal((size[0] / 2, size[1] / 2, size[2] / h, 1)) @ Matrix.Translation((0, 0, 0.5)))
    shape(bm_for(mat), 1.0, False)
    if cap:
        shape(bm_for(cap), 1.05, True)


def prism(mat, pts, z0, z1, m=None, top=1.0):
    b = bm_for(mat)
    n = len(pts)
    lo = [b.verts.new((x, y, z0)) for x, y in pts]
    hi = [b.verts.new((x * top, y * top, z1)) for x, y in pts]
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((lo[i], lo[j], hi[j], hi[i]))
    b.faces.new(lo[::-1])
    b.faces.new(hi)
    put(b, lo + hi, m)


def plate(mat, pts, y, thick, z=0.0):
    """a flat drawing standing up, facing -Y: pts are (x, z)"""
    m = Matrix.Translation((0, y, z)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    prism(mat, pts, -thick / 2, thick / 2, m)


def lathe(mat, profile, sides=16, c=(0, 0, 0), a0=0.0, a1=TAU, close=False):
    """a turned shape: profile = [(radius, z)]; a0..a1 leaves a part open"""
    b = bm_for(mat)
    full = a1 - a0 > TAU - 1e-4
    n = sides if full else sides + 1
    rings = []
    allv = []
    for r, z in profile:
        if r < 1e-4:
            v = b.verts.new((0, 0, z))
            rings.append([v] * n)
            allv.append(v)
        else:
            ring = [b.verts.new((math.cos(a0 + (a1 - a0) * i / sides) * r, math.sin(a0 + (a1 - a0) * i / sides) * r, z)) for i in range(n)]
            rings.append(ring)
            allv += ring
    pairs = list(zip(rings, rings[1:])) + ([(rings[-1], rings[0])] if close else [])
    for lo, hi in pairs:
        for i in range(sides):
            j = (i + 1) % n
            f = []
            for v in (lo[i], lo[j], hi[j], hi[i]):
                if v not in f:
                    f.append(v)
            if len(f) > 2:
                b.faces.new(f)
    if not full and close:
        for k in (0, -1):
            f = []
            for ring in rings:
                if ring[k] not in f:
                    f.append(ring[k])
            b.faces.new(f)
    put(b, allv, Matrix.Translation(c))


def tube(mat, pts, radii, sides=7, flat=1.0, caps=True):
    """a bent limb through the points, a radius at each (one number for all)"""
    b = bm_for(mat)
    pts = [Vector(p) for p in pts]
    if isinstance(radii, (int, float)):
        radii = [radii] * len(pts)
    up = Vector((0, 0, 1))
    rings, allv = [], []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        if abs(d.dot(up)) > 0.95:
            side = Vector((1, 0, 0))
        else:
            side = d.cross(up).normalized()
        top = side.cross(d).normalized()
        if i and rings:
            # keep the ring from twisting
            prev = last_side - d * last_side.dot(d)
            if prev.length > 0.2:
                side = prev.normalized()
                top = side.cross(d).normalized()
        last_side = side
        ring = [b.verts.new(p + (side * math.cos(TAU * k / sides) + top * math.sin(TAU * k / sides) * flat) * max(0.01, radii[i])) for k in range(sides)]
        rings.append(ring)
        allv += ring
    for lo, hi in zip(rings, rings[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            b.faces.new((lo[k], lo[j], hi[j], hi[k]))
    if caps:
        b.faces.new(rings[0][::-1])
        b.faces.new(rings[-1])
    put(b, allv)


def ring(mat, c, r, thick, sides=14, rot=(0, 0, 0), stretch=(1, 1), minor=6):
    """a hoop (or a chain's link, stretched)"""
    b = bm_for(mat)
    rows = []
    allv = []
    for i in range(sides):
        a = TAU * i / sides
        ctr = Vector((math.cos(a) * r * stretch[0], math.sin(a) * r * stretch[1], 0))
        out = Vector((math.cos(a), math.sin(a), 0))
        row = [b.verts.new(ctr + out * math.cos(TAU * k / minor) * thick + Vector((0, 0, math.sin(TAU * k / minor) * thick))) for k in range(minor)]
        rows.append(row)
        allv += row
    for i in range(sides):
        j = (i + 1) % sides
        for k in range(minor):
            l = (k + 1) % minor
            b.faces.new((rows[i][k], rows[j][k], rows[j][l], rows[i][l]))
    put(b, allv, Matrix.Translation(c) @ euler(rot))


def arch(mat, w, spring, thick, depth, n=9, y=0.0, pointed=0.0, z0=0.0, legs=True):
    """a stone arch facing -Y: inner width w, the curve starting at height `spring`"""
    r = w / 2
    pts = []
    for i in range(n + 1):
        a = math.pi * i / n
        k = 1 + pointed * math.sin(a)
        pts.append((math.cos(a) * (r + thick / 2), spring + math.sin(a) * (r + thick / 2) * k))
    for (xa, za), (xb, zb) in zip(pts, pts[1:]):
        L = math.hypot(xb - xa, zb - za)
        box(mat, ((xa + xb) / 2, y, (za + zb) / 2), (L * 1.06, depth, thick), rot=(0, -math.atan2(zb - za, xb - xa), 0))
    if legs:
        for s in (-1, 1):
            box(mat, (s * (r + thick / 2), y, (spring + z0) / 2), (thick, depth, spring - z0))


def chain(mat, a, b_, link=0.8, thick=0.12):
    a, b_ = Vector(a), Vector(b_)
    d = b_ - a
    n = max(1, round(d.length / (link * 0.72)))
    q = d.normalized().to_track_quat("X", "Z").to_matrix().to_4x4()
    for i in range(n):
        p = a + d * ((i + 0.5) / n)
        b = bm_for(mat)
        with at():
            _stack[-1] = _stack[-1] @ Matrix.Translation(p) @ q @ Matrix.Rotation(math.pi / 2 * (i % 2), 4, "X")
            ring(mat, (0, 0, 0), link * 0.34, thick, sides=10, stretch=(1.4, 0.85), minor=5)


def flame(c, s=1.0):
    lathe("Flame", [(0, 0), (0.16 * s, 0.14 * s), (0.13 * s, 0.34 * s), (0, 0.72 * s)], sides=6, c=c)


def candle(c, h=0.8, r=0.14, lit=True):
    x, y, z = c
    cyl("Wax", (x, y, z), (x, y, z + h), r, 7, r * 0.86)
    if lit:
        flame((x, y, z + h), 0.8)


BELL = [(0, 3.32), (0.5, 3.28), (0.86, 3.1), (1.04, 2.8), (1.14, 2.3), (1.24, 1.7), (1.42, 1.05), (1.68, 0.5), (1.92, 0.16), (1.98, 0)]


def order_sign(mat, r, y, z, thick=0.1):
    """the Order's sign: a bell inside a circle, facing -Y"""
    ring(mat, (0, y, z), r, r * 0.09, sides=20, rot=(math.pi / 2, 0, 0), minor=5)
    k = r * 0.62
    plate(mat, [(-k * 0.9, -k * 0.75), (k * 0.9, -k * 0.75), (k * 0.62, -k * 0.3), (k * 0.5, k * 0.45), (k * 0.2, k * 0.8),
                (-k * 0.2, k * 0.8), (-k * 0.5, k * 0.45), (-k * 0.62, -k * 0.3)], y, thick, z)
    ball(mat, (0, y, z - k * 0.92), k * 0.2)


def bell(metal="Bronze", band="Brass", sign=True, sides=18):
    """the Order's bell, hanging: its lip at z = 0, 3.3 tall, 4 wide (the headstock is another piece)"""
    lathe(metal, BELL[::-1], sides)
    lathe("Hole", [(1.86, 0.02), (1.6, 0.45), (1.3, 1.1), (1.1, 1.8), (0.95, 2.6), (0, 3.0)], sides)
    lathe(metal, [(1.98, 0), (1.86, 0.02)], sides)
    for r, z in ((1.88, 0.26), (1.73, 0.5), (1.16, 2.5), (1.08, 2.78)):
        ring(band, (0, 0, z), r, 0.07, sides=sides, minor=5)
    if sign:
        with at((0, -1.36, 1.48), rot=(-0.2, 0, 0)):
            order_sign(band, 0.66, 0, 0, 0.14)
    # the crown's handles
    for a in range(3):
        ring(metal, (0, 0, 3.5), 0.4, 0.11, sides=10, rot=(math.pi / 2, 0, a * math.pi / 3), minor=5)
    # the clapper
    cyl("Iron", (0, 0, 2.7), (0.1, 0, 0.1), 0.09, 6)
    ball("Iron", (0.12, 0, -0.05), 0.34, 2)


def finish(name, cols=6, cell=14, pictures=True, seed_cam=(62, 0, 28)):
    (HERE / "export").mkdir(exist_ok=True)
    (HERE / "out").mkdir(exist_ok=True)
    col = bpy.context.scene.collection
    mats = {}
    for k, rgb in COLORS.items():
        m = bpy.data.materials.new(k)
        m.use_nodes = True
        n = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        lin = [((c / 255 + 0.055) / 1.055) ** 2.4 if c > 10 else c / 255 / 12.92 for c in rgb]
        n.inputs["Base Color"].default_value = (*lin, 1)
        n.inputs["Roughness"].default_value = 0.8
        if k in ("Flame", "Ember", "Lava", "Eye", "Window", "Rune", "Glow"):
            n.inputs["Emission Color"].default_value = (*lin, 1)
            n.inputs["Emission Strength"].default_value = 2.5
        mats[k] = m
    objs = []
    tris = {}
    for key, b in meshes.items():
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=0.0005)
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
        me = bpy.data.meshes.new(key)
        b.to_mesh(me)
        b.free()
        me.calc_loop_triangles()
        tris[key] = len(me.loop_triangles)
        me.materials.append(mats[key.split("__")[1]])
        ob = bpy.data.objects.new(key, me)
        col.objects.link(ob)
        objs.append(ob)
    anchors = []
    for nm, loc in (("ANCHOR_O", (0, 0, 0)), ("ANCHOR_X", (2, 0, 0)), ("ANCHOR_Y", (0, 2, 0))):
        b = bmesh.new()
        bmesh.ops.create_cube(b, size=0.04)
        me = bpy.data.meshes.new(nm)
        b.to_mesh(me)
        b.free()
        a = bpy.data.objects.new(nm, me)
        a.location = loc
        col.objects.link(a)
        anchors.append(a)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(HERE / "export" / f"{name}.glb"), use_selection=True, export_apply=True, export_materials="NONE")
    names = list(dict.fromkeys(o.name.split("__")[0] for o in objs))
    print("EXPORTED", name, len(names), "props", sum(tris.values()), "tris; biggest", sorted(tris.items(), key=lambda t: -t[1])[:3])
    if not pictures:
        return
    import sys
    if "--close" in sys.argv:  # only these pieces, big: -- --close Ignarth Fornalha
        names = sys.argv[sys.argv.index("--close") + 1:]
        for o in objs:
            o.hide_render = o.name.split("__")[0] not in names
        cols, name = min(cols, len(names)), name + "_close"
    # one sheet: every piece in its own cell, grown to fit
    sc = bpy.context.scene
    for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            sc.render.engine = e
            break
        except TypeError:
            pass
    sc.view_settings.view_transform = "Standard"
    for a in anchors:
        a.hide_render = True
    rows = math.ceil(len(names) / cols)
    bpy.context.view_layer.update()
    for i, nm in enumerate(names):
        mine = [o for o in objs if o.name.split("__")[0] == nm]
        cs = [Vector(v.co) for o in mine for v in o.data.vertices]
        lo = Vector((min(c[k] for c in cs) for k in range(3)))
        hi = Vector((max(c[k] for c in cs) for k in range(3)))
        ctr, s = (lo + hi) / 2, 9.5 / max((hi - lo).length * 0.8, 0.1)
        turn = Matrix.Rotation(math.radians(24), 4, "X") @ Matrix.Rotation(math.radians(-30), 4, "Z")
        for o in mine:
            o.matrix_world = Matrix.Translation(((i % cols) * 12, 0, -(i // cols) * 12)) @ Matrix.Scale(s, 4) @ turn @ Matrix.Translation(-ctr)
    w = bpy.data.worlds.new("W")
    sc.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.36, 0.4, 0.46, 1)
    bg.inputs["Strength"].default_value = 0.9
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3.4
    sun.rotation_euler = (math.radians(50), math.radians(-15), math.radians(-35))
    col.objects.link(sun)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.type = "ORTHO"
    W, H = cols * 12, rows * 12
    cam.data.ortho_scale = max(W, H)
    cam.location = (W / 2 - 6, -60, -H / 2 + 6)
    cam.rotation_euler = (math.radians(90), 0, 0)
    col.objects.link(cam)
    sc.camera = cam
    sc.render.resolution_x = 1500
    sc.render.resolution_y = int(1500 * H / W)
    sc.render.filepath = str(HERE / "out" / f"{name}.png")
    bpy.ops.render.render(write_still=True)
    print("SHEET", names)
