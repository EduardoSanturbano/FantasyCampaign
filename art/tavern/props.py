"""Tavern props for the lobby / first scene, built in code (blocky, faceted, hand-made feel).

    blender -b --python props.py                 # build, render out/props_sheet.png, export
    blender -b --python props.py -- norender     # build and export only

Each prop is built at the origin in its own collection; its meshes are named
"<Prop>__<Mat>" with Mat one of: Wood, Dark, Iron, Stone, Wax, Cloth, Food, Glass, Straw.
In Roblox every mesh becomes a MeshPart that takes the Roblox material/color of its Mat (set by
art/tavern/import_props.luau), so no textures travel.

Units: 1 Blender unit = 1 stud. Blender +Z is up and the prop's FRONT faces -Y (the side a
chair is sat on from, the open side of the fireplace, the outside of the door).
Export: export/TavernProps.glb with every prop at the origin plus three tiny anchors
(ANCHOR_O at the origin, ANCHOR_X at +2 X, ANCHOR_Y at +2 Y) so the import can recover the frame.
"""

import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RENDER = "norender" not in ARGS
rng = random.Random(11)

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)
for c in list(bpy.data.collections):
    bpy.data.collections.remove(c)

PREVIEW = {  # preview colors only (Roblox gets its own materials)
    "Wood": (0.32, 0.18, 0.09), "Dark": (0.14, 0.08, 0.04), "Iron": (0.08, 0.08, 0.09),
    "Stone": (0.35, 0.33, 0.30), "Wax": (0.85, 0.78, 0.6), "Cloth": (0.35, 0.08, 0.06),
    "Food": (0.6, 0.35, 0.12), "Glass": (0.2, 0.35, 0.25), "Straw": (0.6, 0.48, 0.2),
}
MATS = {}
for name, rgb in PREVIEW.items():
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*rgb, 1)
    MATS[name] = m


class Prop:
    """Collects bmesh geometry per material, then makes one object per material."""

    def __init__(self, name):
        self.name = name
        self.meshes = {}
        self.col = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(self.col)

    def bm(self, mat):
        if mat not in self.meshes:
            self.meshes[mat] = bmesh.new()
        return self.meshes[mat]

    def add(self, mat, geom_fn, matrix):
        """geom_fn(bm) creates geometry (returns verts); they are moved by matrix."""
        b = self.bm(mat)
        verts = geom_fn(b)
        bmesh.ops.transform(b, matrix=matrix, verts=verts)

    def box(self, mat, size, loc, rot=(0, 0, 0), bevel=0.04, jitter=0.0):
        def g(b):
            r = bmesh.ops.create_cube(b, size=1.0)
            vs = r["verts"]
            for v in vs:
                v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
                if jitter:
                    v.co += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * jitter
            if bevel:
                edges = list({e for v in vs for e in v.link_edges})
                bmesh.ops.bevel(b, geom=edges, offset=min(bevel, min(size) * 0.3), segments=1, affect="EDGES")
                vs = list({v for e in b.edges for v in e.verts if v in vs or True})
            return list(set(vs) | set(v for v in b.verts if v.co.length < 1e9)) if False else vs
        # bevel creates new verts: transform everything added since start
        b = self.bm(mat)
        before = set(b.verts)
        g(b)
        new = [v for v in b.verts if v not in before]
        m = Matrix.Translation(loc) @ euler(rot)
        bmesh.ops.transform(b, matrix=m, verts=new)

    def prism(self, mat, sides, radius, height, loc, rot=(0, 0, 0), top_radius=None, bevel=0.0):
        """n-sided prism standing on Z (faceted 'round' things: barrels, candles, mugs)."""
        b = self.bm(mat)
        before = set(b.verts)
        rt = top_radius if top_radius is not None else radius
        bottom = [b.verts.new((math.cos(2 * math.pi * i / sides) * radius, math.sin(2 * math.pi * i / sides) * radius, 0)) for i in range(sides)]
        top = [b.verts.new((math.cos(2 * math.pi * i / sides) * rt, math.sin(2 * math.pi * i / sides) * rt, height)) for i in range(sides)]
        b.faces.new(bottom[::-1])
        b.faces.new(top)
        for i in range(sides):
            j = (i + 1) % sides
            b.faces.new((bottom[i], bottom[j], top[j], top[i]))
        new = [v for v in b.verts if v not in before]
        if bevel:
            edges = list({e for v in new for e in v.link_edges})
            bmesh.ops.bevel(b, geom=edges, offset=bevel, segments=1, affect="EDGES")
            new = [v for v in b.verts if v not in before]
        m = Matrix.Translation(loc) @ euler(rot)
        bmesh.ops.transform(b, matrix=m, verts=new)

    def barrel_body(self, mat, sides, r_end, r_mid, height, loc, rot=(0, 0, 0), rings=6):
        """A bulging faceted barrel: radius swells to r_mid at half height."""
        b = self.bm(mat)
        before = set(b.verts)
        loops = []
        for k in range(rings + 1):
            t = k / rings
            r = r_end + (r_mid - r_end) * math.sin(math.pi * t)
            loops.append([b.verts.new((math.cos(2 * math.pi * i / sides) * r, math.sin(2 * math.pi * i / sides) * r, t * height)) for i in range(sides)])
        b.faces.new(loops[0][::-1])
        b.faces.new(loops[-1])
        for a, c in zip(loops, loops[1:]):
            for i in range(sides):
                j = (i + 1) % sides
                b.faces.new((a[i], a[j], c[j], c[i]))
        new = [v for v in b.verts if v not in before]
        bmesh.ops.transform(b, matrix=Matrix.Translation(loc) @ euler(rot), verts=new)

    def finish(self):
        for mat, b in self.meshes.items():
            bmesh.ops.recalc_face_normals(b, faces=b.faces)
            me = bpy.data.meshes.new(f"{self.name}__{mat}")
            b.to_mesh(me)
            b.free()
            for p in me.polygons:
                p.use_smooth = False
            ob = bpy.data.objects.new(f"{self.name}__{mat}", me)
            me.materials.append(MATS[mat])
            self.col.objects.link(ob)


