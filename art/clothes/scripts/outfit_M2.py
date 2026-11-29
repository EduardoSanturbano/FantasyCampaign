
import bpy, math
exec(bpy.data.texts["clothing_lib2"].as_string())
lc = bpy.context.view_layer.layer_collection.children
if "M1_Worker" in lc: lc["M1_Worker"].exclude = True
clear_collection("M2_Shepherd")
col = collection("M2_Shepherd")
bpy.context.view_layer.layer_collection.children["M2_Shepherd"].exclude = False
for m in ("M2_Knit", "M2_KnitRib", "M2_Canvas", "M2_Wrap", "M2_Boot", "M2_Rope"):
    if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
knit = fabric("M2_Knit", (128, 104, 80), "knit")        # oat-brown chunky knit
rib = fabric("M2_KnitRib", (104, 98, 90), "knit")       # grey ribbing (hem, cuffs, collar)
canvas = fabric("M2_Canvas", (106, 100, 92), "canvas")  # warm grey trousers
wrap = fabric("M2_Wrap", (120, 112, 100), "canvas")     # leg wraps, a shade lighter
boot = fabric("M2_Boot", (58, 45, 36), "leather")
rope = fabric("M2_Rope", (88, 70, 52), "canvas")

# --- Long chunky sweater: hip length, flaring a little at the hem ---------------
cloth("M2_Torso_Sweater", col, "Torso", (2.26, 1.24), (2.14, 1.12), 2.42, offset=(0, 0, -0.2), mat=knit, slot="primary",
      folds=[("v", 0.02, 1.6, -1.2, 1.2), ("h", 0.03, 2.4, -1.2, -0.5), ("d", 0.02, 0.9, 0.1, 1.0)], cuts=12)
cloth("M2_Torso_Hem", col, "Torso", (2.3, 1.28), (2.28, 1.26), 0.28, offset=(0, 0, -1.34), mat=rib, slot="secondary",
      folds=[("v", 0.014, 6.0, -0.14, 0.14)], cuts=6)
# Thick folded collar (a squared cowl around the neck)
cloth("M2_Torso_Collar", col, "Torso", (1.5, 1.22), (1.38, 1.1), 0.34, offset=(0, 0, 1.12), mat=rib, slot="secondary",
      folds=[("v", 0.016, 5.0, -0.17, 0.17)], cuts=5, open_top=True)
# Rope belt cinching the sweater, knotted at the side
plate("M2_Torso_Rope", col, "Torso", (2.3, 1.28, 0.08), offset=(0, 0, -0.78), mat=rope, slot="tertiary")
plate("M2_Torso_RopeKnot", col, "Torso", (0.16, 0.12, 0.16), offset=(0.6, -0.66, -0.8), mat=rope, slot="tertiary", rot=(0, 20, 0))
for i, (dx, h, r) in enumerate(((0.56, 0.5, 6), (0.68, 0.42, -8))):
    plate(f"M2_Torso_RopeEnd{i}", col, "Torso", (0.06, 0.06, h), offset=(dx, -0.67, -0.8 - h / 2), mat=rope, slot="tertiary", rot=(0, r, 0))

# --- Knit sleeves pushed up, bunching above ribbed cuffs ------------------------
for part in ("Left Arm", "Right Arm"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"M2_{tag}Arm_Sleeve", col, part, (1.16, 1.16), (1.12, 1.12), 1.74, offset=(0, 0, 0.23), mat=knit, slot="primary",
          folds=[("h", 0.035, 2.6, -0.8, -0.1), ("v", 0.014, 1.6, -0.8, 0.8)], cuts=10)
    cloth(f"M2_{tag}Arm_Cuff", col, part, (1.08, 1.08), (1.1, 1.1), 0.3, offset=(0, 0, -0.76), mat=rib, slot="secondary",
          folds=[("v", 0.012, 6.0, -0.15, 0.15)], cuts=5)

# --- Wide canvas trousers, legs wrapped below the knee, soft low boots ----------
for part in ("Left Leg", "Right Leg"):
    tag = "L" if part.startswith("Left") else "R"
    s = -1 if tag == "L" else 1
    cloth(f"M2_{tag}Leg_Trousers", col, part, (1.12, 1.12), (1.1, 1.1), 0.92, offset=(0, 0, 0.53), mat=canvas, slot="tertiary",
          folds=[("v", 0.02, 1.2, -0.46, 0.46), ("h", 0.02, 1.8, -0.46, 0.0)], cuts=8)
    # bloused fabric bunching over the top of the wraps
    cloth(f"M2_{tag}Leg_Bunch", col, part, (1.2, 1.2), (1.16, 1.16), 0.26, offset=(0, 0, 0.0), mat=canvas, slot="tertiary",
          folds=[("v", 0.03, 2.6, -0.13, 0.13)], cuts=5)
    # leg wraps: overlapping diagonal bands from the ankle up
    cloth(f"M2_{tag}Leg_WrapBase", col, part, (1.1, 1.1), (1.1, 1.1), 0.62, offset=(0, 0, -0.45), mat=wrap, slot="tertiary",
          folds=[], noise_amp=0.006, cuts=4)
    # wrapped strips crossing diagonally, alternating direction like real puttees
    for i in range(4):
        tilt = (8 if i % 2 == 0 else -8) * s
        plate(f"M2_{tag}Leg_Wrap{i}", col, part, (1.15, 1.15, 0.12), offset=(0, 0, -0.66 + i * 0.16), mat=wrap, slot="tertiary", rot=(0, tilt, 0))
    cloth(f"M2_{tag}Leg_Boot", col, part, (1.12, 1.24), (1.12, 1.14), 0.32, offset=(0, -0.05, -0.84), mat=boot, slot="fixed",
          folds=[("h", 0.012, 4.0, -0.16, 0.16)], cuts=4)
    plate(f"M2_{tag}Leg_Sole", col, part, (1.14, 1.28, 0.06), offset=(0, -0.06, -0.97), mat=boot, slot="fixed")
print(len(col.objects), "pieces")
