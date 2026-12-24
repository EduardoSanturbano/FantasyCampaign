"""The travel board's event symbols (they replaced a gold coin with a "?"), and the proposals they
came from. In the game (provisional, 2026-12-24): D for every kind of event, C for the ambush.

    blender -b --python event_symbols.py               the proposals' pictures
    blender -b --python event_symbols.py -- export     export/EventMarkers.glb (import_markers.luau)
                                                       and docs/proposals/simbolo_missao/final.png

  0 the coin of today   A a pennant planted on the hex   B a notice nailed by a dagger
  C a floating compass star   D a carved wooden totem, one drawing per kind of event

Writes docs/proposals/simbolo_missao/<id>.png (close) and board.png (all, from the game's camera).
Units = studs, Z up; the camera looks from the south, as in client/TravelView.
"""
import glob, math, random, sys
from pathlib import Path
import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parents[2] / "docs" / "proposals" / "simbolo_missao"
FONT = bpy.data.fonts.load(sorted(glob.glob(str(Path.home() / "AppData/Local/Roblox/Versions/*/content/fonts/Fondamento-Regular.ttf")))[0])
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
sc = bpy.context.scene
for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        sc.render.engine = e
        break
    except TypeError:
        pass
sc.view_settings.view_transform = "Standard"
rng = random.Random(4)
mats = {}


def mat(rgb, metal=0.0, rough=0.7, emit=0.0):
    k = (rgb, metal, rough, emit)
    if k not in mats:
        m = bpy.data.materials.new(str(k))
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        lin = [(c / 255) ** 2.2 for c in rgb]
        b.inputs["Base Color"].default_value = (*lin, 1)
        b.inputs["Metallic"].default_value = metal
        b.inputs["Roughness"].default_value = rough
        b.inputs["Emission Color"].default_value = (*lin, 1)
        b.inputs["Emission Strength"].default_value = emit
        mats[k] = m
    return mats[k]


GOLD = mat((232, 180, 84), 0.35, 0.4, 0.12)
WOOD = mat((104, 68, 40))
DARK = mat((62, 38, 22))
RED = mat((166, 40, 36))
PAPER = mat((236, 216, 172))
IRON = mat((150, 154, 160), 0.6, 0.35)
WAX = mat((176, 34, 34), 0, 0.35)


def mesh(verts, faces, m, at=(0, 0, 0), rot=(0, 0, 0)):
    d = bpy.data.meshes.new("m")
    d.from_pydata([Vector(v) for v in verts], [], faces)
    d.update()
    o = bpy.data.objects.new("m", d)
    d.materials.append(m)
    o.location, o.rotation_euler = at, rot
    sc.collection.objects.link(o)
    return o


def slab(outline, thick, m, at, rot=(0, 0, 0), bevel=0.0):
    """a flat drawing (x, z), facing the camera (-Y), `thick` deep"""
    c = bpy.data.curves.new("c", "CURVE")
    c.dimensions = "2D"
    c.fill_mode = "BOTH"
    c.extrude = thick / 2
    c.bevel_depth = bevel
    loops = outline if isinstance(outline[0][0], (tuple, list)) else [outline]
    for loop in loops:
        s = c.splines.new("POLY")
        s.points.add(len(loop) - 1)
        for p, (x, z) in zip(s.points, loop):
            p.co = (x, z, 0, 1)
        s.use_cyclic_u = True
    c.materials.append(m)
    o = bpy.data.objects.new("c", c)
    o.location = at
    o.rotation_euler = (math.pi / 2 + rot[0], rot[1], rot[2])
    sc.collection.objects.link(o)
    return o


def text(s, size, m, at, rot=(0, 0, 0), thick=0.04):
    c = bpy.data.curves.new("t", "FONT")
    c.body, c.font, c.size, c.extrude = s, FONT, size, thick
    c.align_x = c.align_y = "CENTER"
    c.materials.append(m)
    o = bpy.data.objects.new("t", c)
    o.location = at
    o.rotation_euler = (math.pi / 2 + rot[0], rot[1], rot[2])
    sc.collection.objects.link(o)
    return o


