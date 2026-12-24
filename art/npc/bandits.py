"""The grey hoods' gear (the bandits of the road, docs/HISTORIA.md): every enemy wears the hood
and the mantle; what tells the two kinds apart is the weapon: a short sword (the bandit) or a
bow with a quiver (the archer).

    blender -b --python bandits.py

Blocky and faceted like the rest of the game. Spaces (as in guide.py):
  Hood    head space: origin at the centre of the R6 head (1.2 cube), face toward -Y
  Mantle  torso space: origin at the centre of the R6 torso (2 wide, 1 deep, 2 tall)
  Quiver  torso space, on the back
  Sword   right-arm space: origin at the centre of the arm (1 x 1 x 2), the fist at z = -1;
          held like a tool, the blade pointing forward (-Y)
  Bow     left-arm space: upright in the fist, the belly toward the front
Meshes are named "<Piece>__<Mat>" (Mat: Cloth, Trim, Iron, Wood, Leather, String). Exported with
the anchors ANCHOR_O/X/Y.
"""

import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
(HERE / "export").mkdir(exist_ok=True)
(HERE / "out").mkdir(exist_ok=True)

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)

PREVIEW = {"Cloth": (0.16, 0.16, 0.17), "Trim": (0.07, 0.07, 0.08), "Iron": (0.35, 0.35, 0.37),
           "Wood": (0.25, 0.14, 0.07), "Leather": (0.15, 0.08, 0.04), "String": (0.7, 0.65, 0.55)}
MATS = {}
for name, rgb in PREVIEW.items():
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*rgb, 1)
    MATS[name] = m

meshes = {}


def bm_for(key):
    if key not in meshes:
        meshes[key] = bmesh.new()
    return meshes[key]


def box(key, center, size, rot=(0.0, 0.0, 0.0)):
    b = bm_for(key)
    r = bmesh.ops.create_cube(b, size=1.0)
    m = (Matrix.Translation(center) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y")
         @ Matrix.Rotation(rot[0], 4, "X") @ Matrix.Diagonal((*size, 1)))
    bmesh.ops.transform(b, matrix=m, verts=r["verts"])


def prism(key, pts, z0, z1):
    """a slab from a 2D outline (x, y) between two heights"""
    b = bm_for(key)
    lo = [b.verts.new((x, y, z0)) for x, y in pts]
    hi = [b.verts.new((x, y, z1)) for x, y in pts]
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        b.faces.new((lo[i], lo[j], hi[j], hi[i]))
    b.faces.new(lo[::-1])
    b.faces.new(hi)


# ------------------------------------------------------------------ hood (head space)
def cloth(key, rows, inner=None, thick=0.07, inner_in=0.05):
    """a hanging cloth: rows of points (same count), top to bottom; `inner` = the mat of its inside"""
    for mat, off in ((key, 0.0), (inner or key, thick)):
        b = bm_for(mat)
        grid = []
        for r, row in enumerate(rows):
            c = Vector((sum(p[0] for p in row) / len(row), sum(p[1] for p in row) / len(row), 0))
            out = []
            for p in row:
                v = Vector(p)
                d = Vector((v.x - c.x, v.y - c.y, 0))
                if off and d.length > 0.01:
                    v = v - d.normalized() * min(off, d.length * 0.6)
                if off and v.z > 0.6:
                    v.z -= off  # (flat on top: the lining lies under the cloth)
                out.append(b.verts.new(v))
            grid.append(out)
        for g, h in zip(grid, grid[1:]):
            for i in range(len(g) - 1):
                b.faces.new((g[i], g[i + 1], h[i + 1], h[i]) if off else (g[i], h[i], h[i + 1], g[i + 1]))


def hem(key, pts, r):
    """a rolled edge along the points"""
    for p, q in zip(pts, pts[1:]):
        p, q = Vector(p), Vector(q)
        d = q - p
        if d.length < 1e-4:
            continue
        b = bm_for(key)
        v = bmesh.ops.create_cone(b, cap_ends=True, segments=6, radius1=r, radius2=r, depth=d.length * 1.12)["verts"]
        bmesh.ops.transform(b, matrix=Matrix.Translation((p + q) / 2) @ d.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4(), verts=v)


