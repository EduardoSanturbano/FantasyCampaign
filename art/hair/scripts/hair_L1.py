"""Study L1: a single lock, the base of every hairstyle.

Following the user's sketch: the outline leaves a point and comes back to it (rounded root, no
square cut), it is thick at the base and thins as it falls, and it is never straight: the spine
is an S (out, back in, out again) and the tip hooks to the side. Both edges curve differently
(lean), so there is no straight edge anywhere."""

from mathutils import Vector

col = hair_collection("H_L1")
mat = MAT  # set by run_hair.py

SPINE = [
    Vector((-0.1, -0.68, 5.14)),   # root, high on the forehead
    Vector((-0.22, -0.71, 5.02)),  # first curve: out toward the temple
    Vector((-0.29, -0.71, 4.82)),
    Vector((-0.23, -0.7, 4.62)),  # back in toward the cheek
    Vector((-0.2, -0.69, 4.46)),
    Vector((-0.31, -0.66, 4.3)),   # tip hooks outward
]
strand("H_L1_Lock", col, mat, SPINE, 0.2, thick=0.03, cup=0.35, swell=1.05, peak=0.2, taper_from=0.18,
       taper_pow=0.9, segs=28, across=7, out_hint=(0, -1, 0), root_round=0.08, lean=0.3, tone=2)
print("HAIR", len(col.objects), "objects")
