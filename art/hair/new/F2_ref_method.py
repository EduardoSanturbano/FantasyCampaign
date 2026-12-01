"""F2: a feminine long hair modelled ONLY from what the 10 reference hairs showed (no older rule,
no folded-paper locks, no seams). What the references are made of:

- a MAIN BODY: one closed, thick shell over the head that already includes the long back, with
  vertical RIDGES (studies 2, 4, 7, 10) and a ZIG-ZAG hem of points at different heights; open only
  at the face; low poly (edges ~0.15-0.25);
- THICK CLOSED BUNDLES (0.15-0.5 thick, lens-shaped section, few sides) for the fringe and the side
  locks; the fringe comes out of ONE part on top, two big curtain pieces over smaller ones;
- SIDE LOCKS starting hidden at ear level, hanging in front of the shoulders, flaring a little out;
- a FEW thin ribbons (~0.03 thick) as accents, at the front and on top;
- volume off the head: forehead ~0.08, sides ~0.2, top ~0.25, back ~0.26; ~4k triangles.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- F2_ref_method.py F2 study
"""
import bmesh

HC = Vector((0.0, 0.0, 4.6))


def smooth(k):
    k = min(max(k, 0.0), 1.0)
    return k * k * (3 - 2 * k)


def make_mesh(name, verts, faces, uvs=None, solid=0.0, tone=2):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.update()
    bm = bmesh.new()
    bm.from_mesh(me)
    uvl = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for loop in f.loops:
            c = loop.vert.co
            u = (math.atan2(c.x, -c.y) / (2 * math.pi) * 5) % 1.0
            loop[uvl].uv = ((tone + 0.1 + 0.8 * u) / TONES, 0.3 + 0.4 * min(max((c.z - 2.4) / 3.6, 0.0), 1.0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    ob.data.materials.append(MAT)
    col.objects.link(ob)
    if solid:
        m = ob.modifiers.new("thick", "SOLIDIFY")
        m.thickness = solid
        m.offset = -1.0
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier=m.name)
    return ob


# --- the MAIN BODY ------------------------------------------------------------------------------
def body_offset(theta, phi):
    a = abs(((phi + 180) % 360) - 180) / 180            # 0 front .. 1 back
    side = 0.08 + 0.12 * smooth(a / 0.5) + 0.06 * smooth((a - 0.5) / 0.5)
    top = 1 - smooth((theta - 25) / 45)
    return side + (0.25 - side) * top


def ridge(j):
    return 0.06 if j % 2 == 0 else -0.015                # vertical ridges: alternate columns


def build_body():
    NP = 24
    P = [j * 360 / NP for j in range(NP)]
    verts, idx = [], {}

    def add(key, v):
        idx[key] = len(verts)
        verts.append(v)

    # the head part: rows down the head; the face is left open below the forehead
    TH = [4, 16, 28, 40, 52, 64, 76, 88, 100, 112]
    for i, th in enumerate(TH):
        for j, ph in enumerate(P):
            a = abs(((ph + 180) % 360) - 180)
            if th > 50 and a < 50 + 40 * smooth((th - 50) / 60):
                continue                                  # the face opening
            add((i, j), head_point(th, ph, body_offset(th, ph) + ridge(j)))
    # the long back: rows below the head, behind the shoulders, down to the zig-zag hem
    ZB = [3.8, 3.45, 3.1, 2.8]
    for r, z in enumerate(ZB):
        i = len(TH) + r
        for j, ph in enumerate(P):
            a = abs(((ph + 180) % 360) - 180)
            if a < 100:
                continue
            last = verts[idx[(len(TH) - 1, j)]] if (len(TH) - 1, j) in idx else None
            if last is None:
                continue
            spread = 1.0 + 0.12 * (r + 1) / len(ZB)
            x = last.x * spread
            y = max(last.y, 0.66) + 0.03 * r + (ridge(j) if a > 110 else 0)
            zz = z
            if r == len(ZB) - 1:                          # the hem: points at different heights
                zz = z - (0.28 + 0.12 * math.sin(j * 2.3)) if j % 2 == 0 else z + 0.12
            add((i, j), Vector((x, y, zz)))
    faces = []
    rows = len(TH) + len(ZB)
    for i in range(rows - 1):
        for j in range(NP):
            k = (j + 1) % NP
            q = [idx.get((i, j)), idx.get((i, k)), idx.get((i + 1, k)), idx.get((i + 1, j))]
            if all(v is not None for v in q):
                faces.append(q)
            else:
                t = [v for v in q if v is not None]
                if len(t) == 3:
                    faces.append(t)
    # close the crown
    top = len(verts)
    verts.append(head_point(0.5, 0, body_offset(0, 0)))
    for j in range(NP):
        a_, b_ = idx.get((0, j)), idx.get((0, (j + 1) % NP))
        if a_ is not None and b_ is not None:
            faces.append([top, a_, b_])
    return make_mesh("F2_Body", verts, faces, solid=0.06, tone=2)


build_body()


# --- THICK CLOSED BUNDLES -------------------------------------------------------------------------
def bundle(name, pts, width, thick, tone, *, widest=0.3, root_w=0.5, rings=9):
    """A closed bundle along a curve: a lens-shaped section (6 sides), faces flat and few; full at
    `widest`, narrowing to a point at the tip, closed at the root."""
    path = _catmull(pts, rings - 1)
    verts, faces = [], []
    prev_s = None
    for i, p in enumerate(path):
        t = i / (len(path) - 1)
        tan = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        n = p - HC
        n = (n - tan * n.dot(tan)).normalized()
        s = tan.cross(n).normalized()
        if prev_s is not None and s.dot(prev_s) < 0:
            s = -s
        prev_s = s
        k = root_w + (1 - root_w) * smooth(t / widest) if t < widest else 1 - smooth((t - widest) / (1 - widest)) ** 1.3
        w, h = width * k / 2, thick * k / 2
        sec = [(1, 0), (0.45, 1), (-0.45, 1), (-1, 0), (-0.45, -0.6), (0.45, -0.6)]
        for a, b in sec:
            verts.append(p + s * (a * w) + n * (b * h))
    nr = len(path)
    for i in range(nr - 1):
        for j in range(6):
            a, b = i * 6 + j, i * 6 + (j + 1) % 6
            faces.append([a, b, b + 6, a + 6])
    faces.append(list(range(5, -1, -1)))                  # root cap
    return make_mesh(name, verts, faces, tone=tone)


def head_front_y(x, z, off):
    c = max(-1.0, min(1.0, (z - HEAD_C) / HEAD_R))
    st = math.sqrt(max(1 - (abs(c) ** (HEAD_P / 2)) ** 2, 0.0))
    rho = HEAD_R * st ** (2 / HEAD_P)
    return -math.sqrt(max(rho * rho - x * x, 0.0)) - off


# the FRINGE: out of one part on top (slightly to one side), two big curtains over smaller ones
PART = Vector((0.06, -0.3, 5.5))


def fringe_bundle(name, tip_x, tip_z, width, thick, tone, off):
    hair_z = 5.08
    mid = Vector((PART.x + (tip_x - PART.x) * 0.45, 0.0, hair_z))
    mid.y = head_front_y(mid.x, hair_z, off + 0.05)
    tip = Vector((tip_x, head_front_y(tip_x, tip_z, off), tip_z))
    up = PART.lerp(mid, 0.5) + Vector((0, -0.03, 0.025))  # a small lift off the head
    return bundle(name, [PART, up, mid, tip], width, thick, tone, widest=0.35, root_w=0.35)


# under layer: small ones across the middle; over them two big curtains parting; the outer ones frame
# the face (different widths and lengths, covering the forehead edge to edge)
for k, (x, z, w) in enumerate(((-0.28, 4.66, 0.3), (-0.1, 4.6, 0.3), (0.08, 4.64, 0.28), (0.26, 4.7, 0.3))):
    fringe_bundle(f"F2_FringeU{k}", x, z, w, 0.1, (k + 1) % 4, 0.07)
fringe_bundle("F2_FringeL", -0.3, 4.55, 0.5, 0.13, 2, 0.105)
fringe_bundle("F2_FringeR", 0.34, 4.6, 0.46, 0.13, 1, 0.11)
fringe_bundle("F2_FringeLo", -0.54, 4.35, 0.34, 0.12, 3, 0.13)
fringe_bundle("F2_FringeRo", 0.56, 4.42, 0.32, 0.12, 2, 0.13)


# SIDE LOCKS: from ear level, hidden under the body, in front of the shoulders, flaring a little
def side_lock(name, s, width, tip_z, tone, out=0.0):
    pts = [Vector((s * 0.6, 0.05, 4.55)), Vector((s * 0.68, -0.52, 4.12)),
           Vector((s * (0.74 + out * 0.5), -0.62, 3.65)), Vector((s * (0.8 + out), -0.64, tip_z))]
    return bundle(name, pts, width, 0.16, tone, widest=0.25, root_w=0.6, rings=10)


for s in (1, -1):
    tag = "R" if s > 0 else "L"
    side_lock(f"F2_Side{tag}0", s, 0.38, 2.95, 2)
    side_lock(f"F2_Side{tag}1", s, 0.26, 3.3, 3, out=0.12)


# BACK LAYERS over the body (studies 2, 10): two wide mirrored pieces and a narrower middle one
def back_layer(name, phi, width, tip_z, tone, flare=0.0):
    top = head_point(14, phi, 0.3)
    mid = head_point(70, phi, 0.32)
    low = head_point(108, phi, 0.3)
    low.y = max(low.y, 0.72)
    tip = Vector((low.x * (1.05 + flare), max(low.y, 0.74) + 0.04, tip_z))
    return bundle(name, [top, mid, low, tip], width, 0.14, tone, widest=0.5, root_w=0.5, rings=10)


back_layer("F2_BackL", 205, 0.62, 2.9, 1, 0.1)
back_layer("F2_BackR", 155, 0.62, 2.85, 3, 0.1)
back_layer("F2_BackM", 180, 0.4, 2.65, 2)


# a FEW THIN RIBBONS: front and top only
def ribbon(name, pts, width, tone):
    return bundle(name, pts, width, 0.03, tone, widest=0.3, root_w=0.3, rings=7)


ribbon("F2_Rib0", [PART, Vector((0.25, -0.5, 5.45)), Vector((0.42, -0.66, 5.1)), Vector((0.5, -0.7, 4.85))], 0.13, 3)
ribbon("F2_Rib1", [PART, Vector((-0.2, -0.52, 5.42)), Vector((-0.4, -0.66, 5.0))], 0.12, 1)
ribbon("F2_Rib2", [Vector((0.0, 0.1, 5.82)), Vector((0.12, 0.0, 6.02)), Vector((0.28, -0.12, 5.95))], 0.1, 2)
ribbon("F2_Rib3", [Vector((-0.6, -0.2, 5.3)), Vector((-0.8, -0.35, 5.0)), Vector((-0.86, -0.5, 4.7))], 0.12, 3)