def euler(rot):
    return (Matrix.Rotation(math.radians(rot[2]), 4, "Z") @ Matrix.Rotation(math.radians(rot[1]), 4, "Y")
            @ Matrix.Rotation(math.radians(rot[0]), 4, "X"))


V = Vector


# ============================================================================== props
def table():
    p = Prop("Table")  # 6 x 3.6, top at 3.0
    for i, x in enumerate((-2.1, -0.7, 0.7, 2.1)):  # top made of 4 planks, slightly uneven
        p.box("Wood", (1.38, 3.6, 0.32), V((x, 0, 2.86 + rng.uniform(-0.015, 0.015))), rot=(0, rng.uniform(-0.4, 0.4), 0), bevel=0.05)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box("Dark", (0.42, 0.42, 2.7), V((sx * 2.45, sy * 1.35, 1.35)), bevel=0.05)
        p.box("Dark", (0.3, 2.5, 0.3), V((sx * 2.45, 0, 0.7)), bevel=0.04)  # side stretcher
    p.box("Dark", (4.6, 0.3, 0.3), V((0, 0, 0.7)), bevel=0.04)  # long stretcher
    p.box("Iron", (0.08, 3.64, 0.36), V((-1.6, 0, 2.86)), bevel=0)  # iron straps over the planks
    p.box("Iron", (0.08, 3.64, 0.36), V((1.6, 0, 2.86)), bevel=0)
    p.finish()


def bench():
    p = Prop("Bench")  # 6 long, seat at 1.8
    p.box("Wood", (6, 1.3, 0.3), V((0, 0, 1.75)), bevel=0.05)
    for sx in (-1, 1):
        p.box("Dark", (0.35, 1.1, 1.6), V((sx * 2.4, 0, 0.8)), bevel=0.04)
        p.box("Dark", (0.35, 1.3, 0.25), V((sx * 2.4, 0, 0.12)), bevel=0.03)
    p.box("Dark", (4.5, 0.25, 0.25), V((0, 0, 0.6)), bevel=0.03)
    p.finish()