def cyl(r, h, m, at, sides=8, rot=(0, 0, 0), r2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r, radius2=r if r2 is None else r2, depth=h, location=at, rotation=rot)
    o = bpy.context.object
    o.data.materials.append(m)
    return o


def ball(r, m, at):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=r, location=at)
    bpy.context.object.data.materials.append(m)


def hexagon(x, y, rgb, h=1.0):
    cyl(4 * 0.93, h, mat(rgb), (x, y, -h / 2), 6, (0, 0, math.pi / 6))  # flat-top: a corner on +X


def circle(r, n=28, cx=0, cz=0):
    return [(cx + math.cos(i * math.tau / n) * r, cz + math.sin(i * math.tau / n) * r) for i in range(n)]


def star(n, r1, r2, turn=0.0):
    return [((r1 if i % 2 == 0 else r2) * math.sin(turn + i * math.pi / n), (r1 if i % 2 == 0 else r2) * math.cos(turn + i * math.pi / n)) for i in range(2 * n)]


# ------------------------------------------------------------------ the symbols
def coin(x, y):
    cyl(1.1, 0.3, mat((214, 170, 76), 0.6, 0.4), (x, y, 1.6), 32, (math.pi / 2, 0, 0))
    text("?", 2.0, mat((70, 40, 16)), (x, y - 0.17, 1.6))


def pennant(x, y):
    for i in range(7):
        a = i * math.tau / 7
        ball(0.34 + 0.08 * (i % 3), mat((132, 124, 112)), (x + math.cos(a) * 0.5, y + math.sin(a) * 0.4, 0.12))
    cyl(0.13, 5.2, WOOD, (x, y, 2.6))
    cyl(0.24, 0.7, GOLD, (x, y, 5.5), 4, r2=0.0)
    cyl(0.09, 2.5, WOOD, (x + 1.0, y, 4.85), 6, (0, math.pi / 2, 0))
    for dx in (0.0, 2.1):
        ball(0.15, GOLD, (x + dx, y, 4.85))
    cloth = [(0.1, 4.8), (2.0, 4.8), (2.0, 2.3), (1.05, 1.65), (0.1, 2.3)]
    slab(cloth, 0.1, GOLD, (x, y - 0.12, 0))
    inner = [(0.24, 4.8), (1.86, 4.8), (1.86, 2.4), (1.05, 1.84), (0.24, 2.4)]
    slab(inner, 0.1, RED, (x, y - 0.17, 0))
    slab(star(4, 0.85, 0.22), 0.08, GOLD, (x + 1.05, y - 0.26, 3.45))


def notice(x, y):
    cyl(0.17, 3.4, WOOD, (x - 0.95, y, 1.7), 6)
    cyl(0.17, 3.4, WOOD, (x + 0.95, y, 1.7), 6)
    slab([(-1.45, 1.35), (1.45, 1.35), (1.45, 3.75), (-1.45, 3.75)], 0.2, WOOD, (x, y - 0.1, 0))
    slab([(-1.8, 3.65), (0, 4.6), (1.8, 3.65), (1.8, 3.95), (0, 4.95), (-1.8, 3.95)], 0.7, DARK, (x, y - 0.1, 0))
    slab([(-0.98, 1.5), (-0.5, 1.6), (0, 1.47), (0.5, 1.58), (0.98, 1.5), (1.04, 3.6), (-1.0, 3.66)], 0.06, PAPER, (x, y - 0.25, 0), (0, 0.05, 0))
    for i, w in enumerate((0.62, 0.7, 0.55)):
        z = 2.72 - i * 0.27
        slab([(-w, z), (w, z), (w, z + 0.08), (-w, z + 0.08)], 0.05, mat((130, 92, 58)), (x, y - 0.28, 0))
    slab(circle(0.33, 9), 0.12, WAX, (x + 0.45, y - 0.32, 1.72))
    slab(star(4, 0.22, 0.07), 0.1, mat((120, 18, 20)), (x + 0.45, y - 0.38, 1.72))
    # the dagger, driven in at the top and leaning toward the camera
    d = Vector((0.25, -0.72, 0.65)).normalized()
    base = Vector((x, y - 0.25, 3.25))
    q = d.to_track_quat("Z", "Y").to_euler()
    cyl(0.13, 0.6, IRON, base + d * 0.25, 4, q)
    cyl(0.42, 0.13, GOLD, base + d * 0.6, 4, q)
    cyl(0.12, 0.6, DARK, base + d * 0.95, 6, q)
    ball(0.18, GOLD, base + d * 1.32)