def section(w, back, front, a0, z, n=16, folds=0.0, power=3.0, drop=0.0, seed=0.0, cy=0.0):
    """one level of the hood seen from above: round the back of the head from one edge of the
    opening to the other (a0 = the opening's half angle, from the front)"""
    pts = []
    for i in range(n + 1):
        a = a0 + (math.tau - 2 * a0) * i / n  # 0 = the front (-Y)
        s, c = math.sin(a), -math.cos(a)
        k = 1 / (abs(s) ** power + abs(c) ** power) ** (1 / power)
        r = 1 + folds * math.sin(a * 7 + seed)
        x, y = s * k * w * r, c * k * (back if c > 0 else front) * r
        pts.append((x, y + cy, z - drop * max(0.0, c)))  # lower at the back
    return pts


def hood():
    d = math.radians
    # from the drooping tip down to the shoulders: round over the head (its corners at 0.6),
    # pinched at the neck, falling in folds on the mantle
    rows = [
        section(0.01, 0.01, 0.01, 0, 0.74, power=2, cy=1.42),  # the tip, falling behind
        section(0.17, 0.1, 0.24, 0, 0.93, power=2, cy=1.14, drop=0.22),
        section(0.38, 0.3, 0.5, 0, 1.07, power=2, cy=0.70, drop=0.42),
        section(0.60, 0.62, 0.78, 0, 1.09, power=2.2, cy=0.26, drop=0.36),
        section(0.77, 0.88, 0.96, 0, 0.97, power=2.5, cy=0.03, drop=0.2),
        section(0.86, 0.95, 1.08, d(8), 0.72, power=2.7),
        section(0.89, 0.94, 1.06, d(31), 0.44, folds=0.008),
        section(0.88, 0.92, 1.0, d(40), 0.05, folds=0.012),
        section(0.86, 0.90, 0.94, d(41), -0.32, folds=0.02, seed=0.4),
        section(0.86, 0.90, 0.86, d(34), -0.62, folds=0.03, seed=0.8),
        section(0.96, 0.98, 0.84, d(18), -0.86, folds=0.04, seed=1.1),
        section(1.10, 1.08, 0.94, d(5), -1.10, folds=0.045, seed=1.4),
        [(x, y * 1.02, z - (0.1 if i % 2 else 0) - (0.22 if abs(i - 8) > 5 else 0)) for i, (x, y, z) in enumerate(section(1.16, 1.12, 1.0, d(3), -1.22, folds=0.05, seed=1.6))],
    ]
    cloth("Hood__Cloth", rows, inner="Hood__Trim")
    left = [r[0] for r in rows[4:-1]]
    right = [r[-1] for r in rows[4:-1]]
    hem("Hood__Cloth", left[::-1] + right, 0.085)  # the rolled edge round the face
    # a deep shadow behind the opening's upper corners is the inside's dark cloth


