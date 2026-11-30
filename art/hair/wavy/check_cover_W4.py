import bpy, math
# angular coverage per height (right and left): a gap is where a lock's range does not reach the next
def span(nm, z0):
    ob = bpy.data.objects[nm]; m = ob.matrix_world
    a = [math.degrees(math.atan2(abs(p.x), -p.y)) for p in (m @ v.co for v in ob.data.vertices) if abs(p.z - z0) < 0.03]
    return (min(a), max(a)) if a else None
for side in "RL":
    for z0 in (4.4, 4.2, 4.0, 3.7, 3.4, 3.1, 2.9):
        names = ["W4_C"] + [f"W4_{side}{k}" for k in range(4)]
        sp = [span(n, z0) for n in names]
        out = []
        for (n1, s1), (n2, s2) in zip(zip(names, sp), zip(names[1:], sp[1:])):
            if s1 and s2:
                out.append(f"{n1[3:]}-{n2[3:]}:{s1[0] - s2[1]:+.1f}")   # >0 = gap in degrees
        print("COVER", side, z0, " ".join(out))