def compass(x, y):
    glow = mat((255, 214, 120), 0, 0.5, 0.55)
    ringo = circle(1.55, 40)
    slab([ringo, circle(1.36, 40)[::-1]], 0.14, GOLD, (x, y, 2.9), (-0.35, 0, 0))
    # a faceted star: every point has a light and a dark side
    lite, dim = mat((255, 236, 176), 0, 0.5, 0.45), mat((214, 146, 54), 0, 0.5, 0.2)
    for turn, r, w in ((math.pi / 4, 1.1, 0.34), (0, 1.95, 0.46)):
        for i in range(4):
            a = turn + i * math.pi / 2
            tip = (math.sin(a) * r, 0, math.cos(a) * r)
            for side, m in ((1, lite), (-1, dim)):
                b = a + side * math.pi / 4
                low = (math.sin(b) * w, 0, math.cos(b) * w)
                f, k = (0, -0.34, 0), (0, 0.34, 0)
                mesh([f, tip, low, k], [(0, 1, 2), (3, 2, 1), (0, 2, 3), (0, 3, 1)], m, (x, y - 0.1, 2.9), (-0.35, 0, 0))
    flat = slab([circle(1.5, 32), circle(1.28, 32)[::-1]], 0.05, glow, (x, y, 0.06), (-math.pi / 2, 0, 0))


def totem(x, y, kind):
    cyl(1.15, 0.35, DARK, (x, y, 0.18), 8)
    cyl(1.0, 0.16, GOLD, (x, y, 0.42), 8)
    cz = 2.35
    slab(circle(1.75, 10), 0.4, WOOD, (x, y, cz), (-0.3, 0, 0), 0.05)
    slab([circle(1.75, 10), circle(1.5, 10)[::-1]], 0.66, GOLD, (x, y, cz), (-0.3, 0, 0))
    f = PAPER
    at = (x, y - 0.25, cz + 0.05)
    tilt = (-0.3, 0, 0)
    if kind == "lobos":
        slab([(-0.75, -0.55), (-0.4, -0.9), (0, -0.75), (0.4, -0.9), (0.75, -0.55), (0.5, 0.05), (0, 0.25), (-0.5, 0.05)], 0.12, f, at, tilt)
        for cx, z in ((-0.95, 0.15), (-0.38, 0.68), (0.38, 0.68), (0.95, 0.15)):
            slab([(cx + px * 0.24, z + pz * 0.34) for px, pz in circle(1, 10)], 0.12, f, at, tilt)
    elif kind == "mercador":  # a coin purse
        slab([(-0.38, 0.35), (-0.85, -0.2), (-0.85, -0.7), (-0.5, -1.0), (0.5, -1.0), (0.85, -0.7), (0.85, -0.2), (0.38, 0.35)], 0.12, f, at, tilt)
        slab([(-0.3, 0.5), (0.3, 0.5), (0.62, 1.02), (0.2, 0.86), (0, 1.05), (-0.2, 0.86), (-0.62, 1.02)], 0.12, f, at, tilt)
        slab(circle(0.32, 14, 0, -0.35), 0.2, GOLD, at, tilt)
    elif kind == "acampamento":  # a tent
        slab([(-1.15, -0.75), (-0.32, -0.75), (0, 0.15), (0.32, -0.75), (1.15, -0.75), (0.1, 0.85), (0.28, 1.1), (0.14, 1.18), (0, 0.98), (-0.14, 1.18), (-0.28, 1.1), (-0.1, 0.85)], 0.12, f, at, tilt)
    elif kind == "emboscada":  # crossed swords
        for s in (-1, 1):
            for pts, m in (([(-0.12, -0.4), (0.12, -0.4), (0.12, 0.95), (0, 1.25), (-0.12, 0.95)], f), ([(-0.42, -0.56), (0.42, -0.56), (0.42, -0.4), (-0.42, -0.4)], GOLD), ([(-0.09, -1.1), (0.09, -1.1), (0.09, -0.56), (-0.09, -0.56)], f)):
                c, n = math.cos(s * 0.72), math.sin(s * 0.72)
                slab([(px * c + pz * n, -px * n + pz * c) for px, pz in pts], 0.12, m, at, tilt)


    elif kind == "pegadas":  # boot prints, one ahead of the other
        for cx, z in ((-0.45, -0.22), (0.45, 0.28)):
            slab([(cx + px * 0.36, z + 0.25 + pz * 0.55) for px, pz in circle(1, 12)], 0.12, f, at, tilt)
            slab([(cx - 0.26, z - 0.42), (cx + 0.26, z - 0.42), (cx + 0.24, z - 0.72), (cx, z - 0.84), (cx - 0.24, z - 0.72)], 0.12, f, at, tilt)
    elif kind == "refugiados":  # a grown-up and a child
        for cx, base, k in ((-0.4, -0.95, 1.0), (0.62, -0.95, 0.66)):
            slab(circle(0.32 * k, 12, cx, base + 1.62 * k), 0.12, f, at, tilt)
            slab([(cx - 0.52 * k, base), (cx + 0.52 * k, base), (cx + 0.42 * k, base + 0.95 * k), (cx + 0.2 * k, base + 1.22 * k), (cx - 0.2 * k, base + 1.22 * k), (cx - 0.42 * k, base + 0.95 * k)], 0.12, f, at, tilt)
    elif kind == "nevoa":  # a cloud over two streaks of mist
        for cx, z, rad in ((-0.55, 0.3, 0.42), (0.05, 0.52, 0.55), (0.62, 0.28, 0.38)):
            slab(circle(rad, 14, cx, z), 0.12, f, at, tilt)
        slab([(-0.95, -0.1), (0.98, -0.1), (0.98, 0.25), (-0.95, 0.25)], 0.12, f, at, tilt)
        for a, b2, z in ((-0.8, 1.05, -0.45), (-1.05, 0.6, -0.8)):
            slab([(a, z), (b2, z), (b2 + 0.1, z + 0.09), (b2, z + 0.18), (a, z + 0.18), (a - 0.1, z + 0.09)], 0.12, f, at, tilt)


