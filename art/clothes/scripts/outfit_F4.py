
# F4 Healer: a field healer / herbalist, the support of the mercenary band.
# Faded mulberry wool kirtle to the hip, linen shirt and short work apron, practical leather.
import bpy, math
exec(bpy.data.texts["clothing_lib2"].as_string())
clear_collection("F4_Healer")
col = collection("F4_Healer")
bpy.context.view_layer.layer_collection.children["F4_Healer"].exclude = False
for m in ("F4_Mulberry", "F4_Linen", "F4_Leather", "F4_Dark"):
    if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
mulberry = fabric("F4_Mulberry", (94, 78, 88), "wool")   # kirtle, upper sleeves (primary)
linen = fabric("F4_Linen", (180, 170, 146), "linen")     # shirt, apron, lower sleeves (secondary)
leather = fabric("F4_Leather", (66, 50, 42), "leather")  # belt, bands, boots
dark = fabric("F4_Dark", (72, 66, 62), "wool")           # trousers

# --- Linen shirt under the kirtle (shows at the neck) ---------------------------------------
cloth("F4_Torso_Shirt", col, "Torso", (2.04, 1.04), (2.04, 1.04), 2.0, mat=linen, slot="secondary",
      folds=[], noise_amp=0.004, cuts=6)
cloth("F4_Torso_Collar", col, "Torso", (1.2, 1.1), (1.16, 1.06), 0.24, offset=(0, 0, 1.1), mat=linen, slot="secondary",
      folds=[("v", 0.012, 5.0, -0.12, 0.12)], cuts=4, open_top=True)

# --- Mulberry kirtle: fitted, square neckline, short flared hem at the hip ------------------
kirtle = cloth("F4_Torso_Kirtle", col, "Torso", (2.14, 1.14), (2.12, 1.12), 2.0, offset=(0, 0, -0.02), mat=mulberry, slot="primary",
               folds=[("v", 0.016, 1.6, -1.0, 0.6), ("d", 0.012, 1.0, -0.4, 0.8)], cuts=12)
bpy.ops.mesh.primitive_cube_add(location=(0, -0.62, 3.98))
cutter = bpy.context.active_object; cutter.scale = (0.36, 0.2, 0.2)
mod = kirtle.modifiers.new("Neck", "BOOLEAN"); mod.object = cutter; mod.operation = "DIFFERENCE"; mod.solver = "EXACT"
kirtle.modifiers.move(len(kirtle.modifiers) - 1, 0)
bpy.context.view_layer.objects.active = kirtle
bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.data.objects.remove(cutter, do_unlink=True)
# square clasps down the front, from the neckline to the belt
for i, z in enumerate((0.5, 0.2, -0.1)):
    plate(f"F4_Torso_Clasp{i}", col, "Torso", (0.12, 0.05, 0.1), offset=(0, -0.6, z), mat=leather, slot="fixed")
# hem flare: ends at the hip (mobility rule)
cloth("F4_Torso_Hem", col, "Torso", (2.32, 1.3), (2.18, 1.18), 0.32, offset=(0, 0, -1.16), mat=mulberry, slot="primary",
      folds=[("v", 0.022, 3.0, -0.16, 0.16)], cuts=8, open_top=True, open_bottom=True)

# --- Belt and short linen work apron (front only, ends at the hip) --------------------------
cloth("F4_Torso_Belt", col, "Torso", (2.2, 1.2), (2.2, 1.2), 0.14, offset=(0, 0, -0.66), mat=leather, slot="fixed",
      folds=[], noise_amp=0.003, cuts=4)
plate("F4_Torso_BeltBuckle", col, "Torso", (0.18, 0.05, 0.18), offset=(-0.55, -0.63, -0.66), mat=linen, slot="secondary")
cloth("F4_Torso_Apron", col, "Torso", (1.3, 0.06), (1.16, 0.06), 0.66, offset=(0.1, -0.69, -1.0), mat=linen, slot="secondary",
      folds=[("v", 0.018, 2.0, -0.33, 0.33)], cuts=6, rot=(-4, 0, 0))
cloth("F4_Torso_ApronFold", col, "Torso", (1.18, 0.08), (1.18, 0.08), 0.08, offset=(0.1, -0.69, -0.7), mat=linen, slot="secondary",
      folds=[], noise_amp=0.003, cuts=3)

# --- Sleeves: mulberry over the shoulder, linen with a leather band to the wrist -------------
for part in ("Left Arm", "Right Arm"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"F4_{tag}Arm_Upper", col, part, (1.14, 1.14), (1.16, 1.16), 0.96, offset=(0, 0, 0.56), mat=mulberry, slot="primary",
          folds=[("h", 0.016, 2.0, -0.48, 0.0)], cuts=6)
    cloth(f"F4_{tag}Arm_Lower", col, part, (1.08, 1.08), (1.1, 1.1), 1.0, offset=(0, 0, -0.42), mat=linen, slot="secondary",
          folds=[("h", 0.014, 3.0, -0.5, 0.0), ("v", 0.01, 1.4, -0.5, 0.0)], cuts=8)
    plate(f"F4_{tag}Arm_Band", col, part, (1.13, 1.13, 0.14), offset=(0, 0, -0.52), mat=leather, slot="fixed")
    cloth(f"F4_{tag}Arm_Cuff", col, part, (1.12, 1.12), (1.12, 1.12), 0.12, offset=(0, 0, -0.86), mat=linen, slot="secondary",
          folds=[("v", 0.012, 6.0, -0.06, 0.06)], cuts=3)

# --- Dark trousers, tall boots with crossed front straps ---------------------------------------
for part in ("Left Leg", "Right Leg"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"F4_{tag}Leg_Trousers", col, part, (1.08, 1.08), (1.08, 1.08), 1.08, offset=(0, 0, 0.5), mat=dark, slot="fixed",
          folds=[("h", 0.014, 2.4, -0.5, 0.0), ("v", 0.01, 1.2, -0.5, 0.5)], cuts=6)
    cloth(f"F4_{tag}Leg_Boot", col, part, (1.12, 1.24), (1.13, 1.13), 1.02, offset=(0, -0.05, -0.48), mat=leather, slot="fixed",
          folds=[("h", 0.012, 3.0, -0.4, 0.2)], cuts=6)
    for i, z in enumerate((-0.2, -0.42)):
        for k, r in enumerate((30, -30)):
            plate(f"F4_{tag}Leg_Strap{i}{k}", col, part, (0.5, 0.03, 0.05), offset=(0, -0.67, z), mat=dark, slot="fixed", rot=(0, r, 0))
    plate(f"F4_{tag}Leg_Sole", col, part, (1.14, 1.3, 0.1), offset=(0, -0.06, -0.99), mat=leather, slot="fixed")
print(len(col.objects), "pieces")