def chair():
    p = Prop("Chair")  # seat at 1.8, back on +Y (sat on from -Y)
    p.box("Wood", (1.7, 1.7, 0.25), V((0, 0, 1.75)), bevel=0.05)
    for sx in (-1, 1):
        p.box("Dark", (0.25, 0.25, 1.65), V((sx * 0.7, -0.7, 0.82)), bevel=0.03)
        p.box("Dark", (0.25, 0.25, 4.0), V((sx * 0.7, 0.7, 2.0)), bevel=0.03)  # back legs run up
    for z in (2.6, 3.4):
        p.box("Wood", (1.5, 0.18, 0.35), V((0, 0.72, z)), bevel=0.03)
    p.box("Dark", (1.4, 0.15, 0.15), V((0, -0.7, 0.6)), bevel=0.02)
    p.box("Dark", (0.15, 1.4, 0.15), V((0.7, 0, 0.5)), bevel=0.02)
    p.box("Dark", (0.15, 1.4, 0.15), V((-0.7, 0, 0.5)), bevel=0.02)
    p.finish()


def barrel():
    p = Prop("Barrel")  # stands 3 tall
    p.barrel_body("Wood", 10, 1.05, 1.25, 3.0, V((0, 0, 0)))
    for z in (0.35, 1.05, 1.95, 2.65):
        r = 1.05 + 0.2 * math.sin(math.pi * z / 3.0) + 0.04
        p.prism("Iron", 10, r, 0.14, V((0, 0, z - 0.07)))
    p.prism("Dark", 10, 0.98, 0.04, V((0, 0, 2.97)))  # lid
    p.finish()


def keg():
    p = Prop("Keg")  # a barrel lying on a stand, tap toward -Y
    p.barrel_body("Wood", 10, 0.85, 1.0, 2.4, V((0, 1.2, 1.75)), rot=(90, 0, 0))
    for y in (0.25, 0.85, 1.55, 2.15):
        r = 0.85 + 0.15 * math.sin(math.pi * y / 2.4) + 0.04
        p.prism("Iron", 10, r, 0.12, V((0, 1.2 - y + 0.06, 1.75)), rot=(90, 0, 0))
    for sy in (-0.8, 0.8):
        p.box("Dark", (1.8, 0.3, 0.9), V((0, sy, 0.45)), bevel=0.04)
    p.box("Iron", (0.12, 0.4, 0.12), V((0, -1.35, 1.5)), bevel=0)  # tap
    p.box("Iron", (0.1, 0.1, 0.35), V((0, -1.5, 1.38)), bevel=0)
    p.finish()


def fireplace():
    p = Prop("Fireplace")  # 9 wide, 9 tall, opening on -Y
    w, depth = 9.0, 2.6
    # stone blocks in courses, with uneven sizes; leave the opening (x -2.2..2.2, z < 3.6)
    z = 0.0
    course = 0
    while z < 9.0:
        h = rng.uniform(0.75, 1.0)
        x = -w / 2
        offset = 0.6 if course % 2 else 0.0
        x += offset if offset else 0
        if offset:
            p.box("Stone", (offset, depth, h), V((-w / 2 + offset / 2, 0, z + h / 2)), bevel=0.06, jitter=0.03)
        while x < w / 2 - 0.05:
            bw = min(rng.uniform(1.0, 1.7), w / 2 - x)
            cx = x + bw / 2
            in_opening = abs(cx) < 2.3 and z < 3.6
            if not in_opening:
                p.box("Stone", (bw - 0.06, depth + rng.uniform(-0.1, 0.1), h - 0.06), V((cx, 0, z + h / 2)), bevel=0.07, jitter=0.03)
            x += bw
        z += h
        course += 1
    p.box("Stone", (5.0, depth, 0.7), V((0, 0, 3.95)), bevel=0.08)  # lintel
    p.box("Dark", (9.6, depth + 0.7, 0.45), V((0, -0.3, 4.6)), bevel=0.05)  # mantel shelf
    p.box("Stone", (4.4, depth - 0.4, 0.3), V((0, 0.2, 0.15)), bevel=0.03)  # hearth floor
    p.box("Dark", (4.4, 0.3, 3.6), V((0, 1.1, 1.8)), bevel=0)  # sooty back
    # logs and embers
    for i, (x, y, r) in enumerate(((-0.7, -0.1, 0), (0.6, 0.1, 0), (0, 0, 1))):
        p.prism("Wood", 7, 0.28, 2.4, V((x - 1.2, y, 0.55 + r * 0.45)), rot=(0, 90, 15 if i else -12))
    p.box("Food", (2.2, 1.2, 0.12), V((0, 0, 0.36)), bevel=0)  # embers (glow set in Roblox)
    # andirons
    for sx in (-1, 1):
        p.box("Iron", (0.15, 1.4, 0.15), V((sx * 1.4, 0, 0.6)), bevel=0)
        p.box("Iron", (0.15, 0.15, 0.6), V((sx * 1.4, -0.7, 0.6)), bevel=0)
    p.finish()


