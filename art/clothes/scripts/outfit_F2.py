
import bpy, math
exec(bpy.data.texts["clothing_lib2"].as_string())
lc = bpy.context.view_layer.layer_collection.children
for n in ("M1_Worker", "M2_Shepherd", "M3_Veteran", "M4_Pilgrim", "ARCHIVE_Aristocrat", "M_Scribe", "F_Herbalist", "F1_Miller"):
    if n in lc: lc[n].exclude = True
clear_collection("F2_Scout")
col = collection("F2_Scout")
bpy.context.view_layer.layer_collection.children["F2_Scout"].exclude = False
for m in ("F2_Tunic", "F2_Mantle", "F2_Dark"):
    if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
tunic = fabric("F2_Tunic", (118, 122, 104), "wool")    # muted grey-green
mantle = fabric("F2_Mantle", (96, 77, 60), "wool")     # brown mantle
dark = fabric("F2_Dark", (56, 49, 44), "leather")      # trousers / boots / belt family
trou = fabric("F2_Trousers", (90, 75, 61), "wool")

def cut(target, loc, size, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=[math.radians(a) for a in rot])
    c = bpy.context.active_object; c.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    m = target.modifiers.new("Cut", "BOOLEAN"); m.object = c; m.operation = "DIFFERENCE"; m.solver = "EXACT"
    target.modifiers.move(len(target.modifiers) - 1, 0)
    bpy.context.view_layer.objects.active = target
    bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.data.objects.remove(c, do_unlink=True)

# --- Fitted tunic with a laced slit neck ----------------------------------------------------
body = cloth("F2_Torso_Tunic", col, "Torso", (2.1, 1.1), (2.1, 1.1), 2.02, mat=tunic, slot="primary",
             folds=[("d", 0.02, 1.0, -0.6, 0.8), ("v", 0.012, 1.6, -1.0, 1.0)], cuts=12)
cut(body, (0, -0.6, 4.02), (0.36, 0.3, 0.36), (0, 45, 0))      # small slit at the neck
for i, (z, w) in enumerate(((0.86, 0.22), (0.76, 0.14))):
    plate(f"F2_Torso_Lace{i}", col, "Torso", (w, 0.02, 0.022), offset=(0, -0.56, z), mat=dark, slot="fixed", rot=(0, (-1) ** i * 12, 0))
# Short skirt of the tunic, split at the sides so each leg moves freely: front and back panels
for name, y, rot in (("Front", -0.585, -6), ("Back", 0.585, 6)):
    cloth(f"F2_Torso_Tail{name}", col, "Torso", (1.96, 0.07), (2.02, 0.07), 0.62, offset=(0, y, -1.28), mat=tunic, slot="primary",
          folds=[("v", 0.02, 1.8, -0.31, 0.31)], cuts=8, rot=(rot, 0, 0))
# Thin belt slung low on the hips, buckle off-center
cloth("F2_Torso_Belt", col, "Torso", (2.16, 1.16), (2.16, 1.16), 0.12, offset=(0, 0, -0.9), mat=dark, slot="fixed",
      folds=[], noise_amp=0.003, cuts=4, rot=(0, 4, 0))
plate("F2_Torso_BeltBuckle", col, "Torso", (0.14, 0.05, 0.16), offset=(0.45, -0.6, -0.87), mat=mantle, slot="secondary", rot=(0, 4, 0))

# --- Short shoulder mantle with the hood down, clasped at the front ---------------------------
# drapes over the shoulders onto the top of the arms
cloth("F2_Torso_Mantle", col, "Torso", (4.3, 1.46), (4.12, 1.28), 0.62, offset=(0, 0, 0.78), mat=mantle, slot="secondary",
      folds=[("v", 0.03, 1.8, -0.31, 0.31)], cuts=12, open_bottom=True)
cloth("F2_Torso_Hood", col, "Torso", (1.4, 0.48), (1.24, 0.5), 0.5, offset=(0, 0.66, 1.08), mat=mantle, slot="secondary",
      folds=[("h", 0.024, 2.6, -0.25, 0.25), ("v", 0.016, 1.6, -0.25, 0.25)], cuts=6, rot=(16, 0, 0))
plate("F2_Torso_Clasp", col, "Torso", (0.16, 0.06, 0.16), offset=(0, -0.71, 0.62), mat=dark, slot="fixed", rot=(0, 45, 0))

# --- Fitted sleeves covering the shoulder, wrist wraps --------------------------------------
for part in ("Left Arm", "Right Arm"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"F2_{tag}Arm_Sleeve", col, part, (1.08, 1.08), (1.1, 1.1), 1.78, offset=(0, 0, 0.2), mat=tunic, slot="primary",
          folds=[("h", 0.02, 2.8, -0.75, 0.0), ("d", 0.01, 1.0, -0.8, 0.8)], cuts=10)
    plate(f"F2_{tag}Arm_Wrap", col, part, (1.12, 1.12, 0.22), offset=(0, 0, -0.7), mat=dark, slot="fixed")

# --- Trousers into knee boots with a folded top ---------------------------------------------
for part in ("Left Leg", "Right Leg"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"F2_{tag}Leg_Trousers", col, part, (1.08, 1.08), (1.08, 1.08), 0.86, offset=(0, 0, 0.56), mat=trou, slot="tertiary",
          folds=[("h", 0.014, 2.4, -0.43, 0.2)], cuts=6)
    cloth(f"F2_{tag}Leg_Boot", col, part, (1.12, 1.24), (1.12, 1.12), 1.08, offset=(0, -0.05, -0.44), mat=dark, slot="fixed",
          folds=[("h", 0.014, 3.0, -0.5, 0.0), ("v", 0.008, 1.0, -0.5, 0.5)], cuts=8)
    cloth(f"F2_{tag}Leg_BootFold", col, part, (1.2, 1.2), (1.22, 1.22), 0.22, offset=(0, 0, 0.16), mat=dark, slot="fixed",
          folds=[("v", 0.01, 2.0, -0.11, 0.11)], cuts=3)
    plate(f"F2_{tag}Leg_Sole", col, part, (1.14, 1.3, 0.06), offset=(0, -0.06, -0.97), mat=dark, slot="fixed")
print(len(col.objects), "pieces")
