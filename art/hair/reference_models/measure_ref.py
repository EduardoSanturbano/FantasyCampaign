"""Numbers on a loaded reference (REF_<name>.blend): the main body (P00) and the loose pieces."""
import bpy, bmesh, math, json, os
from mathutils import Vector
HC, HR, HP = 4.6, 0.6, 3.2
def head_r(z):   # head radius in plan at height z (R6 head: superellipse profile, round in plan)
    dz = abs(z - HC) / HR
    return HR * max(1 - dz ** HP, 0) ** (1 / HP) if dz < 1 else 0.0
P = {o.name: o for o in bpy.data.objects if o.name.startswith("P") and o.type == "MESH"}
main = P["P00"]
bm = bmesh.new(); bm.from_mesh(main.data)
bound = sum(1 for e in bm.edges if e.is_boundary); nonman = sum(1 for e in bm.edges if not e.is_manifold)
el = sum(e.calc_length() for e in bm.edges) / len(bm.edges)
print("MAIN verts", len(bm.verts), "tris", len(bm.faces), "boundary edges", bound, "non-manifold", nonman, "mean edge %.3f" % el)
# how far the body stands off the head, by direction (front/side/back/top)
vs = [v.co for v in main.data.vertices]
for name, f in (("front", lambda p: p.y < -0.3 and abs(p.x) < 0.3), ("side", lambda p: abs(p.x) > 0.45 and abs(p.y) < 0.3),
                ("back", lambda p: p.y > 0.3 and abs(p.x) < 0.3), ("top", lambda p: p.z > 5.15 and math.hypot(p.x, p.y) < 0.3)):
    sel = [p for p in vs if f(p)]
    if not sel: continue
    if name == "top":
        off = [p.z - 5.2 for p in sel]
    else:
        off = [math.hypot(p.x, p.y) - head_r(p.z) for p in sel if 4.0 < p.z < 5.2]
    if off: print("OFFSET", name, "n", len(off), "min %.3f mean %.3f max %.3f" % (min(off), sum(off) / len(off), max(off)))
zs = [p.z for p in vs]; print("MAIN z range %.2f..%.2f (head 4.0..5.2)" % (min(zs), max(zs)))
for zc in (5.4, 5.2, 5.0, 4.8, 4.6, 4.4, 4.2, 4.0):
    sl = [p for p in vs if abs(p.z - zc) < 0.05]
    if sl: print("WIDTH z %.1f  x %.2f..%.2f  y %.2f..%.2f" % (zc, min(p.x for p in sl), max(p.x for p in sl), min(p.y for p in sl), max(p.y for p in sl)))
# loose pieces: hair-like (thin curved ribbons) vs accessory (goggles: chunky)
rows = json.load(open(os.environ["PARTS_JSON"]))
small = [r for r in rows if r["name"] != "P00"]
thin = [r for r in small if r["depth"] < 0.12 and r["length"] > 0.25]
print("LOOSE pieces", len(small), "thin ribbons", len(thin))
if thin:
    for k in ("length", "width", "depth"):
        v = sorted(r[k] for r in thin); print("RIBBON", k, "median %.3f range %.3f..%.3f" % (v[len(v) // 2], v[0], v[-1]))
    where = {"top": 0, "front": 0, "side": 0, "back": 0}
    for r in thin:
        c = r["centre"]
        if c[2] > 5.45: where["top"] += 1
        elif c[1] < -0.35: where["front"] += 1
        elif c[1] > 0.35: where["back"] += 1
        else: where["side"] += 1
    print("RIBBON where", where)
