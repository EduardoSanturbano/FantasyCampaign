
import bpy, math
exec(bpy.data.texts["clothing_lib2"].as_string())
clear_collection("M1_Worker")
col = collection("M1_Worker")
bpy.context.view_layer.layer_collection.children["M1_Worker"].exclude = False
for m in ("M1_Linen", "M1_Wool", "M1_Strap", "M1_Boot", "M1_Lace"):
    if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
linen = fabric("M1_Linen", (170, 158, 134), "linen")
wool = fabric("M1_Wool", (98, 78, 60), "wool")
strap = fabric("M1_Strap", (84, 64, 48), "leather")
boot = fabric("M1_Boot", (50, 39, 31), "leather")
lace = fabric("M1_Lace", (50, 39, 31), "leather")

def cut(target, loc, size, rot):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=[math.radians(a) for a in rot])
    c = bpy.context.active_object; c.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    m = target.modifiers.new("Cut", "BOOLEAN"); m.object = c; m.operation = "DIFFERENCE"; m.solver = "EXACT"
    target.modifiers.move(len(target.modifiers) - 1, 0)
    bpy.context.view_layer.objects.active = target
    bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.data.objects.remove(c, do_unlink=True)

# --- Shirt -------------------------------------------------------------------
shirt = cloth("M1_Torso_Shirt", col, "Torso", (2.06, 1.07), (2.1, 1.09), 2.02, mat=linen, slot="primary",
              folds=[("d", 0.03, 1.0, -0.2, 0.9), ("h", 0.03, 3.2, -1.0, -0.5), ("v", 0.015, 1.4, -1.0, 1.0)], cuts=12)
cut(shirt, (0, -0.62, 4.02), (0.62, 0.3, 0.62), (0, 45, 0))     # V-neck opening down to z~3.58
# Undershirt filling the V so no skin shows through the opening
plate("M1_Torso_Undershirt", col, "Torso", (0.66, 0.03, 0.56), offset=(0, -0.52, 0.74), mat=linen, slot="primary")
# Collar flaps lying along each edge of the V, top tilted outward
for s in (-1, 1):
    plate(f"M1_Torso_Collar{'L' if s < 0 else 'R'}", col, "Torso", (0.2, 0.045, 0.56), offset=(s * 0.25, -0.565, 0.78), mat=linen, slot="primary", rot=(0, s * 35, 0))
# Thin lacing across the V
for i, (z, w) in enumerate(((0.86, 0.36), (0.74, 0.24), (0.63, 0.13))):
    plate(f"M1_Torso_Lace{i}", col, "Torso", (w, 0.025, 0.022), offset=(0, -0.55, z), mat=lace, slot="fixed", rot=(0, (-1) ** i * 10, 0))

# --- High waistband + suspenders ------------------------------------------------
cloth("M1_Torso_Waistband", col, "Torso", (2.12, 1.12), (2.12, 1.12), 0.34, offset=(0, 0, -0.85), mat=wool, slot="secondary",
      folds=[("v", 0.012, 2.0, -0.2, 0.2)], cuts=4)
for s in (-1, 1):
    tag = "L" if s < 0 else "R"
    # straight straps: front and back meet the shoulder strap at the same x, above the shirt top
    plate(f"M1_Torso_SuspFront{tag}", col, "Torso", (0.15, 0.04, 1.8), offset=(s * 0.5, -0.578, 0.19), mat=strap, slot="secondary")
    plate(f"M1_Torso_SuspBack{tag}", col, "Torso", (0.15, 0.04, 1.8), offset=(s * 0.5, 0.578, 0.19), mat=strap, slot="secondary")
    plate(f"M1_Torso_SuspShoulder{tag}", col, "Torso", (0.15, 1.2, 0.04), offset=(s * 0.5, 0, 1.07), mat=strap, slot="secondary")
    plate(f"M1_Torso_SuspButton{tag}", col, "Torso", (0.09, 0.03, 0.09), offset=(s * 0.5, -0.6, -0.76), mat=lace, slot="fixed")

# --- Sleeves --------------------------------------------------------------------
for part in ("Left Arm", "Right Arm"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"M1_{tag}Arm_Sleeve", col, part, (1.2, 1.2), (1.1, 1.1), 1.72, offset=(0, 0, 0.23), mat=linen, slot="primary",
          folds=[("h", 0.04, 3.0, -0.78, 0.0), ("v", 0.018, 1.3, -0.8, 0.8)], cuts=10)
    cloth(f"M1_{tag}Arm_Cuff", col, part, (1.1, 1.1), (1.12, 1.12), 0.24, offset=(0, 0, -0.73), mat=linen, slot="primary",
          folds=[("v", 0.014, 3.0, -0.12, 0.12)], cuts=4)

# --- Trousers and boots -----------------------------------------------------------
for part in ("Left Leg", "Right Leg"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"M1_{tag}Leg_Trousers", col, part, (1.13, 1.13), (1.08, 1.08), 1.06, offset=(0, 0, 0.47), mat=wool, slot="secondary",
          folds=[("h", 0.026, 2.4, -0.48, 0.1), ("v", 0.014, 1.2, -0.5, 0.5)], cuts=10)
    cloth(f"M1_{tag}Leg_Blouse", col, part, (1.17, 1.17), (1.15, 1.15), 0.24, offset=(0, 0, 0.06), mat=wool, slot="secondary",
          folds=[("v", 0.025, 3.0, -0.12, 0.12)], cuts=5)
    cloth(f"M1_{tag}Leg_Boot", col, part, (1.12, 1.26), (1.12, 1.12), 0.92, offset=(0, -0.05, -0.5), mat=boot, slot="tertiary",
          folds=[("h", 0.016, 3.0, -0.38, 0.1)], cuts=6)
    cloth(f"M1_{tag}Leg_BootCuff", col, part, (1.2, 1.22), (1.2, 1.2), 0.18, offset=(0, -0.01, -0.07), mat=boot, slot="tertiary",
          folds=[("v", 0.01, 2.0, -0.09, 0.09)], cuts=3)
    plate(f"M1_{tag}Leg_Sole", col, part, (1.14, 1.3, 0.1), offset=(0, -0.06, -0.99), mat=lace, slot="fixed")
print(len(col.objects), "pieces")