# ------------------------------------------------------------------ mantle (torso space)
def mantle():
    # a short cape falling over the shoulders with a torn hem, and the long cloak behind
    d = math.radians

    def torn(z, k, i):
        return z - (0.22 if i % 2 else 0) - 0.12 * math.sin(i * 2.4 + k)
    n = 22
    rows = [
        section(0.78, 0.72, 0.70, d(3), 1.16, n=n, power=2.2),
        section(1.10, 0.76, 0.74, d(3), 1.04, n=n, power=2.4, folds=0.02),
        section(1.34, 0.82, 0.80, d(4), 0.78, n=n, power=2.6, folds=0.04),
        section(1.42, 0.90, 0.86, d(6), 0.36, n=n, power=2.8, folds=0.05, seed=0.5),
    ]
    rows.append([(x * 1.03, y * 1.05, torn(0.06, 0, i)) for i, (x, y, z) in enumerate(section(1.42, 0.92, 0.88, d(8), 0, n=n, power=2.8, folds=0.06, seed=0.8))])
    cloth("Mantle__Cloth", rows, inner="Mantle__Trim", thick=0.05)
    m = 9
    back = []
    for z, w, y, f in ((0.9, 0.95, 0.66, 0.02), (0.2, 1.0, 0.86, 0.05), (-0.7, 1.08, 0.98, 0.09), (-1.6, 1.16, 1.12, 0.12)):
        back.append([(-w + 2 * w * i / m, y + f * math.sin(i * 2.1 + z), z) for i in range(m + 1)])
    back.append([(x * 1.02, y + 0.06, -2.15 - (0.3 if i % 2 else 0) - 0.1 * math.sin(i * 1.7)) for i, (x, y, z) in enumerate(back[-1])])
    for mat, off in (("Mantle__Cloth", 0.0), ("Mantle__Trim", 0.05)):
        b = bm_for(mat)
        g = [[b.verts.new((x, y - off, z)) for x, y, z in row] for row in back]
        for p, q in zip(g, g[1:]):
            for i in range(m):
                b.faces.new((p[i], p[i + 1], q[i + 1], q[i]) if off else (p[i], q[i], q[i + 1], p[i + 1]))
    # the clasp: the Order's bell in a circle
    b = bm_for("Mantle__Iron")
    v = bmesh.ops.create_cone(b, cap_ends=True, segments=12, radius1=0.24, radius2=0.24, depth=0.08)["verts"]
    bmesh.ops.transform(b, matrix=Matrix.Translation((0, -1.12, 0.52)) @ Matrix.Rotation(math.pi / 2 - 0.2, 4, "X"), verts=v)
    b = bm_for("Mantle__Trim")
    pts = [(-0.13, -0.1), (0.13, -0.1), (0.09, -0.04), (0.06, 0.1), (-0.06, 0.1), (-0.09, -0.04)]
    lo = [b.verts.new((x, -1.18 - z * 0.2, 0.52 + z)) for x, z in pts]
    b.faces.new(lo)
    hi = [b.verts.new((x, -1.13 - z * 0.2, 0.52 + z)) for x, z in pts]
    b.faces.new(hi[::-1])
    for i in range(6):
        b.faces.new((lo[i], hi[i], hi[(i + 1) % 6], lo[(i + 1) % 6]))


def quiver():
    # on the back, slanted, with arrow tails sticking out over the right shoulder
    m = Matrix.Translation((0.35, 0.75, 0.2)) @ Matrix.Rotation(math.radians(-25), 4, "Y")
    b = bm_for("Quiver__Leather")
    r = bmesh.ops.create_cube(b, size=1.0)
    bmesh.ops.transform(b, matrix=m @ Matrix.Diagonal((0.5, 0.45, 1.7, 1)), verts=r["verts"])
    for k, dx in enumerate((-0.12, 0.0, 0.12)):
        s = bm_for("Quiver__Wood")
        r = bmesh.ops.create_cube(s, size=1.0)
        bmesh.ops.transform(s, matrix=m @ Matrix.Translation((dx, 0, 1.15 + 0.05 * k)) @ Matrix.Diagonal((0.06, 0.06, 0.7, 1)),
                            verts=r["verts"])
        f = bm_for("Quiver__String")
        r = bmesh.ops.create_cube(f, size=1.0)
        bmesh.ops.transform(f, matrix=m @ Matrix.Translation((dx, 0, 1.45 + 0.05 * k)) @ Matrix.Diagonal((0.16, 0.03, 0.22, 1)),
                            verts=r["verts"])


# ------------------------------------------------------------------ weapons (arm space)
def sword():
    # the grip in the fist (z = -1), the blade forward along -Y
    z = -1.0
    box("Sword__Leather", (0, 0, z), (0.2, 0.62, 0.2))  # grip, through the fist
    box("Sword__Iron", (0, 0.4, z), (0.28, 0.18, 0.28))  # pommel
    box("Sword__Iron", (0, -0.38, z), (0.9, 0.14, 0.18))  # crossguard
    prism("Sword__Iron", [(-0.17, -0.45), (0.17, -0.45), (0.15, -2.7), (0.0, -3.05), (-0.15, -2.7)], z - 0.05, z + 0.05)
    box("Sword__Trim", (0, -1.4, z), (0.07, 1.6, 0.11))  # the fuller, a dark line down the blade


