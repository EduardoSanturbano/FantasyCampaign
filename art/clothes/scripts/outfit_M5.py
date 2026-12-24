import bpy, math
exec(bpy.data.texts["clothing_lib2"].as_string())
# M5 Woodcutter ("Lenhador"): the bare-armed outfit, made so the race skins show. A short-sleeved
# linen work tunic (shoulders covered, forearms bare), a leather strap crossing the chest, a wide
# belt, wool trousers and work boots. Three muted colors: oat linen, dark olive wool, leather.
clear_collection("M5_Woodcutter")
col = collection("M5_Woodcutter")
bpy.context.view_layer.layer_collection.children["M5_Woodcutter"].exclude = False
for m in ("M5_Linen", "M5_Wool", "M5_Leather", "M5_Dark"):
    if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
linen = fabric("M5_Linen", (150, 136, 108), "linen")    # worn oat tunic
wool = fabric("M5_Wool", (82, 76, 58), "wool")          # dark olive trousers
leather = fabric("M5_Leather", (92, 68, 50), "leather")  # strap, belt, wrist wraps
dark = fabric("M5_Dark", (54, 42, 34), "leather")       # boots, buckles

# --- Tunic: loose, slightly longer at the back, sleeves end above the elbow --------------------
cloth("M5_Torso_Tunic", col, "Torso", (2.16, 1.15), (2.14, 1.13), 2.04, mat=linen, slot="primary",
      folds=[("d", 0.026, 1.0, -0.3, 0.9), ("h", 0.024, 3.0, -1.0, -0.55), ("v", 0.014, 1.4, -1.0, 1.0)], cuts=12)
cloth("M5_Torso_Hem", col, "Torso", (2.3, 1.26), (2.2, 1.17), 0.36, offset=(0, 0, -1.17), mat=linen, slot="primary",
      folds=[("v", 0.024, 3.2, -0.18, 0.18)], cuts=6, open_top=True)
# laced slit at the neck (a short dark line with two crossings)
plate("M5_Torso_Slit", col, "Torso", (0.06, 0.03, 0.42), offset=(0, -0.585, 0.78), mat=dark, slot="fixed")
for i, z in enumerate((0.88, 0.7)):
    for k, r in enumerate((35, -35)):
        plate(f"M5_Torso_Lace{i}{k}", col, "Torso", (0.2, 0.02, 0.025), offset=(0, -0.595, z), mat=dark, slot="fixed", rot=(0, r, 0))

# --- Leather strap from the right shoulder to the left hip, front and back ----------------------
for name, y in (("Front", -0.6), ("Back", 0.6)):
    plate(f"M5_Torso_Strap{name}", col, "Torso", (0.2, 0.04, 2.5), offset=(0.05, y, 0.02), mat=leather, slot="secondary",
          rot=(0, 38 if y < 0 else -38, 0))
plate("M5_Torso_StrapTop", col, "Torso", (0.2, 1.22, 0.04), offset=(0.72, 0, 1.045), mat=leather, slot="secondary")
# --- Wide belt with a plain square buckle ------------------------------------------------------
cloth("M5_Torso_Belt", col, "Torso", (2.24, 1.24), (2.24, 1.24), 0.22, offset=(0, 0, -0.86), mat=leather, slot="secondary",
      folds=[], noise_amp=0.004, cuts=4)
plate("M5_Torso_Buckle", col, "Torso", (0.22, 0.05, 0.22), offset=(0.24, -0.645, -0.86), mat=dark, slot="fixed")

# --- Short sleeves: cover the shoulder and stop above the elbow, rolled cuff; bare forearms ------
for part in ("Left Arm", "Right Arm"):
    tag = "L" if part.startswith("Left") else "R"
    s = -1 if tag == "L" else 1
    cloth(f"M5_{tag}Arm_Sleeve", col, part, (1.16, 1.16), (1.14, 1.14), 0.72, offset=(0, 0, 0.69), mat=linen, slot="primary",
          folds=[("h", 0.018, 2.4, -0.36, 0.2), ("v", 0.012, 1.5, -0.36, 0.36)], cuts=8)
    cloth(f"M5_{tag}Arm_Cuff", col, part, (1.2, 1.2), (1.2, 1.2), 0.16, offset=(0, 0, 0.36), mat=linen, slot="primary",
          folds=[("h", 0.016, 5.0, -0.08, 0.08)], cuts=4)
    # a leather wrap at the wrist, the rest of the forearm stays bare
    plate(f"M5_{tag}Arm_Wrap", col, part, (1.07, 1.07, 0.2), offset=(0, 0, -0.72), mat=leather, slot="secondary",
          rot=(0, 5 * s, 0))

# --- Trousers and work boots ---------------------------------------------------------------------
for part in ("Left Leg", "Right Leg"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"M5_{tag}Leg_Trousers", col, part, (1.1, 1.1), (1.08, 1.08), 1.1, offset=(0, 0, 0.45), mat=wool, slot="tertiary",
          folds=[("h", 0.02, 2.4, -0.55, 0.0), ("v", 0.012, 1.2, -0.55, 0.55)], cuts=8)
    cloth(f"M5_{tag}Leg_Boot", col, part, (1.12, 1.26), (1.14, 1.14), 0.94, offset=(0, -0.05, -0.51), mat=dark, slot="fixed",
          folds=[("h", 0.014, 3.0, -0.4, 0.1)], cuts=6)
    cloth(f"M5_{tag}Leg_BootTop", col, part, (1.2, 1.2), (1.2, 1.2), 0.14, offset=(0, 0, -0.06), mat=dark, slot="fixed",
          folds=[("v", 0.012, 3.0, -0.07, 0.07)], cuts=4)
    plate(f"M5_{tag}Leg_Sole", col, part, (1.14, 1.3, 0.1), offset=(0, -0.06, -0.99), mat=dark, slot="fixed")
print(len(col.objects), "pieces")
