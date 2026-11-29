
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
mantle = fabric("F2_Mantle", (96, 77, 60), "leather")  # brown leather jerkin and shoulder caps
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
# Tunic ends at the hip; only narrow side tails hang below (the legs swing front/back, so
# nothing below the waist sits in front of or behind them).
for s in (-1, 1):
    cloth(f"F2_Torso_SideTail{'L' if s < 0 else 'R'}", col, "Torso", (0.07, 0.9), (0.07, 0.96), 0.56, offset=(s * 1.08, 0, -1.24), mat=tunic, slot="primary",
          folds=[("v", 0.014, 2.0, -0.28, 0.28)], cuts=5, rot=(0, s * 4, 0))
# Thin belt slung low on the hips, buckle off-center
cloth("F2_Torso_Belt", col, "Torso", (2.16, 1.16), (2.16, 1.16), 0.12, offset=(0, 0, -0.9), mat=dark, slot="fixed",
      folds=[], noise_amp=0.003, cuts=4, rot=(0, 4, 0))
plate("F2_Torso_BeltBuckle", col, "Torso", (0.14, 0.05, 0.16), offset=(0.45, -0.6, -0.87), mat=mantle, slot="secondary", rot=(0, 4, 0))

# --- Cropped leather jerkin: high collar, closed diagonally to the right side ----------------
cloth("F2_Torso_Jerkin", col, "Torso", (2.18, 1.18), (2.16, 1.16), 1.22, offset=(0, 0, 0.4), mat=mantle, slot="secondary",
      folds=[("h", 0.01, 2.0, -0.6, 0.6), ("d", 0.012, 1.0, -0.6, 0.6)], noise_amp=0.004, cuts=10)
cloth("F2_Torso_JerkinHem", col, "Torso", (2.22, 1.22), (2.22, 1.22), 0.08, offset=(0, 0, -0.2), mat=dark, slot="fixed",
      folds=[], noise_amp=0.002, cuts=3)
cloth("F2_Torso_Collar", col, "Torso", (1.36, 1.2), (1.3, 1.14), 0.36, offset=(0, 0, 1.17), mat=mantle, slot="secondary",
      folds=[], noise_amp=0.004, cuts=4, open_top=True)
seam = plate("F2_Torso_JerkinSeam", col, "Torso", (0.06, 0.05, 1.3), offset=(0.32, -0.6, 0.42), mat=dark, slot="fixed")
for v in seam.data.vertices:
    v.co.x += 0.45 * v.co.z   # leans from the collar out to the right side
for i, z in enumerate((0.85, 0.5, 0.15)):
    plate(f"F2_Torso_JerkinBuckle{i}", col, "Torso", (0.12, 0.05, 0.1), offset=(0.32 + (z - 0.42) * 0.45 + 0.1, -0.63, z), mat=dark, slot="fixed")
# --- Fitted sleeves covering the shoulder, wrist wraps --------------------------------------
for part in ("Left Arm", "Right Arm"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"F2_{tag}Arm_Sleeve", col, part, (1.08, 1.08), (1.1, 1.1), 1.78, offset=(0, 0, 0.2), mat=tunic, slot="primary",
          folds=[("h", 0.02, 2.8, -0.75, 0.0), ("d", 0.01, 1.0, -0.8, 0.8)], cuts=10)
    plate(f"F2_{tag}Arm_Wrap", col, part, (1.12, 1.12, 0.22), offset=(0, 0, -0.7), mat=dark, slot="fixed")
    cloth(f"F2_{tag}Arm_Cap", col, part, (1.18, 1.18), (1.16, 1.16), 0.5, offset=(0, 0, 0.87), mat=mantle, slot="secondary",
          folds=[], noise_amp=0.004, cuts=4)
    plate(f"F2_{tag}Arm_CapEdge", col, part, (1.2, 1.2, 0.06), offset=(0, 0, 0.6), mat=dark, slot="fixed")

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
