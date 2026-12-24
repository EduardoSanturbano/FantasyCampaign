"""The game's dice, modelled like real tabletop dice: d4, d6, d8, d10, d12, d20, edges softly
rounded. Numbers are not in the mesh: the game writes them on the faces (gold on dark resin), so
this script also writes each face's centre, normal, label direction and number.

    blender -b --python dice.py

Writes:
  export/Dice.glb                 each die at its own X offset (Die_d4 ... Die_d20), plus anchors
  out/dice_sheet.png              a preview
  ../../src/shared/DiceData.luau  per die: size and faces { c, n, up, r, v } in ROBLOX axes
                                  (x, z, -y of Blender), relative to the die's centre; d4: corner
                                  labels (a d4 is read at its top vertex), "top" vertices per value

Numbering follows real dice: opposite faces add up to sides + 1 (d4: one value per vertex).
"""

import json
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
(HERE / "export").mkdir(exist_ok=True)
(HERE / "out").mkdir(exist_ok=True)
PHI = (1 + 5 ** 0.5) / 2

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)


def d10_vertices():
    # pentagonal trapezohedron: two rings of 5 (offset by 36 degrees) at z = +-a, apexes at
    # z = +-h, h chosen so each kite (apex, ring, other ring, ring) is planar
    a = 0.105
    up = [Vector((math.cos(math.radians(72 * k)), math.sin(math.radians(72 * k)), a)) for k in range(5)]
    low = [Vector((math.cos(math.radians(72 * k + 36)), math.sin(math.radians(72 * k + 36)), -a)) for k in range(5)]
    p0, p1, p2 = up[0], low[0], up[1]
    n = (p1 - p0).cross(p2 - p0)
    # plane n . (x - p0) = 0 at x = (0, 0, h)
    h = (n.dot(p0) - n.x * 0 - n.y * 0) / n.z
    return up + low + [Vector((0, 0, h)), Vector((0, 0, -h))]


SHAPES = {
    "d4": [Vector(v) for v in ((1, 1, 1), (1, -1, -1), (-1, 1, -1), (-1, -1, 1))],
    "d6": [Vector((x, y, z)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)],
    "d8": [Vector(v) for v in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))],
    "d10": d10_vertices(),
    "d12": [Vector((x, y, z)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    + [Vector(v) for s1 in (-1, 1) for s2 in (-1, 1) for v in ((0, s1 / PHI, s2 * PHI), (s1 / PHI, s2 * PHI, 0), (s1 * PHI, 0, s2 / PHI))],
    "d20": [Vector(v) for s1 in (-1, 1) for s2 in (-1, 1) for v in ((0, s1, s2 * PHI), (s1, s2 * PHI, 0), (s2 * PHI, 0, s1))],
}
# circumradius in studs: about the size of a real die next to a character
RADIUS = {"d4": 0.95, "d6": 0.85, "d8": 0.8, "d10": 0.78, "d12": 0.82, "d20": 0.86}
SIDES = {"d4": 4, "d6": 6, "d8": 8, "d10": 10, "d12": 12, "d20": 20}


def to_roblox(v):
    return [round(v.x, 4), round(v.z, 4), round(-v.y, 4)]


def build(name):
    pts = SHAPES[name]
    rmax = max(p.length for p in pts)
    pts = [p * (RADIUS[name] / rmax) for p in pts]
    bm = bmesh.new()
    for p in pts:
        bm.verts.new(p)
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(1.0), verts=bm.verts, edges=bm.edges)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    faces = [f for f in bm.faces]
    assert len(faces) == SIDES[name], (name, len(faces))
    data = []
    for f in faces:
        c = f.calc_center_median()
        n = f.normal.normalized()
        v0, v1 = f.verts[0].co, f.verts[1].co
        up = ((v0 + v1) / 2 - c).normalized()  # toward an edge midpoint
        inr = min(((e.verts[0].co + e.verts[1].co) / 2 - c).length for e in f.edges)
        data.append({"c": c.copy(), "n": n.copy(), "up": up, "r": inr, "verts": [v.co.copy() for v in f.verts]})
    # numbering: opposite faces add to sides + 1
    sides = SIDES[name]
    values = {}
    if name != "d4":
        used = set()
        k = 1
        order = sorted(range(len(data)), key=lambda i: (-data[i]["n"].z, math.atan2(data[i]["n"].y, data[i]["n"].x)))
        for i in order:
            if i in used:
                continue
            j = min((j for j in range(len(data)) if j != i and j not in used), key=lambda j: (data[j]["n"] + data[i]["n"]).length)
            values[i], values[j] = k, sides + 1 - k
            used |= {i, j}
            k += 1
    # mesh object with soft edges
    me = bpy.data.meshes.new("Die_" + name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("Die_" + name, me)
    bpy.context.scene.collection.objects.link(ob)
    bev = ob.modifiers.new("Bevel", "BEVEL")
    bev.width = RADIUS[name] * 0.07
    bev.segments = 3
    bev.limit_method = "ANGLE"
    for p in me.polygons:
        p.use_smooth = False
    wn = ob.modifiers.new("Normals", "WEIGHTED_NORMAL")
    wn.keep_sharp = True
    # face data in Roblox axes
    out = {"radius": RADIUS[name], "sides": sides, "faces": []}
    if name == "d4":
        vert_value = {}
        for i, p in enumerate(pts):
            vert_value[tuple(round(x, 5) for x in p)] = i + 1
        out["vertices"] = []
        for i, p in enumerate(pts):
            out["vertices"].append({"p": to_roblox(p), "v": i + 1})
        for f in data:
            for v in f["verts"]:
                corner = f["c"] + (v - f["c"]) * 0.52
                out["faces"].append({
                    "c": to_roblox(corner), "n": to_roblox(f["n"]), "up": to_roblox((v - f["c"]).normalized()),
                    "r": round(f["r"] * 0.55, 4), "v": vert_value[tuple(round(x, 5) for x in v)],
                })
    else:
        for i, f in enumerate(data):
            out["faces"].append({"c": to_roblox(f["c"]), "n": to_roblox(f["n"]), "up": to_roblox(f["up"]),
                                 "r": round(f["r"], 4), "v": values[i]})
    return ob, out


dice = {}
for i, name in enumerate(SHAPES):
    ob, out = build(name)
    ob.location = (i * 3, 0, 0)
    dice[name] = out
    print("DIE", name, len(out["faces"]), "faces")

# anchors like the tavern props: origin, +X, +Y (to recover the axes after import)
for an, loc in (("ANCHOR_O", (0, -4, 0)), ("ANCHOR_X", (2, -4, 0)), ("ANCHOR_Y", (0, -2, 0))):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=0.04)
    me = bpy.data.meshes.new(an)
    bm.to_mesh(me)
    bm.free()
    a = bpy.data.objects.new(an, me)
    a.location = loc
    bpy.context.scene.collection.objects.link(a)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=str(HERE / "export" / "Dice.glb"), use_selection=True, export_apply=True,
                          export_materials="NONE")
