"""F4: low ponytail (feminine). Practical hair for a fighter: everything pulled back to a knot at
the nape, tied with a leather strap, the tail down the back; curtain bangs parted in the middle.

    cd art/hair/new
    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- F4_ponytail.py F4 [study]

Built with the approved lock rules (folded paper, one crescent, tips continue the curve):
- curtain bangs: short locks from the part sweeping out to the temples (forehead open);
- combed-back body: locks from the shared root at the top, over the round dome, turning back
  above the ears and converging on the knot (they narrow as they gather);
- the knot: a short leather strap wrapped around the gathered hair;
- the tail: 5 locks from the knot, out and down behind the back, one soft arc, tips uneven;
- 2 short face-framing wisps at the front corners, so the face is not bare.
"""

KNOT = Vector((0, 0.66, 4.22))  # behind the head, at the nape

# --- curtain bangs: (root phi, tip phi, tip theta, tone) inner -> outer, short and swept out
CURTAIN = [(3, 22, 78, 2), (8, 32, 81, 1), (13, 42, 84, 3), (18, 52, 88, 2)]
fringe(col, MAT, "Bangs", block=CURTAIN)


# --- combed back to the knot
def smooth01(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def back_lock(name, phi0, width, tone, gap):
    s = 1 if phi0 >= 0 else -1
    pts = []
    # side locks first come DOWN over the temple (a low hairline), then sweep back above the ear;
    # back locks are already behind and just run down to the knot
    turn_from = 50 * (1 - abs(phi0) / 180) + 10
    for th in (0.5, 20, 40, 60, 78, 92, 104, 114):
        f = smooth01((th - turn_from) / (114 - turn_from))
        phi = phi0 + (s * 180 - phi0) * f
        p = round_out(head_point(th, phi, gap + 0.07 * math.sin(math.pi * min(th, 90) / 120)), gap)
        pts.append(p)
    # last stretch: gather into the knot (just inside the strap)
    pts.append(pts[-1].lerp(KNOT, 0.6))
    pts.append(KNOT + Vector((0, -0.02, 0.02)))
    # full width until close to the knot, or the back of the head shows between the locks
    strand(name, col, MAT, pts, width, thick=0.018, fold=FOLD, swell=1.0, peak=0.05, taper_from=0.8,
           taper_pow=1.0, segs=40, root_round=0.012, tone=tone)


strand("Back_C", col, MAT, [round_out(head_point(th, 180, GAP + 0.02 + 0.08 * math.sin(math.pi * min(th, 90) / 120)))
                             for th in (0.5, 30, 60, 85, 100)] + [KNOT + Vector((0, -0.02, 0.04))],
       0.38, thick=0.018, fold=FOLD, swell=1.0, peak=0.05, taper_from=0.6, taper_pow=1.2, segs=30,
       root_round=0.012, tone=3)
for k, (phi, w, tone) in enumerate([(34, 0.34, 2), (56, 0.38, 1), (78, 0.42, 3), (101, 0.44, 2),
                                     (126, 0.46, 1), (152, 0.46, 2)]):
    for s in (-1, 1):
        back_lock(f"Back_{'L' if s < 0 else 'R'}{k}", s * phi, w, tone, GAP + 0.012 * (k % 3))

# --- the knot: a leather strap around the gathered hair, pointing along the tail
TAIL_DIR = Vector((0, 0.55, -0.83)).normalized()
STRAP = bpy.data.materials.new("Strap")
STRAP.use_nodes = True
next(n for n in STRAP.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.09, 0.05, 0.03, 1)
bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.13, depth=0.12, location=KNOT + TAIL_DIR * 0.06)
strap = bpy.context.active_object
strap.name = "Knot_Strap"
strap.rotation_euler = TAIL_DIR.to_track_quat("Z", "Y").to_euler()
strap.data.materials.append(STRAP)
for c in list(strap.users_collection):
    c.objects.unlink(strap)
col.objects.link(strap)

# --- the tail: out of the strap, back and down behind the back, one soft arc, uneven tips
for k, (dx, dy, tip_z, w, tone) in enumerate([(0.0, 0.0, 2.75, 0.34, 3), (-0.12, 0.03, 2.95, 0.3, 2),
                                              (0.12, 0.03, 2.9, 0.3, 1), (-0.07, 0.1, 3.1, 0.26, 1),
                                              (0.07, 0.1, 3.15, 0.26, 2)]):
    start = KNOT + TAIL_DIR * 0.02 + Vector((dx * 0.3, 0, 0))
    pts = [start, KNOT + TAIL_DIR * 0.2 + Vector((dx * 0.6, 0, 0)),
           Vector((dx * 1.2, 0.86 + dy, 3.75)), Vector((dx * 1.5, 0.84 + dy, (3.75 + tip_z) / 2)),
           Vector((dx * 1.3, 0.78 + dy, tip_z))]
    strand(f"Tail_{k}", col, MAT, pts, w, thick=0.02, fold=FOLD, swell=1.25, peak=0.35, taper_from=0.7,
           taper_pow=1.0, segs=40, root_round=0.02, tone=tone)

# --- two short face-framing wisps at the front corners
side_locks(col, MAT, "Wisp", locks=[(24, 40, 4.12, 0.0, -0.62, 0.22, 0.03, 1)])
root_cover(col, MAT, "Root")
