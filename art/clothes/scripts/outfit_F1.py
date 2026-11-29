
import bpy, math
exec(bpy.data.texts["clothing_lib2"].as_string())
lc = bpy.context.view_layer.layer_collection.children
for n in ("M1_Worker", "M2_Shepherd", "M3_Veteran", "M4_Pilgrim", "ARCHIVE_Aristocrat", "M_Scribe", "F_Herbalist"):
    if n in lc: lc[n].exclude = True
clear_collection("F1_Miller")
col = collection("F1_Miller")
bpy.context.view_layer.layer_collection.children["F1_Miller"].exclude = False
for m in ("F1_Linen", "F1_Olive", "F1_Leather"):
    if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
linen = fabric("F1_Linen", (176, 166, 142), "linen")
olive = fabric("F1_Olive", (94, 98, 72), "wool")
leather = fabric("F1_Leather", (86, 65, 48), "leather")

def cut(target, loc, size, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=[math.radians(a) for a in rot])
    c = bpy.context.active_object; c.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    m = target.modifiers.new("Cut", "BOOLEAN"); m.object = c; m.operation = "DIFFERENCE"; m.solver = "EXACT"
    target.modifiers.move(len(target.modifiers) - 1, 0)
    bpy.context.view_layer.objects.active = target
    bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.data.objects.remove(c, do_unlink=True)

# --- Loose linen blouse with a wide, shallow neckline ------------------------------------
blouse = cloth("F1_Torso_Blouse", col, "Torso", (2.08, 1.08), (2.12, 1.1), 2.02, mat=linen, slot="secondary",
               folds=[("d", 0.025, 1.0, 0.0, 1.0), ("v", 0.016, 1.6, -1.0, 1.0)], cuts=12)
cut(blouse, (0, -0.6, 4.06), (1.0, 0.3, 0.5))                       # wide scooped front
cloth("F1_Torso_Neckline", col, "Torso", (1.06, 0.06), (1.06, 0.06), 0.1, offset=(0, -0.565, 0.79), mat=linen, slot="secondary",
      folds=[("v", 0.012, 6.0, -0.05, 0.05)], cuts=4)               # gathered edge of the neckline

# --- Leather corset-belt: laced at the front, two buckled straps --------------------------
cloth("F1_Torso_Corset", col, "Torso", (2.18, 1.18), (2.16, 1.16), 0.8, offset=(0, 0, -0.56), mat=leather, slot="tertiary",
      folds=[("h", 0.008, 2.0, -0.4, 0.4)], noise_amp=0.004, cuts=6)
plate("F1_Torso_LaceGap", col, "Torso", (0.12, 0.03, 0.7), offset=(0, -0.6, -0.56), mat=linen, slot="secondary")
for i, z in enumerate((-0.28, -0.46, -0.64, -0.82)):
    for k, r in enumerate((32, -32)):
        plate(f"F1_Torso_Lace{i}{k}", col, "Torso", (0.26, 0.02, 0.03), offset=(0, -0.615, z), mat=leather, slot="tertiary", rot=(0, r, 0))
for i, z in enumerate((-0.38, -0.74)):
    plate(f"F1_Torso_Strap{i}", col, "Torso", (2.22, 1.22, 0.07), offset=(0, 0, z), mat=leather, slot="tertiary")
    plate(f"F1_Torso_StrapBuckle{i}", col, "Torso", (0.12, 0.05, 0.12), offset=(0.62, -0.63, z), mat=linen, slot="secondary")

# --- Olive skirt, split for mobility: only a short flare hangs from the waist; the long part
#     is one panel per leg (below), so it swings with each leg instead of blocking it.
cloth("F1_Torso_SkirtFlare", col, "Torso", (2.42, 1.38), (2.2, 1.2), 0.36, offset=(0, 0, -1.2), mat=olive, slot="primary",
      folds=[("v", 0.03, 3.0, -0.18, 0.18)], cuts=8, open_top=True, open_bottom=True)
cloth("F1_Torso_SkirtWaist", col, "Torso", (2.22, 1.22), (2.22, 1.22), 0.16, offset=(0, 0, -1.02), mat=olive, slot="primary",
      folds=[("v", 0.01, 5.0, -0.08, 0.08)], cuts=4)

# --- Loose sleeves over the shoulder, leather bracers on the forearm ----------------------
for part in ("Left Arm", "Right Arm"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"F1_{tag}Arm_Sleeve", col, part, (1.2, 1.2), (1.12, 1.12), 1.38, offset=(0, 0, 0.4), mat=linen, slot="secondary",
          folds=[("h", 0.03, 2.6, -0.6, 0.1), ("v", 0.016, 1.4, -0.6, 0.6)], cuts=8)
    cloth(f"F1_{tag}Arm_Bracer", col, part, (1.1, 1.1), (1.13, 1.13), 0.44, offset=(0, 0, -0.5), mat=leather, slot="tertiary",
          folds=[], noise_amp=0.004, cuts=4)
    for i, z in enumerate((-0.38, -0.5, -0.62)):
        plate(f"F1_{tag}Arm_BracerLace{i}", col, part, (0.2, 0.02, 0.03), offset=(0, -0.59, z), mat=linen, slot="secondary")
    cloth(f"F1_{tag}Arm_Cuff", col, part, (1.08, 1.08), (1.1, 1.1), 0.16, offset=(0, 0, -0.81), mat=linen, slot="secondary",
          folds=[("v", 0.014, 5.0, -0.08, 0.08)], cuts=3)

# --- Legs: dark wool under the skirt and ankle boots ---------------------------------------
for part in ("Left Leg", "Right Leg"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"F1_{tag}Leg_Stocking", col, part, (1.04, 1.04), (1.04, 1.04), 1.3, offset=(0, 0, 0.32), mat=olive, slot="primary",
          folds=[], noise_amp=0.004, cuts=4)
    out = -1 if tag == "L" else 1
    # skirt panel: flush with the leg's inner side at the top, flaring outward to mid-shin.
    # Closed on top and slightly above the leg, so the leg's top face never shows mid-stride.
    cloth(f"F1_{tag}Leg_SkirtPanel", col, part, (1.3, 1.36), (1.12, 1.16), 1.48, offset=(out * 0.06, 0, 0.29), mat=olive, slot="primary",
          folds=[("v", 0.04, 1.5, -0.72, 0.72), ("h", 0.01, 1.0, -0.72, 0.0)], cuts=10, open_bottom=True)
    cloth(f"F1_{tag}Leg_Boot",col, part, (1.12, 1.24), (1.12, 1.12), 0.7, offset=(0, -0.05, -0.63), mat=leather, slot="tertiary",
          folds=[("h", 0.012, 3.0, -0.3, 0.1)], cuts=5)
    plate(f"F1_{tag}Leg_BootCuff", col, part, (1.18, 1.18, 0.1), offset=(0, 0, -0.29), mat=leather, slot="tertiary")
    plate(f"F1_{tag}Leg_Sole", col, part, (1.14, 1.28, 0.1), offset=(0, -0.06, -0.99), mat=leather, slot="tertiary")
print(len(col.objects), "pieces")
