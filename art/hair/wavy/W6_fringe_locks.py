"""Wavy style, study W6: the fringe blocks (W5) SPLIT into locks, on top of the finished back (W4).

- The left and right blocks become 4 small locks each; the middle block becomes 3.
- Each lock follows its block (same root line, same sweep) at its own place across the block's
  width, with its own length (tips at different heights) and a gentle wave of its own (the front
  checklist: lots of movement).
- SEAM: the locks are joined edge to edge, strong at the roots and fading downward: inside each
  block, the middle ones to each other, and the middle ones to the side blocks' inner locks; the two
  side blocks meet at the line.
- The side locks' roots are a CUT on the back's straight front line; the middle ones start hidden
  under the side blocks' meeting point.
Curves are smoothed in a later step.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- W6_fringe_locks.py W6 study
"""
from pathlib import Path

exec(Path(r"C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/W4_rebuild.py").read_text(encoding="utf-8"))

Y_FRONT = y - PAIRS[-1][2] / 2          # the straight line where the back ends
FACE_C = Vector((0.0, 0.0, 4.68))       # the kit faces locks away from this point


def theta_for_z(phi, z, gap):
    th = 40.0
    while head_point(th, phi, gap).z > z and th < 140:
        th += 0.5
    return th


def cut_at_front_line(ob, y_cut):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5,
                           plane_co=(0, y_cut, 0), plane_no=(0, -1, 0), clear_inner=True)
    bm.to_mesh(ob.data)
    bm.free()


def block_path(x_root, phi_tip, tip_z, gap, bow, from_under):
    """The block's centre path (as in W5): from the line (or from under) over the dome and down in
    front of the face, the turn toward its side spread along it."""
    th_tip = theta_for_z(phi_tip, tip_z, gap)
    phi_root = math.degrees(math.atan2(x_root, -Y_FRONT))
    th0 = 5.0
    while round_out(head_point(th0, phi_root, gap), gap).y > Y_FRONT and th0 < 80:
        th0 += 0.5
    if from_under is not None:
        th0 = from_under
    pts = []
    for i in range(25):
        s = i / 24
        th = th0 + (th_tip - th0) * s
        ph = phi_root + (phi_tip - phi_root) * s
        p = head_point(th, ph, gap + bow * math.sin(math.pi * s))
        if th < 95:
            p = p.lerp(round_out(p, gap), 1 - smooth((th - 35) / 60))
        pts.append(p)
    return pts


def at(path, s):
    f = s * (len(path) - 1)
    i = min(int(f), len(path) - 2)
    return path[i].lerp(path[i + 1], f - i)


def split_block(prefix, x_root, phi_tip, tip_z, width, gap_extra, tones, fracs, phases, bow,
                from_under=None, wave=0.024):
    """The block split into len(fracs) locks across its width (ordered left to right in x). Each
    lock: its place across the block (the places close in a little toward the tip), its own length
    (`fracs` of the block), a gentle sideways wave of its own, and a sag following the head's curve."""
    n = len(fracs)
    gap = wing_gap(width / n, WAVY_FOLD) + 0.02 + gap_extra
    path = block_path(x_root, phi_tip, tip_z, gap, bow, from_under)
    lw = width / n * 1.12
    locks = []
    for j in range(n):
        off = -width / 2 + width / n * (j + 0.5)
        pts = []
        prev_side = None
        for i in range(30):
            s = fracs[j] * i / 29
            p = at(path, s)
            tan = (at(path, min(s + 0.01, 1)) - at(path, max(s - 0.01, 0))).normalized()
            nrm = (p - FACE_C).normalized()
            side = tan.cross(nrm).normalized()
            if prev_side is None:
                if side.x < 0:
                    side = -side
            elif side.dot(prev_side) < 0:
                side = -side
            prev_side = side
            o = off * (1 - 0.3 * smooth((s - 0.4) / 0.6))
            w = wave * math.sin(2 * math.pi * (1.1 * s / max(fracs[j], 0.3) + phases[j])) * math.sin(math.pi * s / fracs[j])
            pts.append(p + side * (o + w) + nrm * (o * o / 1.6))
        if from_under is None:   # built from behind the line, cut on it later; the part behind the
            # line DIVES under the back's front band (it stuck up through it as jagged ends)
            tuck = []
            for dy, sink in ((0.26, 0.07), (0.14, 0.05), (0.06, 0.025)):
                q = Vector((pts[0].x, pts[0].y + dy, 0.0))
                q.z = dome_z(q.x, q.y, gap - sink)
                tuck.append(q)
            pts = tuck + pts
        ob = strand(f"{prefix}{j}", col, MAT, pts, lw, thick=0.02, fold=WAVY_FOLD, swell=1.0, peak=0.05,
                    taper_from=0.55, taper_pow=1.0, segs=48, root_round=0.2 if from_under else 0.0,
                    tone=tones[j % len(tones)])
        locks.append((ob, from_under is None))
    return locks


