"""The wolves of the pass (Chapter 1's road to Khaz-Dorun): lean with hunger, the Ash in their fur.

    blender -b --python lobo.py     export/Lobo.glb, out/Lobo.png

One mesh per moving part and material, all in the standing wolf's space (feet at z = 0, facing -Y):
Corpo, Cabeca, Boca, Cauda, FE/FD (front legs, left/right) and TE/TD (hind), each leg's lower half
with a 2. server/Enemies.BuildBeast joins them at the points in its JOINTS; client/BeastAnims moves them.
"""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "scenes"))
import kit
from kit import *

HERE = kit.HERE = Path(__file__).resolve().parent  # (kit has its own)
COLORS.update({"Fur": (98, 92, 88), "FurDark": (62, 58, 58), "FurAsh": (164, 161, 156), "FurPale": (142, 134, 124),
               "Nose": (24, 22, 24), "Tooth": (236, 228, 206), "Gum": (112, 40, 42)})
start()


def tuft(mat, a, b_, w, flat=0.45):
    """a lock of fur: a flat spike from a to b"""
    a, b_ = Vector(a), Vector(b_)
    m = a.lerp(b_, 0.4)
    tube(mat, [a, m, b_], [w * 0.75, w, 0.02], 5, flat)


new("Corpo")
tube("Fur", [(0, 2.15, 2.5), (0, 1.75, 2.72), (0, 0.9, 2.66), (0, 0.1, 2.52), (0, -0.8, 2.5), (0, -1.5, 2.7), (0, -1.95, 3.0)],
     [0.34, 0.6, 0.56, 0.62, 0.86, 0.84, 0.6], 8, 1.12)
for i in range(4):  # ribs under the skin
    for s in (-1, 1):
        y = -0.35 + i * 0.36
        tube("FurDark", [(s * 0.5, y, 2.95), (s * 0.71 - s * i * 0.03, y + 0.06, 2.55), (s * 0.5, y + 0.14, 2.12)], [0.03, 0.055, 0.03], 4)
for i in range(11):  # the ridge along the back, ashen
    y = 1.9 - i * 0.36
    z = 3.2 + 0.16 * math.sin(i * 0.6) + (0.32 if i > 6 else 0)
    tuft("FurAsh", (0, y, z - 0.12), (0, y + 0.62, z + 0.2 + (0.16 if i > 6 else 0)), 0.24, 0.8)
    if i % 2:
        for s in (-1, 1):
            tuft("FurAsh", (s * 0.34, y, z - 0.24), (s * 0.46, y + 0.62, z - 0.12), 0.2)
for ring_, (y, z, r, n, L) in enumerate(((-1.35, 2.75, 0.84, 9, 0.85), (-1.75, 2.95, 0.72, 8, 0.8))):  # the ruff
    for k in range(n):
        a = TAU * (k + 0.5 * ring_) / n
        c, s = math.cos(a), math.sin(a)
        tuft("FurPale" if s < -0.2 else ("FurDark" if s > 0.6 else "Fur"), (c * r * 0.85, y, z + s * r * 0.95), (c * r * 1.2, y + L, z + s * r * 1.22), 0.3)
for s in (-1, 1):
    tuft("Fur", (s * 0.4, -0.2, 1.95), (s * 0.3, 0.7, 1.7), 0.25)

new("Cabeca")  # turns at (0, -1.75, 3.05)
tube("Fur", [(0, -1.55, 2.9), (0, -2.1, 3.3), (0, -2.65, 3.6)], [0.62, 0.55, 0.48], 7, 1.05)
box("Fur", (0, -2.85, 3.68), (1.02, 0.95, 0.84), taper=0.78, taper_y=0.85)
with at((0, -3.2, 3.52), rot=(math.radians(96), 0, 0)):
    box("Fur", (0, 0, 0.42), (0.66, 0.52, 1.05), taper=0.62, taper_y=0.72)
box("FurDark", (0, -3.55, 3.76), (0.34, 1.0, 0.12), rot=(0.13, 0, 0))
box("Nose", (0, -4.2, 3.66), (0.27, 0.16, 0.2))
box("Gum", (0, -3.62, 3.25), (0.4, 0.85, 0.06))
for s in (-1, 1):
    with at((s * 0.36, -2.72, 4.02), rot=(-0.12, s * 0.22, 0)):  # ears
        prism("FurDark", [(-0.2, 0.09), (-0.2, -0.05), (0.2, -0.05), (0.2, 0.09)], -0.06, 0.66, top=0.12)
        prism("Gum", [(-0.11, -0.03), (-0.11, -0.075), (0.11, -0.075), (0.11, -0.03)], 0.0, 0.46, top=0.12)
    box("Eye", (s * 0.31, -3.31, 3.82), (0.2, 0.06, 0.1), rot=(0, s * -0.4, s * 0.35))
    box("FurDark", (s * 0.31, -3.28, 3.94), (0.36, 0.18, 0.09), rot=(0, s * -0.42, s * 0.3))
    tuft("FurPale", (s * 0.44, -2.95, 3.5), (s * 0.72, -2.35, 3.35), 0.24)
    tuft("Fur", (s * 0.42, -2.75, 3.75), (s * 0.68, -2.15, 3.72), 0.22)
    cyl("Tooth", (s * 0.17, -4.02, 3.34), (s * 0.17, -4.05, 3.06), 0.055, 4, 0.01)
    for i in range(3):
        cyl("Tooth", (s * (0.2 + i * 0.02), -3.82 + i * 0.2, 3.3), (s * (0.2 + i * 0.02), -3.82 + i * 0.2, 3.16), 0.045, 4, 0.01)