def bow():
    # upright in the left fist (z = -1), the limbs curving toward the front (-Y), the string behind
    z0 = -1.0
    segs = []
    n = 8
    for k in range(n + 1):
        t = k / n * 2 - 1  # -1 bottom .. 1 top
        z = z0 + t * 2.0
        y = -0.55 * (1 - t * t) + 0.05
        segs.append((z, y))
    for (za, ya), (zb, yb) in zip(segs, segs[1:]):
        mid = Vector((0, (ya + yb) / 2, (za + zb) / 2))
        length = math.hypot(zb - za, yb - ya)
        ang = math.atan2(yb - ya, zb - za)
        box("Bow__Wood", tuple(mid), (0.16, 0.16, length + 0.05), rot=(-ang, 0, 0))
    box("Bow__Leather", (0, -0.5, z0), (0.22, 0.22, 0.5))  # the grip wrap
    box("Bow__String", (0, segs[0][1] + 0.02, z0), (0.04, 0.04, 4.0))


hood()
mantle()
quiver()
sword()
bow()

col = bpy.context.scene.collection
objs = []
for key, b in meshes.items():
    if not key.startswith(("Hood", "Mantle__Cloth", "Mantle__Trim")):  # (open sheets are wound by hand)
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
    me = bpy.data.meshes.new(key)
    b.to_mesh(me)
    b.free()
    for p in me.polygons:
        p.use_smooth = False
    ob = bpy.data.objects.new(key, me)
    me.materials.append(MATS[key.split("__")[1]])
    col.objects.link(ob)
    objs.append(ob)

for name, loc in (("ANCHOR_O", (0, 0, 0)), ("ANCHOR_X", (2, 0, 0)), ("ANCHOR_Y", (0, 2, 0))):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=0.04)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    a = bpy.data.objects.new(name, me)
    a.location = loc
    col.objects.link(a)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=str(HERE / "export" / "Bandits.glb"), use_selection=True, export_apply=True,
                          export_materials="NONE")
print("EXPORTED", sorted(o.name for o in objs))

# preview: a blocky body wearing it all (sword in the right hand, bow in the left)
scene = bpy.context.scene
for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        pass
skin = bpy.data.materials.new("Skin")
skin.use_nodes = True
next(n for n in skin.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.6, 0.45, 0.33, 1)
body = {"Head": ((1.2, 1.2, 1.2), (0, 0, 4.6)), "Torso": ((2, 1, 2), (0, 0, 3)), "RArm": ((1, 1, 2), (-1.5, 0, 3)),
        "LArm": ((1, 1, 2), (1.5, 0, 3)), "RLeg": ((1, 1, 2), (-0.5, 0, 1)), "LLeg": ((1, 1, 2), (0.5, 0, 1))}
for nm, (size, loc) in body.items():
    bpy.ops.mesh.primitive_cube_add(location=loc)
    o = bpy.context.active_object
    o.name = nm
    o.scale = [s / 2 for s in size]
    o.data.materials.append(skin)
# in this preview the character faces -Y; its right side is -X
where = {"Hood": (0, 0, 4.6), "Mantle": (0, 0, 3), "Quiver": (0, 0, 3), "Sword": (-1.5, 0, 3), "Bow": (1.5, 0, 3)}
for o in objs:
    o.location = where[o.name.split("__")[0]]
for o in bpy.data.objects:
    if o.name.startswith("ANCHOR"):
        o.hide_render = True
w = bpy.data.worlds.new("W")
scene.world = w
w.use_nodes = True
next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs["Color"].default_value = (0.5, 0.5, 0.5, 1)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 4
sun.rotation_euler = (math.radians(45), 0, math.radians(30))
col.objects.link(sun)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
col.objects.link(cam)
scene.camera = cam
scene.render.resolution_x, scene.render.resolution_y = 600, 700
for vn, loc, rot in (("front", (0.5, -15, 3.2), (90, 0, 2)), ("back", (-3, 9, 4.5), (80, 0, 198)),
                     ("q", (-7, -8, 6.5), (68, 0, -40))):
    cam.location = loc
    cam.rotation_euler = [math.radians(a) for a in rot]
    scene.render.filepath = str(HERE / "out" / f"_bandit_{vn}.png")
    bpy.ops.render.render(write_still=True)
print("RENDERED")
