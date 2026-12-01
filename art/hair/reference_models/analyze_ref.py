"""Load one reference hair (.obj exported from Studio, centred by split_obj.py) onto the kit's R6
dummy and MEASURE how it is built: its separate pieces (locks), where each starts and ends, its
length, width, thickness, and how they stack. Run as a style through the kit:

    set HAIR_REF=<file>.obj   (its HairAttachment is read from attachments.json)
    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- analyze_ref.py REF_<name> study

Roblox (X right, Y up, Z back) -> Blender (X right, Y back, Z up): (x, y, z) -> (x, z, y).
The R6 head's HairAttachment sits 0.6 above the head centre, so the head centre in the mesh is
attachment - (0, 0.6, 0); it is placed on the dummy's head centre (0, 0, 4.6).
"""
import os
import json
import bmesh
from mathutils import Vector, Matrix

ref = os.environ["HAIR_REF"]
# the accessory's HairAttachment CFrame in the Handle (x, y, z, R00..R22), from attachments.json
aid = os.path.basename(ref).split("_")[0]
att = json.load(open(os.path.join(os.path.dirname(ref), "attachments.json")))[aid]
R = Matrix(((att[3], att[4], att[5]), (att[6], att[7], att[8]), (att[9], att[10], att[11])))
# the head's frame in the Handle: the attachment frame moved 0.6 down (the R6 head's HairAttachment
# sits 0.6 above its centre); the attachment can be ROTATED (the goggles hair is turned 90 degrees)
head_p = Vector(att[:3]) + R @ Vector((0, -0.6, 0))
Rt = R.transposed()


def to_b(x, y, z):
    v = Rt @ (Vector((x, y, z)) - head_p)            # into the head's frame (Roblox axes)
    return Vector((v.x, v.z, v.y + 4.6))


verts, faces = [], []
for line in open(ref, encoding="utf-8", errors="ignore"):
    t = line.split()
    if not t:
        continue
    if t[0] == "v":
        verts.append(to_b(*map(float, t[1:4])))
    elif t[0] == "f":
        faces.append([int(c.split("/")[0]) - 1 for c in t[1:]])

me = bpy.data.meshes.new("REF")
me.from_pydata([tuple(v) for v in verts], [], faces)
me.update()
bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)   # Studio splits vertices at UV seams
bm.to_mesh(me)
bm.free()
ob = bpy.data.objects.new("REF", me)
col.objects.link(ob)
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.separate(type="LOOSE")
bpy.ops.object.mode_set(mode="OBJECT")
parts = [o for o in col.objects if o.name.startswith("REF")]


def pca(pts):
    n = len(pts)
    c = sum(pts, Vector()) / n
    cov = [[0.0] * 3 for _ in range(3)]
    for p in pts:
        d = p - c
        for i in range(3):
            for j in range(3):
                cov[i][j] += d[i] * d[j] / n
    # power iteration for the 3 axes
    axes = []
    m = Matrix(cov)
    for _ in range(3):
        v = Vector((0.577, 0.577, 0.577))
        for _ in range(60):
            w = m @ v
            for a in axes:
                w -= a * w.dot(a)
            if w.length < 1e-12:
                break
            v = w.normalized()
        axes.append(v)
    ext = []
    for a in axes:
        s = [(p - c).dot(a) for p in pts]
        ext.append(max(s) - min(s))
    return c, axes, ext


rows = []
for o in parts:
    pts = [v.co.copy() for v in o.data.vertices]
    c, axes, ext = pca(pts)
    top = max(pts, key=lambda p: p.z)
    bot = min(pts, key=lambda p: p.z)
    area = sum(p.area for p in o.data.polygons)
    rows.append(dict(name=o.name, verts=len(pts), tris=sum(len(p.vertices) - 2 for p in o.data.polygons),
                     centre=[round(v, 3) for v in c], top=[round(v, 3) for v in top],
                     bottom=[round(v, 3) for v in bot], length=round(ext[0], 3), width=round(ext[1], 3),
                     depth=round(ext[2], 3), area=round(area, 4)))
rows.sort(key=lambda r: -r["area"])
for i, r in enumerate(rows):
    bpy.data.objects[r["name"]].name = f"P{i:02d}"
    r["name"] = f"P{i:02d}"
out_dir = os.path.join(os.getcwd(), "out")
os.makedirs(out_dir, exist_ok=True)
tag = os.path.splitext(os.path.basename(ref))[0]
with open(os.path.join(out_dir, f"{tag}_parts.json"), "w") as fh:
    json.dump(rows, fh, indent=1)
print("PARTS", len(rows), "total tris", sum(r["tris"] for r in rows))
for r in rows[:40]:
    print("PART", r["name"], r["verts"], "v", "len", r["length"], "wid", r["width"], "dep", r["depth"],
          "top", r["top"], "bot", r["bottom"])
