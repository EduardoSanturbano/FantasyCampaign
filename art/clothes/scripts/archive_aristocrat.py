
import bpy, math
exec(bpy.data.texts["clothing_lib2"].as_string())
lc = bpy.context.view_layer.layer_collection.children
for n in ("M1_Worker", "M2_Shepherd"):
    if n in lc: lc[n].exclude = True
clear_collection("ARCHIVE_Aristocrat")
col = collection("ARCHIVE_Aristocrat")
bpy.context.view_layer.layer_collection.children["ARCHIVE_Aristocrat"].exclude = False
for m in ("M3_Coat", "M3_Vest", "M3_Cravat", "M3_Boot", "M3_Button"):
    if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
coat = fabric("M3_Coat", (74, 84, 98), "wool")      # faded slate blue
vest = fabric("M3_Vest", (52, 58, 68), "wool")      # darker blue-grey (vest, trousers)
cravat = fabric("M3_Cravat", (150, 154, 158), "linen")  # pale ash
boot = fabric("M3_Boot", (38, 36, 38), "leather")
button = fabric("M3_Button", (96, 98, 100), "leather")

def cut(target, loc, size, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=[math.radians(a) for a in rot])
    c = bpy.context.active_object; c.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    m = target.modifiers.new("Cut", "BOOLEAN"); m.object = c; m.operation = "DIFFERENCE"; m.solver = "EXACT"
    target.modifiers.move(len(target.modifiers) - 1, 0)
    bpy.context.view_layer.objects.active = target
    bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.data.objects.remove(c, do_unlink=True)

# --- Vest underneath, with a cravat ------------------------------------------------
cloth("M3_Torso_Vest", col, "Torso", (2.08, 1.08), (2.08, 1.08), 2.0, mat=vest, slot="secondary",
      folds=[("h", 0.012, 3.0, -1.0, -0.6)], cuts=8)
for i, z in enumerate((0.15, -0.15, -0.45, -0.75)):
    plate(f"M3_Torso_VestButton{i}", col, "Torso", (0.08, 0.03, 0.08), offset=(0, -0.56, z), mat=button, slot="fixed")
cloth("M3_Torso_CravatBand", col, "Torso", (1.2, 1.14), (1.2, 1.14), 0.18, offset=(0, 0, 0.94), mat=cravat, slot="tertiary",
      folds=[("v", 0.01, 4.0, -0.09, 0.09)], cuts=4)
cloth("M3_Torso_CravatFall", col, "Torso", (0.42, 0.08), (0.3, 0.08), 0.62, offset=(0, -0.6, 0.55), mat=cravat, slot="tertiary",
      folds=[("v", 0.02, 3.0, -0.3, 0.3), ("h", 0.012, 3.0, -0.3, 0.3)], cuts=6, rot=(-6, 0, 0))

# --- Frock coat: open front, lapels, standing collar ----------------------------------
body = cloth("M3_Torso_Coat", col, "Torso", (2.2, 1.2), (2.16, 1.16), 2.06, mat=coat, slot="primary",
             folds=[("d", 0.022, 0.9, -0.3, 0.9), ("v", 0.014, 1.4, -1.0, 1.0)], cuts=12)
cut(body, (0, -0.62, 3.0), (0.86, 0.3, 2.2))   # open front showing the vest
for s in (-1, 1):
    tag = "L" if s < 0 else "R"
    # wide lapel folded back on each side of the opening
    plate(f"M3_Torso_Lapel{tag}", col, "Torso", (0.34, 0.05, 0.9), offset=(s * 0.5, -0.615, 0.5), mat=coat, slot="primary", rot=(0, s * 16, 0))
    plate(f"M3_Torso_LapelEdge{tag}", col, "Torso", (0.06, 0.06, 1.15), offset=(s * 0.44, -0.6, -0.4), mat=coat, slot="primary")
