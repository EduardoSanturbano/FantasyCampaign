import bpy, math
names = ["W4_C", "W4_R0", "W4_R1", "W4_R2", "W4_R3", "W4_R4"]
def sl(nm, z0):
    ob = bpy.data.objects[nm]; m = ob.matrix_world
    return [m @ v.co for v in ob.data.vertices if abs((m @ v.co).z - z0) < 0.03]
for z0 in (4.4, 4.2, 4.0, 3.7, 3.4, 3.1, 2.9):
    row = []
    for a, b in zip(names, names[1:]):
        A, Bv = sl(a, z0), sl(b, z0)
        if A and Bv:
            # outer edge of A vs inner edge of B: distance between nearest points
            d = min((p - q).length for p in A for q in Bv)
            row.append(f"{a[3:]}-{b[3:]}:{d:.3f}")
    print("GAP", z0, " ".join(row))
