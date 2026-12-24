"""Out of doors: Elarin's wood and its mother-tree, the snowy pass of the wolves, and the last road
under the Ash."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import *

start()


def leaves(mat, c, r, seed, squash=0.62):
    b = bm_for(mat)
    v = bmesh.ops.create_icosphere(b, subdivisions=2, radius=1.0)["verts"]
    for x in v:
        p = x.co.normalized()
        x.co = p * (1 + 0.32 * noise.noise(p * 2.2 + Vector((seed * 3.7, seed, 0))))
    put(b, v, Matrix.Translation(c) @ Matrix.Rotation(seed, 4, "Z") @ Matrix.Diagonal((r, r, r * squash, 1)))


def elf_tree(name, seed, h):
    new(name)
    r = random.Random(seed)
    lean = r.uniform(-1.5, 1.5)
    trunk = [(0, 0, -0.5), (0.15, 0.1, h * 0.25), (lean * 0.5, 0.3, h * 0.55), (lean, 0, h * 0.86)]
    tube("Bark", trunk, [1.25, 0.8, 0.62, 0.3], 7)
    for k in range(5):
        a = TAU * k / 5 + r.random()
        tube("Bark", [(0, 0, 1.6), (math.cos(a) * 1.3, math.sin(a) * 1.3, 0.6), (math.cos(a) * 3.0, math.sin(a) * 3.0, -0.2)], [0.6, 0.42, 0.12], 5)
    for k in range(6):
        a = TAU * k / 6 + r.uniform(-0.3, 0.3)
        z = h * (0.5 + 0.07 * k)
        d = r.uniform(3.6, 5.4)
        base = Vector((lean * 0.6, 0.1, z))
        tip = base + Vector((math.cos(a) * d, math.sin(a) * d, h * 0.13))
        tube("Bark", [base, base.lerp(tip, 0.5) + Vector((0, 0, -0.5)), tip], [0.34, 0.22, 0.08], 5)
        leaves("Leaf" if k % 2 else "Leaf2", tip + Vector((0, 0, 0.8)), r.uniform(2.9, 3.9), seed * 10 + k, 0.5)
    leaves("Leaf2", (lean, 0, h * 0.95), 4.2, seed * 10 + 9, 0.62)


elf_tree("ArvoreElfica1", 1, 26)
elf_tree("ArvoreElfica2", 4, 33)

new("ArvoreMae")  # the mother-tree's trunk and boughs: 58 tall; the crown is CopaMae, placed on the tips
r_ = random.Random(3)
for k in range(5):  # stems twisted together
    a0 = TAU * k / 5
    pts = []
    for i in range(9):
        t = i / 8
        a = a0 + t * 2.6
        rad = 5.2 * (1 - t) ** 1.3 + 1.6 + 1.2 * math.sin(t * math.pi)
        pts.append((math.cos(a) * rad, math.sin(a) * rad, t * 40 - 0.5))
    tube("Bark", pts, [3.6, 3.1, 2.8, 2.6, 2.4, 2.2, 2.0, 1.8, 1.5], 8)
for k in range(9):  # roots, arching out of the ground
    a = TAU * k / 9 + 0.2
    d = r_.uniform(14, 21)
    c, s = math.cos(a), math.sin(a)
    tube("Bark", [(c * 5, s * 5, 5), (c * 9, s * 9, 3.6 + 1.5 * (k % 3 == 0)), (c * d * 0.75, s * d * 0.75, 1.4), (c * d, s * d, -0.6)], [2.4, 1.7, 1.2, 0.4], 7)
MAE_TIPS = []
for k in range(10):
    a = TAU * k / 10 + 0.15
    d = 13 + 4 * (k % 2)
    z = 47 + 4 * ((k * 3) % 4) / 3
    c, s = math.cos(a), math.sin(a)
    tube("Bark", [(c * 1.5, s * 1.5, 34 + k % 3), (c * d * 0.5, s * d * 0.5, 41), (c * d, s * d, z)], [1.7, 1.1, 0.35], 6)
# an old door of roots at its foot, and the elves' lights in the bark
for k, z in enumerate((9, 13, 18, 24)):
    a = -math.pi / 2 + (k - 1.5) * 0.35
    ball("Glow", (math.cos(a) * (7.4 - k * 0.7), math.sin(a) * (7.4 - k * 0.7), z), 0.45)

new("CopaMae")
leaves("Leaf", (0, 0, 0), 9, 5, 0.55)
leaves("Leaf2", (3.4, -2.6, 2.4), 6, 8, 0.6)
leaves("Leaf", (-4.0, 2.2, 1.8), 5.6, 12, 0.6)
for i in range(7):  # hanging strands
    a = rng.uniform(0, TAU)
    d = rng.uniform(4, 7.5)
    L = rng.uniform(3, 7)
    tube("Leaf2", [(math.cos(a) * d, math.sin(a) * d, -2), (math.cos(a) * d * 1.04, math.sin(a) * d * 1.04, -2 - L)], [0.35, 0.05], 4)

new("RaizArco")  # two hexes along X: a root arching out of the ground, flowers under it
tube("Bark", [(-4.6, 0.3, -0.6), (-3.2, 0, 1.6), (-0.8, -0.2, 2.9), (1.8, 0.1, 2.4), (3.6, 0.4, 0.9), (4.8, 0.2, -0.6)], [0.7, 0.85, 0.9, 0.8, 0.62, 0.4], 7)
tube("Bark", [(-2.4, 0.2, 2.2), (-1.4, 1.6, 1.4), (-0.6, 2.6, -0.4)], [0.5, 0.36, 0.15], 6)
for x, y in ((-1.6, -1.2), (0.4, -1.4), (2.4, -1.0), (1.2, 1.3)):
    for k in range(4):
        a = TAU * k / 4 + x
        tube("Leaf", [(x, y, 0), (x + math.cos(a) * 0.6, y + math.sin(a) * 0.6, 0.7), (x + math.cos(a) * 1.1, y + math.sin(a) * 1.1, 0.4)], [0.12, 0.16, 0.02], 4)
box("Moss", (-0.8, -0.15, 3.65), (2.6, 1.0, 0.3), rot=(0, -0.05, 0.05))

new("PedraElfa")  # one hex: a standing stone with a rune of light
rock("Stone", (0, 0, -0.2), (3.0, 2.0, 1.2), seed=2, cap="Moss")
box("Stone", (0, 0.1, 1.9), (1.7, 0.9, 3.4), rot=(0.05, 0.06, 0), taper=0.7)
ring("Glow", (0, -0.42, 2.4), 0.42, 0.06, sides=14, rot=(math.pi / 2, 0, 0), minor=4)
box("Glow", (0, -0.42, 1.9), (0.1, 0.1, 1.7))

new("LanternaElfa")  # a bent sapling with a drop of light, 7 tall
tube("Bark", [(0, 0, -0.2), (-0.3, 0, 3), (0.1, 0, 5.8), (1.4, 0, 6.8), (2.3, 0, 6.2)], [0.26, 0.2, 0.16, 0.12, 0.06], 6)
cyl("Bark", (2.3, 0, 6.2), (2.3, 0, 5.6), 0.04, 4)
lathe("Glow", [(0, 5.7), (0.22, 5.4), (0.4, 4.9), (0.3, 4.5), (0, 4.3)], 8, c=(2.3, 0, 0))

new("Samambaia")
for k in range(8):
    a = TAU * k / 8
    L = 1.6 + 0.5 * (k % 2)
    c, s = math.cos(a), math.sin(a)
    with at((0, 0, 0), (0, 0, a)):
        for i in range(4):
            t = i / 4
            box("Leaf" if k % 2 else "Moss", (0.3 + t * L, 0, 0.3 + 1.1 * math.sin(t * 2.4)), (0.55, 0.8 * (1 - t * 0.7), 0.07), rot=(0, 0.9 * t - 0.9 + t, 0))

new("FloresElfas")
for i in range(9):
    a, d = rng.uniform(0, TAU), rng.uniform(0, 1.5)
    x, y, h = math.cos(a) * d, math.sin(a) * d, rng.uniform(0.6, 1.3)
    cyl("Leaf", (x, y, 0), (x, y, h), 0.05, 4)
    lathe("Flower", [(0, 0), (0.14, 0.1), (0.3, 0.36), (0, 0.24)], 6, c=(x, y, h - 0.05))

# ------------------------------------------------------------------ the snowy pass


def pine(name, h, seed):
    new(name)
    cyl("BarkDark", (0, 0, -0.4), (0, 0, h * 0.4), h * 0.028, 6)
    n = 5
    r = random.Random(seed)
    for i in range(n):
        z = h * (0.16 + 0.155 * i)
        rad = h * 0.21 * (1 - i / (n + 0.6))
        hh = h * 0.27
        turn = r.random()
        with at((r.uniform(-0.15, 0.15), r.uniform(-0.15, 0.15), z), (0, 0, turn)):
            lathe("Pine", [(0, hh), (rad * 0.55, hh * 0.36), (rad, 0), (rad * 0.4, hh * 0.1), (0, hh * 0.12)], 8)
            lathe("Snow", [(0, hh * 1.05), (rad * 0.6, hh * 0.39), (rad * 0.86, hh * 0.19), (rad * 0.5, hh * 0.36), (0, hh * 0.6)], 8)


pine("PinheiroNeve1", 20, 1)
pine("PinheiroNeve2", 30, 2)
pine("PinheiroNeve3", 13, 3)

new("RochaNeve")  # one hex
rock("Rock", (0, 0, 0), (3.8, 3.4, 2.7), seed=31, rough=0.3, cap="Snow")
new("RochaNeveBaixa")
rock("Rock", (0, 0, 0), (3.2, 3.4, 1.7), seed=33, rough=0.3, cap="Snow")
rock("Rock", (1.6, -1.0, 0), (1.5, 1.3, 1.0), seed=34, cap="Snow")
new("PenhascoNeve")  # 22 wide, 20 tall
rock("Rock", (0, 0, -1), (22, 13, 20), seed=41, rough=0.36, cap="Snow")
new("PenhascoNeve2")
rock("Rock", (0, 0, -1), (16, 13, 30), seed=44, rough=0.36, cap="Snow")
new("MonteNeve")
rock("Snow", (0, 0, -0.3), (9, 6.5, 1.5), seed=36, rough=0.15)
new("PicoNeve")  # a far mountain, 90 tall
lathe("Rock", [(0, 90), (9, 72), (20, 50), (36, 26), (62, 0)], 9)
lathe("Snow", [(0, 91.5), (9.4, 72.4), (20.4, 50.4), (14, 53), (0, 60)], 9)

new("Marco")  # a cairn on the trail with a dwarf's rune stone: one hex
for i, (w, z) in enumerate(((3.0, 0), (2.4, 0.8), (1.7, 1.5), (1.1, 2.1))):
    rock("Rock", (0.1 * i, 0, z - 0.05), (w, w * 0.9, 1.0), seed=50 + i, sub=1, rot=i)
rock("Snow", (0.35, 0, 2.95), (1.0, 0.9, 0.35), seed=55, sub=1)
box("RuneOff", (0, -1.32, 0.5), (0.14, 0.1, 0.7))
box("RuneOff", (0.18, -1.32, 0.6), (0.4, 0.1, 0.12), rot=(0, 0.7, 0))

new("Carcaca")  # what the wolves were at: a mountain goat, half under the snow. two hexes along X
tube("Bone", [(-2.6, 0, 0.35), (0, 0, 0.75), (2.4, 0, 0.5)], [0.18, 0.24, 0.14], 5)
for i in range(6):
    x = -1.6 + i * 0.55
    for s in (-1, 1):
        tube("Bone", [(x, 0, 0.75), (x + 0.1, s * 0.75, 1.15), (x + 0.1, s * 1.05, 0.5), (x, s * 0.8, 0)], [0.1, 0.09, 0.08, 0.03], 4)
with at((3.0, 0.2, 0.05), rot=(0, 0, 0.4)):
    box("Bone", (0, 0, 0.4), (1.0, 0.6, 0.6), taper=0.8)
    box("Bone", (0.7, 0, 0.3), (0.7, 0.4, 0.4))
    for s in (-1, 1):
        tube("BarkDark", [(-0.3, s * 0.2, 0.7), (-0.7, s * 0.5, 1.4), (-1.3, s * 0.7, 1.2), (-1.4, s * 0.75, 0.7)], [0.16, 0.13, 0.09, 0.02], 5)
rock("Red", (-0.6, 0.1, -0.12), (3.6, 2.6, 0.3), seed=9, rough=0.2)
rock("Snow", (-2.6, 0.6, -0.2), (3.0, 2.6, 0.9), seed=8, rough=0.15)

# ------------------------------------------------------------------ the last road
new("CarrocaQuebrada")  # two hexes along X: a wagon on its side of a broken axle
with at((0, 0, 0.9), rot=(math.radians(-16), math.radians(7), 0)):
    box("Plank", (0, 0, 0.7), (6.4, 3.0, 0.3))
    for y in (-1.5, 1.5):
        for k in range(2):
            box("Plank", (0, y, 1.15 + k * 0.62), (6.4, 0.18, 0.5))
        for x in (-2.9, 0, 2.9):
            box("Timber", (x, y * 1.06, 1.4), (0.28, 0.2, 1.7))
    box("Timber", (0, 0, 0.35), (7.6, 0.4, 0.4))
    for i, x in enumerate((-1.8, 0.4)):
        lathe("Leather", [(0, 0), (0.7, 0.1), (0.8, 0.8), (0.5, 1.4), (0, 1.6)][::-1], 8, c=(x, 0.3 - i * 0.6, 0.85))


def wheel(c, rot):
    with at(c, rot):
        ring("Timber", (0, 0, 0), 1.35, 0.17, sides=14, minor=4)
        for k in range(4):
            box("Plank", (0, 0, 0), (2.6, 0.16, 0.16), rot=(0, 0, math.pi * k / 4))
        cyl("Iron", (0, 0, -0.25), (0, 0, 0.25), 0.28, 7)


wheel((-2.2, 1.95, 1.4), (math.pi / 2 - 0.25, 0, 0))
wheel((2.2, 1.95, 1.3), (math.pi / 2 - 0.25, 0, 0))
wheel((3.3, -2.3, 0.22), (0.08, 0, 0))
rock("Ash", (-1.0, -1.7, -0.1), (5.0, 2.0, 0.8), seed=6, rough=0.2)

new("Duna")  # drifted ash
rock("Ash", (0, 0, -0.4), (13, 8, 1.9), seed=61, rough=0.14)

new("PlacaEstrada")  # a signpost, its arms broken, buried to the knee
cyl("Timber", (0, 0, -0.5), (0.3, 0, 5.2), 0.2, 6)
for z, s, t in ((4.5, 1, 0.1), (3.6, -1, -0.16)):
    with at((0.22, -0.2, z), rot=(0, t, 0)):
        plate("Plank", [(s * -0.4, -0.35), (s * 1.9, -0.35), (s * 2.5, 0), (s * 1.9, 0.35), (s * -0.4, 0.35)][::s], 0, 0.14)
rock("Ash", (0.2, 0, -0.2), (3.0, 2.6, 1.0), seed=7, rough=0.2)

finish("Mata", cols=6)