EVENTS = ("mercador", "pegadas", "refugiados", "lobos", "acampamento", "nevoa", "emboscada")
if "export" in sys.argv:
    # one mesh per event and material, at the hex's centre: "<event>__<Mat>"
    NAMES = {id(GOLD): "Gold", id(WOOD): "Wood", id(DARK): "Dark", id(PAPER): "Paper"}
    out = []
    for ev in EVENTS:
        before = set(bpy.data.objects)
        compass(0, 0) if ev == "emboscada" else totem(0, 0, ev)
        groups = {}
        dg = bpy.context.evaluated_depsgraph_get()
        for o in [o for o in bpy.data.objects if o not in before]:
            m = o.data.materials[0]
            rgb = m.name
            key = next((n for x, n in ((GOLD, "Gold"), (WOOD, "Wood"), (DARK, "Dark"), (PAPER, "Paper")) if x == m), None)
            key = key or ("Lite" if "255, 236" in rgb else "Dim" if "214, 146" in rgb else "Glow")
            me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
            me.transform(o.matrix_world)
            groups.setdefault(key, []).append((me, m))
            bpy.data.objects.remove(o, do_unlink=True)
        import bmesh
        for key, list_ in groups.items():
            b = bmesh.new()
            for me, _ in list_:
                b.from_mesh(me)
            bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-4)
            bmesh.ops.triangulate(b, faces=b.faces)
            me = bpy.data.meshes.new(f"{ev}__{key}")
            b.to_mesh(me)
            me.materials.clear()
            me.materials.append(list_[0][1])
            for poly in me.polygons:
                poly.material_index = 0
            o = bpy.data.objects.new(f"{ev}__{key}", me)
            sc.collection.objects.link(o)
            out.append(o)
    anchors = []
    for n, at_ in (("ANCHOR_O", (0, 0, 0)), ("ANCHOR_X", (8, 0, 0)), ("ANCHOR_Y", (0, 8, 0))):
        bpy.ops.mesh.primitive_cube_add(size=0.2, location=at_)
        bpy.context.object.name = n
        anchors.append(bpy.context.object)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(Path(__file__).parent / "export" / "EventMarkers.glb"), use_selection=True, export_apply=True, export_materials="NONE")
    print("EXPORTED", [(o.name, len(o.data.polygons)) for o in out])
    for o in anchors:
        bpy.data.objects.remove(o, do_unlink=True)
    for o in out:  # side by side for the picture
        o.location.x = (EVENTS.index(o.name.split("__")[0]) - 3) * 4.6