def chandelier():
    p = Prop("Chandelier")  # hangs: origin at the ceiling hook, wheel 6 below
    p.box("Iron", (0.08, 0.08, 6.0), V((0, 0, -3.0)), bevel=0)  # chain
    for a in (0, 90):  # wooden cross wheel (square ring + cross)
        p.box("Dark", (5.0, 0.35, 0.35), V((0, 0, -6.0)), rot=(0, 0, a), bevel=0.04)
    for (x, y, rz) in ((0, 2.3, 0), (0, -2.3, 0), (2.3, 0, 90), (-2.3, 0, 90)):
        p.box("Dark", (4.9, 0.35, 0.35), V((x, y, -6.0)), rot=(0, 0, rz), bevel=0.04)
    for (x, y) in ((2.3, 2.3), (-2.3, 2.3), (2.3, -2.3), (-2.3, -2.3), (2.3, 0), (-2.3, 0), (0, 2.3), (0, -2.3)):
        p.prism("Iron", 6, 0.2, 0.1, V((x, y, -5.82)))
        p.prism("Wax", 6, 0.12, rng.uniform(0.45, 0.7), V((x, y, -5.72)))
    for (x, y) in ((1.6, 1.6), (-1.6, 1.6), (1.6, -1.6), (-1.6, -1.6)):  # chains to the wheel
        p.box("Iron", (0.06, 0.06, 2.6), V((x * 0.5, y * 0.5, -4.8)), rot=(math.degrees(math.atan2(y * 0.5, 2.6)) * 0, 0, 0), bevel=0)
    p.finish()


def candle():
    p = Prop("Candle")  # a holder with a candle, for tables
    p.prism("Iron", 6, 0.32, 0.08, V((0, 0, 0)))
    p.prism("Iron", 6, 0.08, 0.3, V((0, 0, 0.08)))
    p.prism("Iron", 6, 0.18, 0.06, V((0, 0, 0.38)))
    p.prism("Wax", 6, 0.12, 0.55, V((0, 0, 0.44)), top_radius=0.11)
    p.box("Iron", (0.05, 0.25, 0.25), V((0.33, 0, 0.18)), bevel=0)
    p.finish()


def tankard():
    p = Prop("Tankard")
    p.prism("Wood", 8, 0.26, 0.62, V((0, 0, 0)), top_radius=0.24)
    for z in (0.1, 0.48):
        p.prism("Iron", 8, 0.275, 0.06, V((0, 0, z)))
    p.prism("Food", 8, 0.2, 0.02, V((0, 0, 0.6)))  # the drink (ale)
    p.box("Wood", (0.1, 0.12, 0.42), V((0.36, 0, 0.32)), bevel=0)
    p.box("Wood", (0.14, 0.12, 0.08), V((0.3, 0, 0.53)), bevel=0)
    p.box("Wood", (0.14, 0.12, 0.08), V((0.3, 0, 0.12)), bevel=0)
    p.finish()


def plate_food():
    p = Prop("Meal")  # a wooden plate with bread and cheese
    p.prism("Wood", 10, 0.55, 0.06, V((0, 0, 0)), top_radius=0.6)
    p.box("Food", (0.65, 0.38, 0.3), V((-0.1, 0.05, 0.2)), rot=(0, 0, 20), bevel=0.1)  # bread
    p.box("Wax", (0.32, 0.32, 0.2), V((0.28, -0.18, 0.16)), rot=(0, 0, -30), bevel=0.02)  # cheese
    p.finish()


