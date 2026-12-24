"""Audits every built outfit for limb tops that can show skin mid-stride.

    blender -b casual_outfits.blend --python audit_limbs.py

For each leg and arm, prints the highest piece top relative to the limb's top face and whether
any piece covering it is closed on top. A limb is OK when some closed piece rises >= 0.02 above it.
"""

import bpy
from mathutils import Vector

OUTFITS = ["M1_Worker", "M2_Shepherd", "M3_Veteran", "M4_Pilgrim", "M5_Woodcutter", "F1_Miller", "F2_Scout", "F3_Brawler", "F4_Healer", "F5_Huntress"]
LIMB_TOP = {"Left Leg": 2.0, "Right Leg": 2.0, "Left Arm": 4.0, "Right Arm": 4.0, "Torso": 4.0}

# Excluded collections keep stale matrices in the saved file; include them and re-evaluate.
for layer in bpy.context.view_layer.layer_collection.children:
    layer.exclude = layer.name not in OUTFITS
bpy.context.view_layer.update()

for name in OUTFITS:
    col = bpy.data.collections.get(name)
    if not col:
        print(f"AUDIT {name}: not built")
        continue
    report = []
    for limb in ("Left Leg", "Left Arm", "Torso"):
        best = None
        for ob in col.all_objects:
            if ob.type != "MESH" or ob.get("attach") != limb:
                continue
            zs = [(ob.matrix_world @ Vector(c)).z for c in ob.bound_box]
            top = max(zs) - LIMB_TOP[limb]
            # closed on top: some face near the top points up
            mw = ob.matrix_world.to_3x3()
            closed = any((mw @ p.normal).normalized().z > 0.9 and (ob.matrix_world @ p.center).z > LIMB_TOP[limb] - 0.05
                         for p in ob.data.polygons)
            if closed and (best is None or top > best[0]):
                best = (top, ob.name)
        ok = best is not None and best[0] >= 0.02
        report.append(f"{limb}: {'OK' if ok else 'EXPOSED'} ({'none' if best is None else f'{best[0]:+.3f} {best[1]}'})")
    print(f"AUDIT {name}: " + " | ".join(report))
