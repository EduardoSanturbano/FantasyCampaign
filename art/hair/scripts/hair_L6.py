"""Study L6: one lock shaped like a sheet of paper folded down the middle (user's sketch).

Two flat faces meeting at a ridge (fold ~110 degrees), thin and even, keeping its width like a
strip of paper, then closing to a point. It follows one smooth crescent over the top of the
head and down the forehead, with no elbow where it turns from the top to the front."""

from mathutils import Vector

col = hair_collection("H_L6")
mat = MAT  # set by run_hair.py

strand("H_L6_Lock", col, mat, [
    Vector((0.02, -0.05, 5.3)),
    Vector((0.06, -0.36, 5.27)),
    Vector((0.12, -0.6, 5.09)),
    Vector((0.16, -0.72, 4.8)),
    Vector((0.16, -0.74, 4.56)),
    Vector((0.12, -0.73, 4.42)),   # tip continues the crescent back toward the centre
], 0.36, thick=0.02, fold=115, swell=1.0, peak=0.1, taper_from=0.6, taper_pow=1.1, segs=36,
    root_round=0.04, tone=2)
print("HAIR", len(col.objects), "objects")