def door():
    p = Prop("Door")  # 5 wide, 8.6 tall, outside on -Y
    for i in range(5):  # vertical planks
        x = -2.0 + i * 1.0
        p.box("Wood", (0.96, 0.35, 8.0), V((x, 0, 4.0)), bevel=0.04, jitter=0.01)
    for z in (1.3, 6.6):
        p.box("Iron", (5.0, 0.42, 0.3), V((0, 0, z)), bevel=0)
    p.box("Iron", (0.3, 0.42, 0.3), V((1.9, -0.25, 4.0)), bevel=0)  # handle
    p.prism("Iron", 6, 0.28, 0.06, V((1.9, -0.3, 3.6)), rot=(90, 0, 0))  # ring
    for sx in (-1, 1):  # frame
        p.box("Dark", (0.6, 0.8, 8.6), V((sx * 2.8, 0, 4.3)), bevel=0.05)
    p.box("Dark", (6.2, 0.8, 0.6), V((0, 0, 8.3)), bevel=0.05)
    p.finish()


def window():
    p = Prop("Window")  # 4 wide x 4.6 tall, set in the wall
    for sx in (-1, 1):
        p.box("Dark", (0.35, 0.8, 4.6), V((sx * 1.9, 0, 2.3)), bevel=0.04)
    for z in (0.0, 4.6):
        p.box("Dark", (4.2, 0.8, 0.35), V((0, 0, z)), bevel=0.04)
    p.box("Dark", (0.18, 0.5, 4.4), V((0, 0, 2.3)), bevel=0)
    p.box("Dark", (3.6, 0.5, 0.18), V((0, 0, 2.3)), bevel=0)
    p.box("Glass", (3.6, 0.1, 4.3), V((0, 0.1, 2.3)), bevel=0)
    p.box("Dark", (4.6, 1.0, 0.25), V((0, -0.3, -0.15)), bevel=0.03)  # sill
    p.finish()


