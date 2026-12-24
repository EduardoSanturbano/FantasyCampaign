import bpy, math
exec(bpy.data.texts["clothing_lib2"].as_string())
# F5 Huntress ("Caçadora"): the feminine bare-armed outfit, made so the race skins show. A linen
# chemise with short puffed sleeves (shoulders covered, arms bare below), a laced leather bodice,
# an archer's bracer on the LEFT forearm only (her signature piece), a belt with a short side
# panel over the right hip, trousers and soft knee boots. Muted moss, oat linen, brown leather.
clear_collection("F5_Huntress")
col = collection("F5_Huntress")
bpy.context.view_layer.layer_collection.children["F5_Huntress"].exclude = False
for m in ("F5_Linen", "F5_Bodice", "F5_Leather", "F5_Trousers", "F5_Dark"):
    if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
linen = fabric("F5_Linen", (168, 156, 130), "linen")      # oat chemise
bodice = fabric("F5_Bodice", (86, 92, 66), "leather")     # moss leather bodice
leather = fabric("F5_Leather", (96, 72, 54), "leather")   # bracer, belt, side panel
trousers = fabric("F5_Trousers", (84, 70, 56), "wool")    # brown trousers
dark = fabric("F5_Dark", (56, 44, 36), "leather")         # boots, laces

# --- Chemise: shows above the bodice and as the sleeves ------------------------------------------
cloth("F5_Torso_Chemise", col, "Torso", (2.08, 1.08), (2.1, 1.1), 2.03, mat=linen, slot="secondary",
      folds=[("v", 0.014, 2.0, 0.4, 1.0)], cuts=10)
# --- Laced bodice from the hips to the bust, straight top edge ----------------------------------
cloth("F5_Torso_Bodice", col, "Torso", (2.18, 1.18), (2.15, 1.15), 1.5, offset=(0, 0, -0.27), mat=bodice, slot="primary",
      folds=[("h", 0.008, 2.0, -0.75, 0.75)], noise_amp=0.004, cuts=10)
plate("F5_Torso_LaceGap", col, "Torso", (0.1, 0.03, 1.2), offset=(0, -0.595, -0.3), mat=linen, slot="secondary")
for i, z in enumerate((0.18, -0.06, -0.3, -0.54, -0.78)):
    for k, r in enumerate((35, -35)):
        plate(f"F5_Torso_Lace{i}{k}", col, "Torso", (0.26, 0.02, 0.025), offset=(0, -0.61, z), mat=dark, slot="fixed", rot=(0, r, 0))
# short peplum flaps at the sides of the hip only (front/back stay clear for the legs)
for s in (-1, 1):
    cloth(f"F5_Torso_Peplum{'L' if s < 0 else 'R'}", col, "Torso", (0.12, 1.14), (0.1, 1.12), 0.36, offset=(s * 1.06, 0, -1.16),
          mat=bodice, slot="primary", folds=[("v", 0.01, 2.0, -0.18, 0.18)], noise_amp=0.004, cuts=4)
# --- Belt and a short leather side panel over the right hip ---------------------------------------
cloth("F5_Torso_Belt", col, "Torso", (2.24, 1.24), (2.24, 1.24), 0.16, offset=(0, 0, -0.92), mat=leather, slot="tertiary",
      folds=[], noise_amp=0.004, cuts=4)
plate("F5_Torso_Buckle", col, "Torso", (0.18, 0.05, 0.18), offset=(-0.3, -0.645, -0.92), mat=dark, slot="fixed")
cloth("F5_Torso_HipPanel", col, "Torso", (0.62, 0.08), (0.56, 0.08), 0.42, offset=(0.82, -0.56, -1.18), mat=leather, slot="tertiary",
      folds=[("v", 0.008, 1.5, -0.2, 0.2)], noise_amp=0.004, cuts=4, rot=(-4, 0, 0))

# --- Short puffed sleeves covering the shoulder, gathered band at the bottom; bare arms ------------
for part in ("Left Arm", "Right Arm"):
    tag = "L" if part.startswith("Left") else "R"
    # puffed: widest near the bottom, gathered into a narrow band
    cloth(f"F5_{tag}Arm_Puff", col, part, (1.3, 1.3), (1.16, 1.16), 0.56, offset=(0, 0, 0.77), mat=linen, slot="secondary",
          folds=[("v", 0.03, 3.0, -0.28, 0.28)], cuts=8)
    plate(f"F5_{tag}Arm_Band", col, part, (1.12, 1.12, 0.09), offset=(0, 0, 0.47), mat=linen, slot="secondary")
# archer's bracer: the character's LEFT forearm only (Blender "Right Arm" is the R6 left arm),
# laced on the outer side
plate("F5_RArm_Bracer", col, "Right Arm", (1.09, 1.09, 0.62), offset=(0, 0, -0.5), mat=leather, slot="tertiary", bevel=0.02)
for i, z in enumerate((-0.32, -0.5, -0.68)):
    plate(f"F5_RArm_BracerLace{i}", col, "Right Arm", (0.03, 0.3, 0.03), offset=(0.56, 0, z), mat=dark, slot="fixed", rot=(25, 0, 0))

# --- Trousers and soft knee boots folded at the top ------------------------------------------------
for part in ("Left Leg", "Right Leg"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"F5_{tag}Leg_Trousers", col, part, (1.1, 1.1), (1.08, 1.08), 1.0, offset=(0, 0, 0.5), mat=trousers, slot="tertiary",
          folds=[("v", 0.014, 1.3, -0.5, 0.5)], cuts=8)
    cloth(f"F5_{tag}Leg_Boot", col, part, (1.12, 1.24), (1.13, 1.13), 1.02, offset=(0, -0.04, -0.47), mat=dark, slot="fixed",
          folds=[("h", 0.016, 3.0, -0.45, 0.3)], cuts=6)
    cloth(f"F5_{tag}Leg_Cuff", col, part, (1.19, 1.19), (1.22, 1.22), 0.2, offset=(0, 0, 0.07), mat=dark, slot="fixed",
          folds=[("v", 0.012, 3.0, -0.1, 0.1)], cuts=4)
    plate(f"F5_{tag}Leg_Sole", col, part, (1.14, 1.28, 0.1), offset=(0, -0.05, -0.99), mat=dark, slot="fixed")
print(len(col.objects), "pieces")