# ------------------------------------------------------------------ the board
if "export" not in sys.argv:
    W, H = 6.0, 4 * math.sqrt(3)
    LAND = [(164, 128, 72), (146, 118, 68), (128, 88, 50), (222, 196, 150)]
    spots = {"0": (-2, 0), "A": (-1, 0), "B": (0, 0), "C": (1, 0), "D_lobos": (2, 0),
             "D_mercador": (-1, -1), "D_acampamento": (0, -1), "D_emboscada": (1, -1)}


    def pos(c, r):
        return c * W, r * H + (H / 2 if c % 2 else 0)


    for c in range(-5, 6):
        for r in range(-3, 6):
            x, y = pos(c, r)
            here = (c, r) in spots.values()
            hexagon(x, y, LAND[3] if here else LAND[(c * 5 + r * 3) % 3])
            if not here and rng.random() < 0.5:
                for _ in range(3):
                    tx, ty = x + rng.uniform(-2, 2), y + rng.uniform(-1.6, 1.6)
                    s = rng.uniform(0.7, 1.1)
                    cyl(0.14 * s, 0.8 * s, DARK, (tx, ty, 0.4 * s), 5)
                    cyl(0.85 * s, 1.9 * s, mat(rng.choice([(196, 74, 40), (222, 138, 46), (168, 48, 38), (206, 168, 64)])), (tx, ty, 1.6 * s), 6, r2=0.0)
    mesh([(-80, -80, -1.2), (80, -80, -1.2), (80, 80, -1.2), (-80, 80, -1.2)], [(0, 1, 2, 3)], mat((40, 26, 18)))
    pieces = {}
    make = {"0": coin, "A": pennant, "B": notice, "C": compass}
    for k, s in spots.items():
        p = pos(*s)
        before = set(bpy.data.objects)
        if k in make:
            make[k](*p)
        else:
            totem(*p, k[2:])
        pieces[k] = [o for o in bpy.data.objects if o not in before]

sun = bpy.data.lights.new("s", "SUN")
sun.energy, sun.angle, sun.color = 3.0, 0.05, (1, 0.93, 0.8)
so = bpy.data.objects.new("s", sun)
so.rotation_euler = (math.radians(38), math.radians(-24), 0)
sc.collection.objects.link(so)
sc.world = sc.world or bpy.data.worlds.new("w")
sc.world.use_nodes = True
bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value, bg.inputs[1].default_value = (0.55, 0.6, 0.75, 1), 0.7
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
sc.collection.objects.link(cam)
sc.camera = cam
cam.data.sensor_fit = "VERTICAL"


def shoot(name, target, offset, fov, w, h):
    t = Vector(target)
    cam.location = t + Vector(offset)
    cam.rotation_euler = (t - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.angle_y = cam.data.angle = math.radians(fov)
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.render.filepath = str(OUT / f"{name}.png")
    bpy.ops.render.render(write_still=True)


if "export" in sys.argv:
    shoot("final", (0, 0, 2.2), (0, -34, 24), 9.5, 1800, 340)
    sys.exit()
for k, s in spots.items():
    x, y = pos(*s)
    for k2, obs in pieces.items():
        for o in obs:
            o.hide_render = k2 != k
    shoot(k, (x + (0.5 if k == "A" else 0), y, 2.2), (0, -17, 12), 27, 480, 480)
for obs in pieces.values():
    for o in obs:
        o.hide_render = False
shoot("board", (0, -1, 0), (0, -30, 34), 50, 1600, 800)