def crate():
    p = Prop("Crate")
    s = 2.2
    p.box("Wood", (s - 0.2, s - 0.2, s - 0.2), V((0, 0, s / 2)), bevel=0.03)
    for (a, b) in ((0, 0), (0, 90)):
        for sx in (-1, 1):
            for sy in (-1, 1):
                pass
    for z in (0.12, s - 0.12):  # rims
        for (sz, loc) in (((s, 0.2, 0.24), (0, -s / 2 + 0.1, z)), ((s, 0.2, 0.24), (0, s / 2 - 0.1, z)),
                          ((0.2, s, 0.24), (-s / 2 + 0.1, 0, z)), ((0.2, s, 0.24), (s / 2 - 0.1, 0, z))):
            p.box("Dark", sz, V(loc), bevel=0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box("Dark", (0.24, 0.24, s), V((sx * (s / 2 - 0.1), sy * (s / 2 - 0.1), s / 2)), bevel=0.02)
    p.finish()


def sack():
    p = Prop("Sack")
    b = p.bm("Cloth")
    before = set(b.verts)
    r = bmesh.ops.create_icosphere(b, subdivisions=1, radius=0.9)
    for v in r["verts"]:
        v.co.z *= 1.15
        if v.co.z < -0.3:
            v.co.z = -0.3 + (v.co.z + 0.3) * 0.3
        v.co += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * 0.06
    new = [v for v in b.verts if v not in before]
    bmesh.ops.transform(b, matrix=Matrix.Translation((0, 0, 0.62)), verts=new)
    p.prism("Cloth", 6, 0.28, 0.5, V((0, 0, 1.55)), top_radius=0.4)
    p.prism("Straw", 6, 0.3, 0.1, V((0, 0, 1.55)))  # tie
    p.finish()


def rug():
    p = Prop("Rug")  # 10 x 6
    p.box("Cloth", (10, 6, 0.06), V((0, 0, 0.03)), bevel=0)
    for sx in (-1, 1):
        p.box("Straw", (0.4, 6.2, 0.07), V((sx * 5.1, 0, 0.035)), bevel=0)  # fringes
    p.box("Food", (8.6, 4.6, 0.065), V((0, 0, 0.034)), bevel=0)  # inner border color
    p.box("Cloth", (8.0, 4.0, 0.07), V((0, 0, 0.036)), bevel=0)
    p.finish()


def shelf_bottles():
    p = Prop("Bottles")  # a cluster of bottles for tables/shelves
    for i, (x, y, h) in enumerate(((0, 0, 0.9), (0.45, 0.15, 0.75), (-0.4, 0.2, 1.0))):
        p.prism("Glass", 6, 0.18, h, V((x, y, 0)), top_radius=0.16)
        p.prism("Glass", 6, 0.07, 0.3, V((x, y, h)))
        p.prism("Wood", 6, 0.075, 0.08, V((x, y, h + 0.3)))  # cork
    p.finish()


def stairs():
    p = Prop("Stairs")  # 12 steps up along +Y to a landing 8 high, 5 wide
    n = 12
    for i in range(n):
        p.box("Wood", (5, 1.15, 0.25), V((0, i * 1.1, (i + 1) * 0.68)), bevel=0.04)
        p.box("Dark", (4.8, 0.2, 0.68), V((0, i * 1.1 - 0.45, (i + 0.5) * 0.68)), bevel=0)
    for sx in (-1, 1):  # stringers
        p.box("Dark", (0.35, 14.6, 0.6), V((sx * 2.55, 5.5, 4.2)), rot=(math.degrees(math.atan2(8.2, 13.2)), 0, 0), bevel=0.03)
    for k in range(6):  # railing posts on the open side
        y = k * 2.2
        p.box("Dark", (0.25, 0.25, 3.4), V((2.55, y, (y / 1.1 + 1) * 0.68 + 1.7)), bevel=0.02)
    p.box("Dark", (0.25, 14.0, 0.3), V((2.55, 5.5, 7.4)), rot=(math.degrees(math.atan2(8.2, 13.2)), 0, 0), bevel=0.02)
    p.finish()


for fn in (table, bench, chair, barrel, keg, fireplace, chandelier, candle, tankard, plate_food, door, window,
           crate, sack, rug, shelf_bottles, stairs):
    fn()

objs = [o for o in bpy.data.objects if o.type == "MESH"]
tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
print("PROPS", len(objs), "meshes,", sum(tris.values()), "triangles; max", max(tris.values()))

# ------------------------------------------------------------------ anchors + export
anchors = bpy.data.collections.new("Anchors")
bpy.context.scene.collection.children.link(anchors)
for name, loc in (("ANCHOR_O", (0, 0, 0)), ("ANCHOR_X", (2, 0, 0)), ("ANCHOR_Y", (0, 2, 0))):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=0.04)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    anchors.objects.link(ob)

bpy.ops.object.select_all(action="DESELECT")
for o in bpy.data.objects:
    if o.type == "MESH":
        o.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(HERE / "export" / "TavernProps.glb"), use_selection=True, export_apply=True,
                          export_materials="NONE")
print("EXPORTED", HERE / "export" / "TavernProps.glb")

if not RENDER:
    sys.exit(0)

# ------------------------------------------------------------------ preview sheet (props laid out in a grid)
anchors.hide_render = True
cols = 6
spacing = 12
for i, col in enumerate(c for c in bpy.context.scene.collection.children if c.name != "Anchors"):
    x, y = (i % cols) * spacing, (i // cols) * -spacing
    for o in col.objects:
        o.location = (x, y, 6 if col.name == "Chandelier" else 0)
scene = bpy.context.scene
for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        pass
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
scene.world = world
world.use_nodes = True
next(n for n in world.node_tree.nodes if n.type == "BACKGROUND").inputs["Color"].default_value = (0.4, 0.4, 0.4, 1)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 3.5
sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.location = (30, -62, 48)
cam.rotation_euler = (math.radians(55), 0, math.radians(0))
cam.data.lens = 40
scene.render.resolution_x, scene.render.resolution_y = 1800, 1200
scene.render.filepath = str(HERE / "out" / "props_sheet.png")
bpy.ops.render.render(write_still=True)
print("SHEET", scene.render.filepath)
