
import bpy, math, random
exec(bpy.data.texts["clothing_lib2"].as_string())
clear_collection("F4_Exile")
col = collection("F4_Exile")
bpy.context.view_layer.layer_collection.children["F4_Exile"].exclude = False
for m in ("F4_Ash", "F4_Cold", "F4_Charcoal", "F4_Fur"):
    if bpy.data.materials.get(m): bpy.data.materials.remove(bpy.data.materials[m])
ash = fabric("F4_Ash", (116, 115, 112), "wool")        # tunic, sleeves
cold = fabric("F4_Cold", (88, 96, 104), "wool")        # cloak, trousers (cool grey-blue)
charcoal = fabric("F4_Charcoal", (50, 48, 48), "leather")
fur = fabric("F4_Fur", (152, 145, 133), "knit")        # light grey fur, same family

def shear(ob, k):
    for v in ob.data.vertices:
        v.co.x += k * v.co.z

def fur_ring(prefix, part, cx, cz, half_w, half_d, count, length, seed, tilt=18):
    """Ring of angular fur tufts pointing down and out around a rectangle (no round parts)."""
    rnd = random.Random(seed)
    perimeter = []
    for i in range(count):
        t = i / count
        # walk the rectangle edge: front, right, back, left
        side = int(t * 4); u = t * 4 - side
        if side == 0: x, y, nx, ny = -half_w + 2 * half_w * u, -half_d, 0, -1
        elif side == 1: x, y, nx, ny = half_w, -half_d + 2 * half_d * u, 1, 0
        elif side == 2: x, y, nx, ny = half_w - 2 * half_w * u, half_d, 0, 1
        else: x, y, nx, ny = -half_w, half_d - 2 * half_d * u, -1, 0
        perimeter.append((x, y, nx, ny))
    for i, (x, y, nx, ny) in enumerate(perimeter):
        l = length * rnd.uniform(0.75, 1.15)
        w = rnd.uniform(0.26, 0.34)
        ang = math.radians(tilt + rnd.uniform(-10, 10))
        # rotate the tuft so it hangs outward from its edge
        rot_z = math.degrees(math.atan2(nx, -ny))
        plate(f"{prefix}{i}", col, part, (w, 0.05, l), offset=(cx + x + nx * 0.03, y + ny * 0.03, cz - l * 0.4),
              mat=fur, slot="accent", rot=(math.degrees(ang) * (1 if ny == 0 else 1), 0, rot_z))

# --- Wrapped wool tunic with split hip flaps -------------------------------------------------
cloth("F4_Torso_Tunic", col, "Torso", (2.12, 1.12), (2.1, 1.1), 2.02, mat=ash, slot="primary",
      folds=[("d", 0.02, 1.0, -0.5, 0.8), ("v", 0.012, 1.5, -1.0, 1.0)], cuts=12)
flap = cloth("F4_Torso_Wrap", col, "Torso", (1.0, 0.06), (1.0, 0.06), 1.3, offset=(0.18, -0.59, 0.05), mat=ash, slot="primary",
             folds=[("v", 0.014, 1.6, -0.65, 0.65)], cuts=6)
shear(flap, -0.45)
plate("F4_Torso_WrapEdge", col, "Torso", (0.06, 0.07, 1.3), offset=(-0.32, -0.63, 0.05), mat=cold, slot="secondary")
shear(bpy.data.objects["F4_Torso_WrapEdge"], -0.45)
for name, y, rot in (("Front", -0.6, -5), ("Back", 0.6, 5)):
    for s in (-1, 1):
        cloth(f"F4_Torso_Flap{name}{'L' if s < 0 else 'R'}", col, "Torso", (0.98, 0.07), (0.98, 0.07), 0.32, offset=(s * 0.53, y, -1.13), mat=ash, slot="primary",
              folds=[("v", 0.015, 2.0, -0.16, 0.16)], cuts=4, rot=(rot, 0, 0))
# Two wide leather belts
for i, (z, r) in enumerate(((-0.62, 0), (-0.86, 5))):
    cloth(f"F4_Torso_Belt{i}", col, "Torso", (2.2, 1.2), (2.2, 1.2), 0.13, offset=(0, 0, z), mat=charcoal, slot="fixed",
          folds=[], noise_amp=0.003, cuts=4, rot=(0, r, 0))
    plate(f"F4_Torso_Buckle{i}", col, "Torso", (0.14, 0.05, 0.16), offset=(-0.35 + i * 0.7, -0.62, z + i * 0.03), mat=cold, slot="secondary", rot=(0, r, 0))

# --- Short cloak down the back to the hip (mobility rule: no back panel past the hip) ---------
cloth("F4_Torso_Cloak", col, "Torso", (2.5, 0.08), (2.3, 0.08), 2.35, offset=(0, 0.68, -0.175), mat=cold, slot="secondary",
      folds=[("v", 0.04, 1.3, -1.17, 1.17), ("h", 0.01, 0.8, -1.17, 0.0)], cuts=12, rot=(4, 0, 0))

# --- Fur collar over the shoulders: a flat base hidden under angular tufts -------------------
cloth("F4_Torso_FurBase", col, "Torso", (4.24, 1.42), (4.1, 1.3), 0.4, offset=(0, 0, 0.9), mat=fur, slot="accent",
      folds=[], noise_amp=0.01, cuts=6)
fur_ring("F4_Torso_Fur", "Torso", 0, 0.92, 2.1, 0.7, 60, 0.5, "collar")


# --- Sleeves and leather bracers ----------------------------------------------------------
for part in ("Left Arm", "Right Arm"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"F4_{tag}Arm_Sleeve", col, part, (1.1, 1.1), (1.1, 1.1), 1.4, offset=(0, 0, 0.32), mat=ash, slot="primary",
          folds=[("h", 0.02, 2.6, -0.7, 0.0)], cuts=8)
    cloth(f"F4_{tag}Arm_Bracer", col, part, (1.12, 1.12), (1.15, 1.15), 0.62, offset=(0, 0, -0.62), mat=charcoal, slot="fixed",
          folds=[], noise_amp=0.003, cuts=4)
    for i, z in enumerate((-0.45, -0.78)):
        plate(f"F4_{tag}Arm_BracerStrap{i}", col, part, (1.18, 1.18, 0.06), offset=(0, 0, z), mat=cold, slot="secondary")

# --- Fitted trousers, boots with a fur cuff --------------------------------------------------
for part in ("Left Leg", "Right Leg"):
    tag = "L" if part.startswith("Left") else "R"
    cloth(f"F4_{tag}Leg_Trousers", col, part, (1.08, 1.08), (1.08, 1.08), 1.0, offset=(0, 0, 0.5), mat=cold, slot="secondary",
          folds=[("h", 0.014, 2.4, -0.5, 0.0)], cuts=6)
    cloth(f"F4_{tag}Leg_Boot", col, part, (1.12, 1.24), (1.12, 1.12), 0.92, offset=(0, -0.05, -0.53), mat=charcoal, slot="fixed",
          folds=[("h", 0.012, 3.0, -0.4, 0.1)], cuts=6)
    plate(f"F4_{tag}Leg_Sole", col, part, (1.14, 1.3, 0.1), offset=(0, -0.06, -0.99), mat=charcoal, slot="fixed")
    fur_ring(f"F4_{tag}Leg_Fur", part, 0, 0.0, 0.58, 0.6, 18, 0.26, "boot" + tag, tilt=14)
print(len(col.objects), "pieces")