new("Boca")  # the jaw, opens at (0, -3.0, 3.3)
box("FurPale", (0, -3.42, 3.12), (0.46, 1.0, 0.17), rot=(0.04, 0, 0), taper=0.85)
box("Gum", (0, -3.42, 3.215), (0.3, 0.8, 0.05))
for s in (-1, 1):
    cyl("Tooth", (s * 0.13, -3.86, 3.2), (s * 0.13, -3.87, 3.4), 0.045, 4, 0.01)

new("Cauda")  # from (0, 2.1, 2.7), low
tube("Fur", [(0, 2.0, 2.68), (0, 2.6, 2.4), (0, 3.15, 1.8), (0, 3.45, 1.1)], [0.17, 0.34, 0.36, 0.04], 6)
tuft("FurAsh", (0, 2.3, 2.75), (0, 3.2, 2.15), 0.22)
tuft("FurDark", (0, 3.1, 1.7), (0, 3.6, 0.85), 0.24)

for side, s in (("E", -1), ("D", 1)):
    new("F" + side)  # shoulder (0.55, -1.25, 2.6), then the wrist (0.6, -1.1, 1.25)
    tube("Fur", [(s * 0.5, -1.25, 2.75), (s * 0.62, -1.2, 2.2), (s * 0.6, -1.05, 1.6), (s * 0.6, -1.1, 1.2)], [0.36, 0.38, 0.25, 0.19], 6)
    tuft("FurPale", (s * 0.6, -0.9, 1.9), (s * 0.6, -0.55, 1.35), 0.16)
    new("F" + side + "2")
    tube("FurPale", [(s * 0.6, -1.1, 1.3), (s * 0.6, -1.15, 0.6), (s * 0.6, -1.2, 0.2)], [0.19, 0.15, 0.17], 6)
    box("FurDark", (s * 0.6, -1.34, 0.14), (0.42, 0.6, 0.28), taper=0.8)
    for k in (-1, 0, 1):
        cyl("Nose", (s * 0.6 + k * 0.12, -1.6, 0.12), (s * 0.6 + k * 0.13, -1.76, 0.02), 0.045, 4, 0.01)
    new("T" + side)  # hip (0.5, 1.55, 2.6), then the hock (0.6, 2.1, 1.15)
    tube("Fur", [(s * 0.42, 1.55, 2.85), (s * 0.58, 1.35, 2.2), (s * 0.6, 1.55, 1.65), (s * 0.6, 2.1, 1.12)], [0.42, 0.5, 0.31, 0.17], 6)
    tuft("Fur", (s * 0.6, 1.75, 2.2), (s * 0.6, 2.35, 1.75), 0.2)
    new("T" + side + "2")
    tube("FurPale", [(s * 0.6, 2.12, 1.2), (s * 0.6, 1.95, 0.6), (s * 0.6, 1.85, 0.2)], [0.17, 0.14, 0.16], 6)
    box("FurDark", (s * 0.6, 1.7, 0.14), (0.4, 0.58, 0.28), taper=0.8)
    for k in (-1, 0, 1):
        cyl("Nose", (s * 0.6 + k * 0.12, 1.45, 0.12), (s * 0.6 + k * 0.13, 1.29, 0.02), 0.045, 4, 0.01)

if "--whole" in sys.argv:  # a picture of the wolf put together, instead of its parts
    for key in list(meshes):
        p, m = key.split("__")
        meshes["Lobo_" + p + "__" + m] = meshes.pop(key)
    b2 = {}
    for key, b in meshes.items():
        m = "Lobo__" + key.split("__")[1]
        if m in b2:
            me = bpy.data.meshes.new("t")
            b.to_mesh(me)
            b2[m].from_mesh(me)
        else:
            b2[m] = b
    meshes.clear()
    meshes.update(b2)
    HERE_EXPORT = "LoboInteiro"
    finish(HERE_EXPORT, cols=1)
    (HERE / "export" / "LoboInteiro.glb").unlink()
else:
    finish("Lobo", cols=6, pictures=False)
