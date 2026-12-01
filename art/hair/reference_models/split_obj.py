"""Split a multi-object Studio export (one .obj with groups Handle1, Handle2, ...) into one .obj per
hair, named by asset id, each moved back to the origin. The hairs were lined up in Studio along X,
4 studs apart, in the order of REFERENCES.md, so the group's centre X tells which hair it is.

    python split_obj.py Nomes.obj
"""
import sys

ORDER = ["132700104935097_CatboyAshBlonde", "13388773290_MessyPunkCatBeanie", "17107484044_AnimeGirlBluePink",
         "77302733250920_WhiteAnimeCat", "108400620530298_BlackMessyWindyScarf", "115731064853500_WhiteMessyPunkGoggles",
         "17106982150_AnimeGirlWhite", "74826411010068_CutePigtailsBows", "88771289734076_BlackMessyWolfcut",
         "97008407638139_SuperFluffyCatEars", "126335321442619_MikuHeadphonesNew"]

src = sys.argv[1]
V, VT, VN = [], [], []
groups, cur = {}, None
for line in open(src, encoding="utf-8", errors="ignore"):
    t = line.split()
    if not t:
        continue
    if t[0] == "v":
        V.append(tuple(map(float, t[1:4])))
    elif t[0] == "vt":
        VT.append(t[1:3])
    elif t[0] == "vn":
        VN.append(t[1:4])
    elif t[0] == "g":
        cur = t[1]
        groups.setdefault(cur, [])
    elif t[0] == "f" and cur:
        groups[cur].append(t[1:])

for g, faces in groups.items():
    vids = sorted({int(c.split("/")[0]) for f in faces for c in f})
    xs = [V[i - 1][0] for i in vids]
    cx = (min(xs) + max(xs)) / 2
    slot = round(cx / 4)
    name = ORDER[slot] if 0 <= slot < len(ORDER) else g
    ys = [V[i - 1][1] for i in vids]
    zs = [V[i - 1][2] for i in vids]
    c = (cx, (min(ys) + max(ys)) / 2, (min(zs) + max(zs)) / 2)
    vmap, tmap, nmap = {}, {}, {}
    out = [f"# {name} (from {src} {g}), centred at the origin\n", f"o {name}\n"]
    body = []
    for f in faces:
        refs = []
        for corner in f:
            p = corner.split("/") + ["", ""]
            vi = int(p[0])
            if vi not in vmap:
                vmap[vi] = len(vmap) + 1
                x, y, z = V[vi - 1]
                out.append(f"v {x - c[0]:.5f} {y - c[1]:.5f} {z - c[2]:.5f}\n")
            r = str(vmap[vi])
            ti = p[1]
            if ti:
                ti = int(ti)
                if ti not in tmap:
                    tmap[ti] = len(tmap) + 1
                    out.append("vt " + " ".join(VT[ti - 1]) + "\n")
                r += "/" + str(tmap[ti])
            else:
                r += "/"
            ni = p[2]
            if ni:
                ni = int(ni)
                if ni not in nmap:
                    nmap[ni] = len(nmap) + 1
                    out.append("vn " + " ".join(VN[ni - 1]) + "\n")
                r += "/" + str(nmap[ni])
            refs.append(r)
        body.append("f " + " ".join(refs) + "\n")
    with open(f"{name}.obj", "w", encoding="utf-8") as fh:
        fh.writelines(out + body)
    print(g, "->", f"{name}.obj", len(vmap), "verts", len(faces), "faces")
