import bpy, math
# sharpest bend along each edge track of each lock (degrees between consecutive segments), below the head
for ob in sorted(bpy.data.objects, key=lambda o: o.name):
    if not ob.name.startswith("W4_"): continue
    vs = [ob.matrix_world @ v.co for v in ob.data.vertices]
    worst = 0
    for j in (0, 2):
        tr = [vs[6 * i + j] for i in range(len(vs) // 6)]
        tr = [p for p in tr if p.z < 4.5]
        for a, b, c in zip(tr, tr[1:], tr[2:]):
            u, v = b - a, c - b
            if u.length > 1e-5 and v.length > 1e-5:
                worst = max(worst, math.degrees(u.angle(v)))
    print("KINK", ob.name, round(worst, 1))
