"""Study L8: side locks, added to the approved L7 fringe.

Same folded-paper lock. Placement: they leave the part at the top, run over the head beside the
fringe to the FRONT CORNERS of the face (~42 deg from the centre) and fall in front of the face and
chest, not on the sides of the head. Curvature: one parenthesis arc; the lock swings out over the
cheek and comes back in below the chin, the tip continuing the same arc (no extra bend).
A small block of two per side: a long one in front and a shorter one just behind. Symmetric."""

from pathlib import Path

# build the approved L7 fringe first (run_hair opens art/clothes/casual_outfits.blend)
exec((Path(bpy.data.filepath).parent.parent / "hair" / "scripts" / "hair_L7.py").read_text(encoding="utf-8"))
col.name = "H_L8"  # the L7 fringe built above becomes part of this study


def side_lock(name, s, phi_top, phi_corner, tip_z, bow, front_y, width, gap, tone):
    """Over the head from the part to the face corner, then free-hanging as one parenthesis arc."""
    pts = [head_point(6, s * phi_top * 0.4, gap), head_point(28, s * phi_top, gap),
           head_point(52, s * (phi_top + phi_corner) / 2, gap), head_point(72, s * phi_corner, gap),
           head_point(88, s * phi_corner, gap)]
    start = pts[-1]
    # free fall below the cheekbone: x bows outward then returns inward (a ")" on the right side)
    n = 4
    for j in range(1, n + 1):
        t = j / n
        z = start.z + (tip_z - start.z) * t
        x = start.x + s * bow * math.sin(math.pi * t) - s * 0.16 * t ** 1.5  # out, then clearly back in
        y = start.y + (front_y - start.y) * t
        pts.append(Vector((x, y, z)))
    strand(name, col, mat, pts, width, thick=0.016, fold=FOLD, swell=1.0, peak=0.05, taper_from=0.22,
           taper_pow=0.85, segs=48, root_round=0.05, tone=tone)


for s in (-1, 1):
    side = "L" if s < 0 else "R"
    side_lock(f"H_L8_Side{side}0", s, 26, 42, 3.72, 0.15, -0.66, 0.21, GAP + 0.03, 1)   # long, in front
    side_lock(f"H_L8_Side{side}1", s, 32, 52, 3.98, 0.11, -0.6, 0.19, GAP + 0.015, 2)   # shorter, behind
print("HAIR", len(col.objects), "objects")