# Standing collar rising behind the neck
plate("M3_Torso_Collar", col, "Torso", (1.5, 0.12, 0.42), offset=(0, 0.42, 1.18), mat=coat, slot="primary", rot=(-10, 0, 0))
for s in (-1, 1):
    plate(f"M3_Torso_CollarSide{'L' if s < 0 else 'R'}", col, "Torso", (0.12, 0.9, 0.36), offset=(s * 0.72, 0.02, 1.15), mat=coat, slot="primary")

# Coat tails: two back panels and two side front panels hanging to the knee, flaring out
for s in (-1, 1):
    tag = "L" if s < 0 else "R"
    cloth(f"M3_Torso_TailBack{tag}", col, "Torso", (1.08, 0.08), (1.02, 0.08), 1.5, offset=(s * 0.53, 0.66, -1.72), mat=coat, slot="primary",
          folds=[("v", 0.03, 1.4, -0.75, 0.75)], cuts=8, rot=(9, 0, 0))
    cloth(f"M3_Torso_TailFront{tag}", col, "Torso", (0.62, 0.08), (0.6, 0.08), 1.42, offset=(s * 0.78, -0.66, -1.68), mat=coat, slot="primary",
          folds=[("v", 0.025, 1.6, -0.7, 0.7)], cuts=6, rot=(-8, 0, s * -4))
    cloth(f"M3_Torso_TailSide{tag}", col, "Torso", (0.08, 1.24), (0.08, 1.2), 1.46, offset=(s * 1.14, 0, -1.7), mat=coat, slot="primary",
          folds=[("v", 0.02, 1.6, -0.7, 0.7)], cuts=6, rot=(0, s * 8, 0))

# --- Sleeves with deep turned-back cuffs --------------------------------------------
for part in ("Left Arm", "Right Arm"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"M3_{tag}Arm_Sleeve", col, part, (1.12, 1.12), (1.12, 1.12), 1.66, offset=(0, 0, 0.16), mat=coat, slot="primary",
          folds=[("h", 0.022, 2.6, -0.75, 0.0), ("d", 0.012, 1.0, -0.8, 0.8)], cuts=10)
    cloth(f"M3_{tag}Arm_Cuff", col, part, (1.22, 1.22), (1.2, 1.2), 0.38, offset=(0, 0, -0.62), mat=coat, slot="primary",
          folds=[("v", 0.01, 3.0, -0.19, 0.19)], cuts=4)
    for i, z in enumerate((-0.56, -0.7)):
        plate(f"M3_{tag}Arm_CuffButton{i}", col, part, (0.07, 0.03, 0.07), offset=(0, -0.62, z), mat=button, slot="fixed")
    cloth(f"M3_{tag}Arm_ShirtCuff", col, part, (1.06, 1.06), (1.06, 1.06), 0.12, offset=(0, 0, -0.86), mat=cravat, slot="tertiary",
          folds=[("v", 0.012, 5.0, -0.06, 0.06)], cuts=3)

# --- Slim trousers into knee-high riding boots ----------------------------------------
for part in ("Left Leg", "Right Leg"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"M3_{tag}Leg_Trousers", col, part, (1.08, 1.08), (1.08, 1.08), 0.8, offset=(0, 0, 0.6), mat=vest, slot="secondary",
          folds=[("h", 0.012, 2.4, -0.4, 0.4)], cuts=6)
    cloth(f"M3_{tag}Leg_Boot", col, part, (1.12, 1.26), (1.16, 1.16), 1.22, offset=(0, -0.05, -0.38), mat=boot, slot="fixed",
          folds=[("h", 0.012, 3.0, -0.6, -0.2), ("v", 0.008, 1.0, -0.6, 0.6)], cuts=8)
    cloth(f"M3_{tag}Leg_BootTop", col, part, (1.22, 1.22), (1.24, 1.24), 0.16, offset=(0, 0, 0.26), mat=boot, slot="fixed",
          folds=[], noise_amp=0.004, cuts=3)
    plate(f"M3_{tag}Leg_Sole", col, part, (1.14, 1.3, 0.07), offset=(0, -0.06, -0.965), mat=boot, slot="fixed")
print(len(col.objects), "pieces")
