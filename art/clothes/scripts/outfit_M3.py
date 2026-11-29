
import bpy, math
exec(bpy.data.texts["clothing_lib2"].as_string())
lc = bpy.context.view_layer.layer_collection.children
for n in ("M1_Worker", "M2_Shepherd", "M4_Pilgrim", "ARCHIVE_Aristocrat"):
    if n in lc: lc[n].exclude = True
clear_collection("M3_Veteran")
col = collection("M3_Veteran")
bpy.context.view_layer.layer_collection.children["M3_Veteran"].exclude = False
for m in ("M3_Gambeson", "M3_GambesonPatch", "M3_Trousers", "M3_TrouserPatch", "M3_Leather"):
    if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
gamb = fabric("M3_Gambeson", (128, 104, 77), "canvas")       # faded ochre-brown padded jacket
patch = fabric("M3_GambesonPatch", (106, 87, 64), "canvas")   # darker patch, same family
trousers = fabric("M3_Trousers", (80, 74, 60), "wool")        # dark olive-brown
knee = fabric("M3_TrouserPatch", (94, 86, 70), "wool")
leather = fabric("M3_Leather", (58, 46, 37), "leather")

# --- Gambeson: vertical quilting channels on the body, short flared hem ----------------
cloth("M3_Torso_Gambeson", col, "Torso", (2.2, 1.2), (2.16, 1.16), 2.06, offset=(0, 0, 0.0), mat=gamb, slot="primary",
      folds=[("v", 0.03, 4.0, -1.03, 1.03), ("h", 0.012, 1.2, -1.0, 1.0)], noise_amp=0.006, cuts=16)
cloth("M3_Torso_Hem", col, "Torso", (2.34, 1.3), (2.22, 1.2), 0.42, offset=(0, 0, -1.2), mat=gamb, slot="primary",
      folds=[("v", 0.03, 4.0, -0.21, 0.21)], noise_amp=0.006, cuts=8, open_top=True)
# Standing padded collar
cloth("M3_Torso_Collar", col, "Torso", (1.46, 1.2), (1.38, 1.12), 0.3, offset=(0, 0, 1.15), mat=gamb, slot="primary",
      folds=[("v", 0.012, 4.0, -0.15, 0.15)], cuts=5, open_top=True)
# Side closure: seam off-center with leather tabs and square buckles
plate("M3_Torso_Seam", col, "Torso", (0.06, 0.05, 2.0), offset=(0.42, -0.6, 0.0), mat=patch, slot="primary")
for i, z in enumerate((0.75, 0.3, -0.15)):
    plate(f"M3_Torso_Tab{i}", col, "Torso", (0.34, 0.035, 0.1), offset=(0.42, -0.625, z), mat=leather, slot="fixed")
    plate(f"M3_Torso_Buckle{i}", col, "Torso", (0.1, 0.045, 0.12), offset=(0.56, -0.64, z), mat=leather, slot="fixed")
# Wide belt with a square buckle
cloth("M3_Torso_Belt", col, "Torso", (2.24, 1.24), (2.24, 1.24), 0.2, offset=(0, 0, -0.84), mat=leather, slot="fixed",
      folds=[], noise_amp=0.004, cuts=4)
plate("M3_Torso_BeltBuckle", col, "Torso", (0.24, 0.05, 0.24), offset=(-0.2, -0.64, -0.84), mat=leather, slot="fixed")

# --- Quilted sleeves covering the shoulder, leather wrist band ----------------------------
for part in ("Left Arm", "Right Arm"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"M3_{tag}Arm_Sleeve", col, part, (1.16, 1.16), (1.16, 1.16), 1.76, offset=(0, 0, 0.21), mat=gamb, slot="primary",
          folds=[("h", 0.028, 4.0, -0.88, 0.88)], noise_amp=0.006, cuts=12)
    plate(f"M3_{tag}Arm_Cuff", col, part, (1.2, 1.2, 0.16), offset=(0, 0, -0.66), mat=leather, slot="fixed")
# A patch sewn on the left shoulder
plate("M3_LArm_Patch", col, "Left Arm", (0.05, 0.62, 0.52), offset=(-0.6, 0.02, 0.62), mat=patch, slot="primary")
plate("M3_LArm_PatchTop", col, "Left Arm", (0.5, 0.62, 0.04), offset=(-0.32, 0.02, 1.09), mat=patch, slot="primary")

# --- Wool trousers (patched knee) and buckled mid-calf boots ------------------------------
for part in ("Left Leg", "Right Leg"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"M3_{tag}Leg_Trousers", col, part, (1.1, 1.1), (1.08, 1.08), 1.1, offset=(0, 0, 0.45), mat=trousers, slot="secondary",
          folds=[("h", 0.02, 2.4, -0.55, 0.0), ("v", 0.012, 1.2, -0.55, 0.55)], cuts=8)
    cloth(f"M3_{tag}Leg_Boot", col, part, (1.12, 1.26), (1.14, 1.14), 0.96, offset=(0, -0.05, -0.5), mat=leather, slot="fixed",
          folds=[("h", 0.014, 3.0, -0.4, 0.1)], cuts=6)
    plate(f"M3_{tag}Leg_BootStrap", col, part, (1.18, 1.18, 0.1), offset=(0, 0, -0.18), mat=leather, slot="fixed")
    plate(f"M3_{tag}Leg_BootBuckle", col, part, (0.12, 0.05, 0.14), offset=(0.3, -0.61, -0.18), mat=patch, slot="fixed")
    plate(f"M3_{tag}Leg_Sole", col, part, (1.14, 1.3, 0.07), offset=(0, -0.06, -0.965), mat=leather, slot="fixed")
plate("M3_RLeg_KneePatch", col, "Right Leg", (0.5, 0.04, 0.42), offset=(0.04, -0.57, 0.38), mat=knee, slot="secondary", rot=(0, 4, 0))
print(len(col.objects), "pieces")
