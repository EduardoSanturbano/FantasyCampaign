import bpy, math
# overlap check by angle seen from the front: per height, the side lock's x-range vs the middle lock M3's
def xr(nm, z0):
    ob = bpy.data.objects[nm]
    xs = [v.co.x for v in ob.data.vertices if abs(v.co.z - z0) < 0.03]
    return (min(xs), max(xs)) if xs else None
for z0 in (5.2, 5.1, 5.0, 4.9, 4.8, 4.7, 4.6):
    a, b = xr("W7_M3", z0), xr("W7_S2h", z0)
    if a and b: print("OV", z0, "M3", [round(v, 3) for v in a], "S2h", [round(v, 3) for v in b], "gap", round(b[0] - a[1], 3))
