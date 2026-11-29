
import bpy, math
exec(bpy.data.texts["clothing_lib2"].as_string())
clear_collection("F3_Brawler")
col = collection("F3_Brawler")
bpy.context.view_layer.layer_collection.children["F3_Brawler"].exclude = False
for m in ("F3_Linen", "F3_Vest", "F3_Dark", "F3_Canvas"):
    if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
linen = fabric("F3_Linen", (166, 154, 130), "linen")    # oat shirt and hand wraps
vest = fabric("F3_Vest", (108, 78, 58), "leather")      # muted rust-brown leather vest
dark = fabric("F3_Dark", (64, 51, 42), "leather")       # sash, boots
canvas = fabric("F3_Canvas", (98, 82, 66), "canvas")    # wide trousers, between the two browns

def cut(target, loc, size, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=[math.radians(a) for a in rot])
    c = bpy.context.active_object; c.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    m = target.modifiers.new("Cut", "BOOLEAN"); m.object = c; m.operation = "DIFFERENCE"; m.solver = "EXACT"
    target.modifiers.move(len(target.modifiers) - 1, 0)
    bpy.context.view_layer.objects.active = target
    bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.data.objects.remove(c, do_unlink=True)

# --- Linen shirt (only the collar and sleeves really show) -----------------------------------
cloth("F3_Torso_Shirt", col, "Torso", (2.06, 1.06), (2.08, 1.08), 2.02, mat=linen, slot="secondary",
      folds=[("d", 0.02, 1.0, 0.2, 1.0)], cuts=10)
for s in (-1, 1):
    plate(f"F3_Torso_Collar{'L' if s < 0 else 'R'}", col, "Torso", (0.3, 0.05, 0.34), offset=(s * 0.22, -0.57, 0.86), mat=linen, slot="secondary", rot=(0, s * 30, 0))

# --- Laced leather vest, open V at the top, short split flaps at the hip ------------------------
v = cloth("F3_Torso_Vest", col, "Torso", (2.16, 1.16), (2.14, 1.14), 1.7, offset=(0, 0, -0.15), mat=vest, slot="primary",
          folds=[("h", 0.01, 2.0, -0.85, 0.85), ("d", 0.012, 1.0, 0.0, 0.85)], noise_amp=0.005, cuts=10)
cut(v, (0, -0.62, 3.75), (0.7, 0.3, 0.7), (0, 45, 0))
plate("F3_Torso_LaceGap", col, "Torso", (0.08, 0.03, 1.0), offset=(0, -0.585, -0.45), mat=linen, slot="secondary")
for i, z in enumerate((-0.05, -0.27, -0.49, -0.71, -0.93)):
    for k, r in enumerate((35, -35)):
        plate(f"F3_Torso_Lace{i}{k}", col, "Torso", (0.24, 0.02, 0.025), offset=(0, -0.6, z), mat=dark, slot="fixed", rot=(0, r, 0))
for name, y, rot in (("Front", -0.6, -5), ("Back", 0.6, 5)):
    for s in (-1, 1):
        cloth(f"F3_Torso_Flap{name}{'L' if s < 0 else 'R'}", col, "Torso", (0.98, 0.07), (0.98, 0.07), 0.4, offset=(s * 0.53, y, -1.18), mat=vest, slot="primary",
              folds=[], noise_amp=0.005, cuts=4, rot=(rot, 0, 0))

# --- Wide sash knotted at the left hip, two tails hanging -----------------------------------
cloth("F3_Torso_Sash", col, "Torso", (2.22, 1.22), (2.2, 1.2), 0.3, offset=(0, 0, -0.86), mat=dark, slot="tertiary",
      folds=[("h", 0.016, 7.0, -0.15, 0.15)], cuts=5)
plate("F3_Torso_SashKnot", col, "Torso", (0.22, 0.12, 0.24), offset=(-0.7, -0.64, -0.86), mat=dark, slot="tertiary", rot=(0, 15, 0))
for i, (dx, h, r) in enumerate(((-0.74, 0.36, 5), (-0.58, 0.28, -7))):  # short: they sit over the thigh
    cloth(f"F3_Torso_SashTail{i}", col, "Torso", (0.16, 0.05), (0.14, 0.05), h, offset=(dx, -0.66, -0.98 - h / 2), mat=dark, slot="tertiary",
          folds=[("v", 0.01, 2.0, -h / 2, h / 2)], cuts=4, rot=(0, r, 0))

# --- Sleeves rolled to the elbow (shoulder covered), wrapped forearms and hands ----------------
for part in ("Left Arm", "Right Arm"):
    tag = "L" if part.startswith("Left") else "R"
    s = -1 if tag == "L" else 1
    cloth(f"F3_{tag}Arm_Sleeve", col, part, (1.14, 1.14), (1.12, 1.12), 1.06, offset=(0, 0, 0.56), mat=linen, slot="secondary",
          folds=[("h", 0.02, 2.4, -0.53, 0.0), ("v", 0.014, 1.5, -0.53, 0.53)], cuts=8)
    cloth(f"F3_{tag}Arm_Roll", col, part, (1.2, 1.2), (1.2, 1.2), 0.24, offset=(0, 0, 0.0), mat=linen, slot="secondary",
          folds=[("h", 0.02, 5.0, -0.12, 0.12)], cuts=4)
    cloth(f"F3_{tag}Arm_Wrap", col, part, (1.05, 1.05), (1.05, 1.05), 0.84, offset=(0, 0, -0.56), mat=linen, slot="secondary",
          folds=[], noise_amp=0.004, cuts=4)
    for i in range(4):
        plate(f"F3_{tag}Arm_WrapBand{i}", col, part, (1.08, 1.08, 0.09), offset=(0, 0, -0.9 + i * 0.2), mat=linen, slot="secondary",
              rot=(0, (6 if i % 2 else -6) * s, 0))

# --- Wide canvas trousers tucked into mid-calf boots ----------------------------------------
for part in ("Left Leg", "Right Leg"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"F3_{tag}Leg_Trousers", col, part, (1.16, 1.16), (1.1, 1.1), 1.02, offset=(0, 0, 0.49), mat=canvas, slot="tertiary",
          folds=[("v", 0.024, 1.3, -0.51, 0.51), ("h", 0.02, 1.8, -0.51, -0.1)], cuts=8)
    cloth(f"F3_{tag}Leg_Bunch", col, part, (1.2, 1.2), (1.2, 1.2), 0.22, offset=(0, 0, -0.03), mat=canvas, slot="tertiary",
          folds=[("v", 0.03, 3.0, -0.11, 0.11)], cuts=4)
    cloth(f"F3_{tag}Leg_Boot", col, part, (1.12, 1.24), (1.13, 1.13), 0.88, offset=(0, -0.05, -0.55), mat=dark, slot="tertiary",
          folds=[("h", 0.014, 3.0, -0.4, 0.1)], cuts=6)
    plate(f"F3_{tag}Leg_Sole", col, part, (1.14, 1.3, 0.1), offset=(0, -0.06, -0.99), mat=dark, slot="tertiary")
print(len(col.objects), "pieces")
