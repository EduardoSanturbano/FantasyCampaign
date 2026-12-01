"""F1: a feminine long, calm hair, made from scratch with what the 10 reference hairs taught
(notes.md, "What the 10 references teach"):

1. a BASE that already covers the head: a cap over the scalp, open only at the face (no seams to
   hide the scalp);
2. thick folded LOCKS over it: the back in two tiers (an under tier peeking between the top one),
   the fringe from ONE part on top, side locks that start HIDDEN at ear level and hang in front;
3. only a FEW thin accents, at the front and on top (calm, not fluffy; none on the back);
4. volume: ~0.25 on top and at the back, ~0.12 at the sides, ~0.06 at the forehead;
5. budget ~4-4.5k triangles; detail at the front.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- F1_long_calm.py F1 study
"""
import bmesh


def smooth(k):
    k = min(max(k, 0.0), 1.0)
    return k * k * (3 - 2 * k)


def hairline(phi):
    """How far down the head (theta) the cap goes at each side angle: high at the forehead, down to
    the ear at the sides, all the way down at the back."""
    a = abs(((phi + 180) % 360) - 180)
    return 50 + 62 * smooth((a - 25) / 85)


def volume(theta, phi):
    """Distance of the hair surface from the head: close at the forehead, a little more at the
    sides, most on top and at the back."""
    a = abs(((phi + 180) % 360) - 180) / 180          # 0 front .. 1 back
    top = 1 - smooth((theta - 20) / 60)                # 1 on top .. 0 at the middle of the head
    side = 0.06 + 0.07 * smooth(a / 0.5) + 0.1 * smooth((a - 0.5) / 0.5)
    return side + (0.24 - side) * top * 0.9


def cap_point(theta, phi, extra=0.0):
    p = head_point(theta, phi, volume(theta, phi) + extra)
    if theta < 70:                                      # round on top (no square silhouette)
        p = p.lerp(round_out(p, volume(theta, phi) + extra), 1 - smooth((theta - 40) / 30))
    return p


