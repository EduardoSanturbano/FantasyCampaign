
import bpy, math
exec(bpy.data.texts["clothing_lib2"].as_string())
lc = bpy.context.view_layer.layer_collection.children
for n in ("M1_Worker", "M2_Shepherd", "M3_Aristocrat"):
    if n in lc: lc[n].exclude = True
clear_collection("M4_Pilgrim")
col = collection("M4_Pilgrim")
bpy.context.view_layer.layer_collection.children["M4_Pilgrim"].exclude = False
for m in ("M4_Coat", "M4_Sand", "M4_Brown"):
    if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
coat = fabric("M4_Coat", (150, 143, 127), "canvas")   # bone-grey overcoat
sand = fabric("M4_Sand", (112, 99, 80), "linen")     # sash, wraps, trousers
brown = fabric("M4_Brown", (70, 55, 43), "leather")   # boots, straps

# --- Wrap-front overcoat ------------------------------------------------------------
cloth("M4_Torso_Coat", col, "Torso", (2.18, 1.18), (2.14, 1.14), 2.04, mat=coat, slot="primary",
      folds=[("d", 0.026, 0.9, -0.4, 0.9), ("v", 0.014, 1.5, -1.0, 1.0)], cuts=12)
# Overlapping front flap crossing diagonally from the left shoulder down to the right of the waist.
# Built straight, then sheared so its edges stay vertical-sided and inside the torso.
def shear(ob, k):
    for v in ob.data.vertices:
        v.co.x += k * v.co.z
flap = cloth("M4_Torso_Overlap", col, "Torso", (1.0, 0.06), (1.0, 0.06), 1.5, offset=(0.2, -0.6, 0.27), mat=coat, slot="primary",
             folds=[("v", 0.018, 1.6, -0.75, 0.75)], cuts=8)
shear(flap, -0.55)
edge = plate("M4_Torso_OverlapEdge", col, "Torso", (0.08, 0.07, 1.5), offset=(-0.3, -0.64, 0.27), mat=sand, slot="secondary")
shear(edge, -0.55)
# Wide cloth sash wound around the waist, one end hanging
cloth("M4_Torso_Sash", col, "Torso", (2.26, 1.26), (2.24, 1.24), 0.42, offset=(0, 0, -0.62), mat=sand, slot="secondary",
      folds=[("h", 0.02, 6.0, -0.21, 0.21)], cuts=6)
cloth("M4_Torso_SashEnd", col, "Torso", (0.3, 0.06), (0.26, 0.06), 0.5, offset=(-0.62, -0.66, -1.0), mat=sand, slot="secondary",
      folds=[("v", 0.015, 2.0, -0.25, 0.25)], cuts=5, rot=(-4, 0, 6))
# Hood lying down on the shoulders, gathered around the neck
cloth("M4_Torso_Cowl", col, "Torso", (1.6, 1.3), (1.4, 1.16), 0.32, offset=(0, 0, 1.12), mat=coat, slot="primary",
      folds=[("v", 0.02, 3.0, -0.16, 0.16)], cuts=5, open_top=True)
cloth("M4_Torso_HoodDown", col, "Torso", (1.5, 0.5), (1.3, 0.56), 0.72, offset=(0, 0.72, 0.82), mat=coat, slot="primary",
      folds=[("h", 0.03, 2.4, -0.36, 0.36), ("v", 0.02, 1.6, -0.36, 0.36)], cuts=8, rot=(14, 0, 0))

# Long coat skirt to mid-shin, split for mobility (OUTFIT_RULES.md): the torso keeps only a
# short hip flare and the side panels; front and back hang from each leg (see the legs below).
cloth("M4_Torso_SkirtHip", col, "Torso", (2.36, 1.34), (2.2, 1.2), 0.34, offset=(0, 0, -1.18), mat=coat, slot="primary",
      folds=[("v", 0.024, 3.0, -0.17, 0.17)], cuts=8, open_top=True, open_bottom=True)
for s in (-1, 1):
    tag = "L" if s < 0 else "R"
    cloth(f"M4_Torso_SkirtSide{tag}", col, "Torso", (0.08, 1.26), (0.08, 1.22), 1.56, offset=(s * 1.13, 0, -1.76), mat=coat, slot="primary",
          folds=[("v", 0.024, 1.5, -0.78, 0.78)], cuts=7, rot=(0, s * 7, 0))

# --- Sleeves with wrapped forearms ------------------------------------------------
for part in ("Left Arm", "Right Arm"):
    tag = "L" if part.startswith("Left") else "R"
    s = -1 if tag == "L" else 1
    cloth(f"M4_{tag}Arm_Sleeve", col, part, (1.18, 1.18), (1.14, 1.14), 1.22, offset=(0, 0, 0.47), mat=coat, slot="primary",
          folds=[("h", 0.026, 2.6, -0.56, 0.0), ("v", 0.014, 1.4, -0.56, 0.56)], cuts=8)
    cloth(f"M4_{tag}Arm_WrapBase", col, part, (1.07, 1.07), (1.07, 1.07), 0.8, offset=(0, 0, -0.52), mat=sand, slot="secondary",
          folds=[], noise_amp=0.006, cuts=4)
    for i in range(4):
        plate(f"M4_{tag}Arm_Wrap{i}", col, part, (1.1, 1.1, 0.1), offset=(0, 0, -0.82 + i * 0.17), mat=sand, slot="secondary", rot=(0, (7 if i % 2 else -7) * s, 0))

# --- Loose trousers, wrapped shins, soft boots ---------------------------------------
for part in ("Left Leg", "Right Leg"):
    tag = "L" if part.startswith("Left") else "R"
    s = -1 if tag == "L" else 1
    cloth(f"M4_{tag}Leg_Trousers", col, part, (1.12, 1.12), (1.08, 1.08), 1.02, offset=(0, 0, 0.48), mat=sand, slot="secondary",
          folds=[("v", 0.018, 1.3, -0.5, 0.5), ("h", 0.016, 2.0, -0.5, -0.1)], cuts=8)
    cloth(f"M4_{tag}Leg_Wraps", col, part, (1.1, 1.1), (1.12, 1.12), 0.5, offset=(0, 0, -0.26), mat=sand, slot="secondary",
          folds=[("h", 0.02, 6.0, -0.25, 0.25)], cuts=6)
    for i in range(3):
        plate(f"M4_{tag}Leg_Strap{i}", col, part, (1.15, 1.15, 0.06), offset=(0, 0, -0.42 + i * 0.16), mat=brown, slot="fixed", rot=(0, (6 if i % 2 else -6) * s, 0))
    # coat skirt panel riding on the leg: closed above the leg top, open at the bottom
    cloth(f"M4_{tag}Leg_CoatPanel", col, part, (1.22, 1.42), (1.12, 1.22), 1.6, offset=(s * 0.04, 0, 0.23), mat=coat, slot="primary",
          folds=[("v", 0.028, 1.5, -0.8, 0.8)], cuts=10, open_bottom=True)
    cloth(f"M4_{tag}Leg_Boot",col, part, (1.12, 1.24), (1.12, 1.14), 0.48, offset=(0, -0.05, -0.76), mat=brown, slot="fixed",
          folds=[("h", 0.012, 4.0, -0.24, 0.24)], cuts=5)
    plate(f"M4_{tag}Leg_Sole", col, part, (1.14, 1.28, 0.1), offset=(0, -0.06, -0.99), mat=brown, slot="fixed")
print(len(col.objects), "pieces")