# --- the three blocks, split (left block 4, middle 3, right block 4); tips at different heights
A = split_block("W6_A", -0.29, -60, 4.2, 0.58, 0.014, (1, 2, 3, 1), (0.82, 1.0, 0.9, 0.74),
                (0.0, 0.35, 0.7, 0.15), bow=0.05)
B = split_block("W6_B", 0.0, -2, 4.48, 0.42, 0.0, (2, 3, 1), (0.86, 1.0, 0.8),
                (0.5, 0.1, 0.8), bow=0.02, from_under=32)   # starts right under their meeting point
Cb = split_block("W6_C", 0.29, 56, 4.35, 0.58, 0.018, (3, 1, 2, 3), (0.76, 0.92, 0.84, 1.0),
                 (0.25, 0.6, 0.05, 0.4), bow=0.04)


# --- smooth lines FIRST: every fringe lock's vertex tracks relaxed along its length (the waves left
# small sharp ripples); smoothing AFTER the seam pulled the joined edges apart again
for ob, _cut in A + B + Cb:
    smooth_tracks(ob, passes=14)

# --- SEAM (strong at the roots, fading downward), by nearest point
def lock_edges(ob):
    """(index of the edge toward -x, index toward +x) among the ring vertices 0 / 2."""
    vs = ob.data.vertices
    n = len(vs) // 6
    xs = [sum(vs[6 * i + j].co.x for i in range(n)) for j in (0, 2)]
    return (0, 2) if xs[0] < xs[1] else (2, 0)


def snap_edge(ob, j_edge, target_ob, j_target, hold=0.3, reach=0.2):
    vs = ob.data.vertices
    n = len(vs) // 6
    twin = {0: 5, 2: 3}
    tv = target_ob.data.vertices
    line = [tv[6 * i + j_target].co.copy() for i in range(len(tv) // 6)]
    for i in range(n):
        t_ = i / (n - 1)
        s = 1.0 - smooth((t_ - hold) / 0.3)
        if s <= 0:
            continue
        e, e_in = vs[6 * i + j_edge], vs[6 * i + twin[j_edge]]
        q, d = nearest_on_polyline(e.co, line)
        s *= 1.0 - smooth((d - reach) / 0.1)
        if s <= 0:
            continue
        dlt = (q - e.co) * s
        e.co += dlt
        e_in.co += dlt
    ob.data.update()


def join(left, right, **kw):
    """Seam: the right lock's -x edge onto the left lock's +x edge."""
    lo, ro = left[0], right[0]
    snap_edge(ro, lock_edges(ro)[0], lo, lock_edges(lo)[1], **kw)


def join_to_right(left, right, **kw):
    """Seam: the left lock's +x edge onto the right lock's -x edge (the left one moves)."""
    lo, ro = left[0], right[0]
    snap_edge(lo, lock_edges(lo)[1], ro, lock_edges(ro)[0], **kw)


for blk in (A, Cb):                       # inside each side block
    for a_, b_ in zip(blk, blk[1:]):
        join(a_, b_)
join(A[-1], Cb[0], hold=0.25, reach=0.3)   # the side blocks meet at the line (no gap between them)
join(A[-1], B[0], hold=0.5, reach=0.3)     # the middle ones: connected to the left block...
for a_, b_ in zip(B, B[1:]):              # ...to each other...
    join(a_, b_, hold=0.5, reach=0.25)
join_to_right(B[-1], Cb[0], hold=0.5, reach=0.3)   # ...and to the right block

# --- roots on the line: the cut, last
for ob, cut in A + Cb:
    if cut:
        cut_at_front_line(ob, Y_FRONT + 0.15)   # tucked a little under the back's front band (its real edge
                                                # sits behind the computed line): no strip of scalp

# --- Roblox: at most 20k triangles per mesh part. Two parts, joined copies in their own collection
# ("Roblox_parts", hidden): the back (W4) and the fringe (W6). The separate locks stay for editing.
def tris(obs):
    return sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in obs)


parts_col = bpy.data.collections.get("Roblox_parts") or bpy.data.collections.new("Roblox_parts")
if parts_col.name not in bpy.context.scene.collection.children:
    bpy.context.scene.collection.children.link(parts_col)
for part, pre in (("Hair_Back", "W4_"), ("Hair_Fringe", "W6_")):
    obs = [o for o in col.objects if o.name.startswith(pre)]
    me = bpy.data.meshes.new(part)
    bm = bmesh.new()
    for o in obs:
        tmp = o.data.copy()
        tmp.transform(o.matrix_world)
        bm.from_mesh(tmp)
        bpy.data.meshes.remove(tmp)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(MAT)
    ob = bpy.data.objects.new(part, me)
    parts_col.objects.link(ob)
    print("PART", part, tris([ob]), "triangles")
parts_col.hide_viewport = True
parts_col.hide_render = True