print("EXPORTED")

# --- the Luau data file
lines = ["--!strict", "-- GENERATED by art/dice/dice.py: do not edit by hand.",
         "-- Per die: its circumradius (studs) and its faces in Roblox axes relative to the die's centre:",
         "-- c = label centre, n = outward normal, up = the label's up direction, r = room for the label,",
         "-- v = the number. d4: labels sit at the corners and `vertices` gives each value's top vertex.",
         "", "return {"]


def vec(v):
    return f"Vector3.new({v[0]}, {v[1]}, {v[2]})"


for name, d in dice.items():
    lines.append(f"\t{name} = {{")
    lines.append(f"\t\tsides = {d['sides']},")
    lines.append(f"\t\tradius = {d['radius']},")
    lines.append("\t\tfaces = {")
    for f in d["faces"]:
        lines.append(f"\t\t\t{{ c = {vec(f['c'])}, n = {vec(f['n'])}, up = {vec(f['up'])}, r = {f['r']}, v = {f['v']} }},")
    lines.append("\t\t},")
    if "vertices" in d:
        lines.append("\t\tvertices = {")
        for v in d["vertices"]:
            lines.append(f"\t\t\t{{ p = {vec(v['p'])}, v = {v['v']} }},")
        lines.append("\t\t},")
    lines.append("\t},")
lines.append("}")
Path(HERE / "../../src/shared/DiceData.luau").resolve().write_text("\n".join(lines) + "\n", encoding="utf-8")
print("DATA written")

# --- preview
scene = bpy.context.scene
for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        pass
mat = bpy.data.materials.new("Resin")
mat.use_nodes = True
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Base Color"].default_value = (0.25, 0.03, 0.03, 1)
bsdf.inputs["Roughness"].default_value = 0.3
for ob in bpy.data.objects:
    if ob.name.startswith("Die_"):
        ob.data.materials.append(mat)
    elif ob.name.startswith("ANCHOR"):
        ob.hide_render = True
w = bpy.data.worlds.new("W")
scene.world = w
w.use_nodes = True
next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs["Color"].default_value = (0.5, 0.5, 0.5, 1)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 4
sun.rotation_euler = (math.radians(45), 0, math.radians(30))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.location = (7.5, -9, 5)
cam.rotation_euler = (math.radians(62), 0, 0)
scene.render.resolution_x, scene.render.resolution_y = 1400, 500
scene.render.filepath = str(HERE / "out" / "dice_sheet.png")
bpy.ops.render.render(write_still=True)
print("SHEET")
