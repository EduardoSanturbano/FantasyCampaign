import bpy
for ob in sorted(bpy.data.objects, key=lambda o: o.name):
    if not ob.name.startswith("W4_"): continue
    m = ob.matrix_world
    n = sum(1 for v in ob.data.vertices if (lambda p: abs(p.x) < 0.99 and abs(p.y) < 0.49 and 2.0 < p.z < 3.99)(m @ v.co))
    arm = sum(1 for v in ob.data.vertices if (lambda p: 1.0 < abs(p.x) < 2.0 and abs(p.y) < 0.5 and 2.0 < p.z < 3.99)(m @ v.co))
    print("BODY", ob.name, "torso", n, "arm", arm)