# --- 1. the BASE: a cap over the scalp, open at the face ---------------------------------------
def build_cap(name, tone=0):
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    T = [i * 9.0 for i in range(14)]                 # theta 0..117
    P = [j * 360 / 28 for j in range(28)]            # around
    grid = {}
    for i, th in enumerate(T):
        for j, ph in enumerate(P):
            if th <= hairline(ph) + 4:
                grid[(i, j)] = bm.verts.new(cap_point(max(th, 0.5), ph, -0.02))
    for i in range(1, len(T) - 1):
        for j in range(len(P)):
            k = (j + 1) % len(P)
            q = [grid.get((i, j)), grid.get((i, k)), grid.get((i + 1, k)), grid.get((i + 1, j))]
            q = [v for v in q if v is not None]
            if len(q) >= 3 and len(set(q)) == len(q):
                try:
                    f = bm.faces.new(q)
                except ValueError:
                    continue
                for loop in f.loops:
                    c = loop.vert.co
                    u = (math.atan2(c.x, -c.y) / (2 * math.pi) * 6) % 1.0
                    loop[uv].uv = ((tone + 0.1 + 0.8 * u) / TONES, c.z / 3)
    # close the top: a fan from the crown to the first ring (the pole left a hole)
    top = bm.verts.new(cap_point(0.5, 0, -0.02))
    for j in range(len(P)):
        a, b = grid.get((1, j)), grid.get((1, (j + 1) % len(P)))
        if a and b:
            f = bm.faces.new((top, a, b))
            for loop in f.loops:
                loop[uv].uv = ((tone + 0.5) / TONES, loop.vert.co.z / 6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # outward: the face normals must point away from the head
    if sum((f.normal.dot(f.calc_center_median() - Vector((0, 0, 4.6))) for f in bm.faces)) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p_ in me.polygons:
        p_.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    ob.data.materials.append(MAT)
    col.objects.link(ob)
    return ob


build_cap("F1_Cap", tone=2)

FOLD_CALM = 125


def lock_on(name, pts, width, tone, *, taper=0.82, segs=18, root=0.08, thick=0.022, fold=FOLD_CALM):
    return strand(name, col, MAT, pts, width, thick=thick, fold=fold, swell=1.0, peak=0.05,
                  taper_from=taper, taper_pow=1.0, segs=segs, root_round=root, tone=tone)


# --- 2a. the BACK: two tiers of wide locks down to mid-back --------------------------------------
def back_lock(name, phi, width, tip_z, tone, extra, curl=0.0):
    head = [cap_point(th, phi, extra + 0.03) for th in (6, 30, 56, 82, 104)]
    leave = head[-1]
    pts = list(head)
    for k in range(1, 6):
        f = k / 5
        x = leave.x * (1.0 + 0.1 * math.sin(math.pi * f) - 0.18 * f) + curl * f * f
        y = max(leave.y + 0.12 * math.sin(math.pi * f * 0.5), 0.66) + 0.05 * math.sin(math.pi * f)
        pts.append(Vector((x, y, leave.z + (tip_z - leave.z) * f)))
    return lock_on(name, pts, width, tone, segs=13)


# under tier: shorter, between the top-tier locks (fills the gaps)
for k, phi in enumerate((128, 152, 180, 208, 232)):
    back_lock(f"F1_BackU{k}", phi, 0.44, 3.25 - 0.05 * (k % 2), (k + 1) % 4, 0.0)
# top tier: longer, the middle ones longest (uneven tips)
for k, (phi, tip) in enumerate(((112, 3.05), (140, 2.85), (166, 2.7), (194, 2.75), (220, 2.9), (248, 3.1))):
    back_lock(f"F1_BackT{k}", phi, 0.46, tip, k % 4, 0.035)


# --- 2b. the FRINGE: from ONE part on top, different sizes, down to the eyebrows ------------------
PART = (8, -10)                                    # theta, phi: on top, a little to one side


def fringe_lock(name, phi_tip, theta_tip, width, tone, extra):
    th0, ph0 = PART
    pts = []
    for k in range(6):
        f = k / 5
        th = th0 + (theta_tip - th0) * f
        ph = ph0 + (phi_tip - ph0) * math.sin(math.pi / 2 * f)    # crescent: turns early, then falls
        pts.append(cap_point(th, ph, extra + 0.02 * math.sin(math.pi * f)))
    return strand(name, col, MAT, pts, width, thick=0.022, fold=FOLD_CALM, swell=1.0, peak=0.05,
                  taper_from=0.74, taper_pow=0.7, segs=12, root_round=0.1, tone=tone)


for k, (phi_tip, th_tip, w) in enumerate(((-52, 100, 0.34), (-33, 91, 0.3), (-16, 95, 0.28),
                                          (2, 88, 0.26), (20, 94, 0.3), (40, 99, 0.34))):
    fringe_lock(f"F1_Fringe{k}", phi_tip, th_tip, w, k % 4, 0.03 + 0.012 * (k % 2))


# --- 2b'. the SIDES: from the crown down over the ears to the jaw (the sides were bare cap) -----
def side_tier(name, phi_top, phi_tip, width, tip_theta, tone, extra):
    pts = []
    for k in range(6):
        f = k / 5
        th = 6 + (tip_theta - 6) * f
        ph = phi_top + (phi_tip - phi_top) * smooth(f / 0.7)
        pts.append(cap_point(th, ph, extra + 0.02))
    return lock_on(name, pts, width, tone, taper=0.75, segs=12, root=0.1)


for s in (1, -1):
    for k, (pt, ptip, w, tt) in enumerate(((48, 66, 0.34, 112), (70, 88, 0.36, 118), (92, 104, 0.36, 116))):
        side_tier(f"F1_Sides{'R' if s > 0 else 'L'}{k}", s * pt, s * ptip, w, tt, (k + 2) % 4, 0.02 + 0.01 * (k % 2))


# --- 2c. SIDE LOCKS: start hidden at ear level, hang in front of the shoulders --------------------
def side_lock(name, side, width, tip_z, tone, out=0.0):
    root = head_point(86, side * 78, 0.05)
    mid = head_point(98, side * 72, 0.07)
    pts = [root]
    for k in range(1, 5):
        f = k / 4
        x = side * (abs(mid.x) + 0.08 * math.sin(math.pi * f) + out * f)
        y = mid.y + (-0.68 - mid.y) * math.sin(math.pi / 2 * min(f / 0.45, 1.0))   # forward, smoothly
        pts.append(Vector((x, y, mid.z + (tip_z - mid.z) * f)))
    return lock_on(name, pts, width, tone, taper=0.7, segs=12, root=0.12)


for s in (1, -1):
    side_lock(f"F1_Side{'R' if s > 0 else 'L'}0", s, 0.26, 3.35, 2)
    side_lock(f"F1_Side{'R' if s > 0 else 'L'}1", s, 0.2, 3.7, 3, out=0.05)


# --- 3. a FEW thin accents: front and top only ------------------------------------------------------
def accent(name, pts, width, tone):
    return strand(name, col, MAT, pts, width, thick=0.008, fold=150, swell=1.0, peak=0.05,
                  taper_from=0.5, taper_pow=1.0, segs=10, root_round=0.1, tone=tone)


accent("F1_Acc0", [cap_point(26, -6, 0.07), cap_point(44, 12, 0.1), cap_point(66, 30, 0.08),
                   cap_point(78, 40, 0.07)], 0.1, 1)
accent("F1_Acc1", [cap_point(26, -14, 0.08), cap_point(46, -34, 0.1), cap_point(70, -50, 0.08)], 0.09, 3)
accent("F1_Acc2", [cap_point(14, 170, 0.06), cap_point(8, 150, 0.16), cap_point(16, 120, 0.2)], 0.08, 2)
