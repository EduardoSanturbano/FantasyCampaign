"""Study L3: the hair artist's technique from the user's reference prints.

Wide V-profile planks leaving the top of the head: two arc out over the top and down the
sides like parentheses, a little wider than the head, tips turning back in toward the jaw;
one falls from the top down the middle of the face."""

from mathutils import Vector

col = hair_collection("H_L3")
mat = MAT  # set by run_hair.py

LOCK = dict(thick=0.045, chevron=0.45, swell=1.1, peak=0.3, taper_from=0.45, taper_pow=1.0, segs=30,
            root_round=0.1)

for s in (-1, 1):
    strand(f"H_L3_Side{'L' if s < 0 else 'R'}", col, mat, [
        Vector((s * 0.04, -0.12, 5.26)),   # root at the top, near the centre
        Vector((s * 0.38, -0.1, 5.29)),    # over the top, just above the head
        Vector((s * 0.65, -0.06, 5.03)),   # rounding the shoulder of the head
        Vector((s * 0.71, -0.04, 4.6)),    # down the side, just outside the head
        Vector((s * 0.65, -0.08, 4.26)),
        Vector((s * 0.52, -0.14, 4.08)),   # tip turns back in toward the jaw
    ], 0.36, lean=0.2 * s, tone=2, **LOCK)

strand("H_L3_Centre", col, mat, [
    Vector((0.0, -0.2, 5.3)),
    Vector((0.02, -0.58, 5.16)),
    Vector((0.03, -0.68, 4.8)),
    Vector((0.01, -0.69, 4.4)),
    Vector((-0.02, -0.66, 4.12)),
], 0.26, lean=0.15, tone=3, **LOCK)
print("HAIR", len(col.objects), "objects")
