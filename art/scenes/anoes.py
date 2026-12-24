"""Khaz-Dorun, the dwarves' city inside the mountain, its Old Forge, and the old copper mine."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import *

start()


def runes(mat, x0, x1, y, z, h=0.7, step=0.95, seed=1):
    """a row of angular dwarf runes facing -Y"""
    r = random.Random(seed)
    n = int((x1 - x0) / step)
    for i in range(n):
        x = x0 + (i + 0.5) * (x1 - x0) / n
        box(mat, (x, y, z), (0.12, 0.08, h))
        for _ in range(2):
            s = r.choice((-1, 1))
            box(mat, (x + s * 0.17, y, z + r.uniform(-0.3, 0.3) * h), (0.42, 0.08, 0.12), rot=(0, s * r.choice((0.7, -0.7)), 0))


# ------------------------------------------------------------------ the city
def house(kind):
    """a front carved in the cavern's wall, about 13 wide; its back at y = +2.5"""
    W, H = 13, 13 if kind == 1 else (17 if kind == 2 else 11)
    bevel_box("Stone", (0, 0.5, H / 2), (W, 5, H), 0.8)
    bevel_box("Dark", (0, 0.4, 0.5), (W + 1, 5.6, 1.0), 0.8)
    bevel_box("Dark", (0, 0.3, H + 0.4), (W + 1.2, 6, 0.9), 0.9)
    box("Stone", (0, 0.5, H + 1.4), (W * 0.7, 4.4, 1.2), taper=0.75, taper_y=1)
    for s in (-1, 1):
        box("Dark", (s * (W / 2 - 0.7), -2.2, H / 2), (1.3, 0.8, H - 1))
    # the door: a heavy trapezoid frame
    dx = 0 if kind != 3 else -2.6
    box("Hole", (dx, -1.95, 3.3), (3.0, 0.3, 5.0))
    for i in range(4):
        box("Timber", (dx - 1.1 + i * 0.74, -2.1, 3.2), (0.7, 0.2, 4.8))
    for z in (1.8, 4.4):
        box("Iron", (dx, -2.24, z), (3.0, 0.12, 0.35))
    for s in (-1, 1):
        box("Pale", (dx + s * 2.0, -2.2, 3.2), (0.9, 0.9, 5.4), rot=(0, s * -0.1, 0))
    box("Pale", (dx, -2.3, 6.3), (5.0, 1.1, 1.0), taper=0.8, taper_y=1)
    runes("RuneOff", dx - 1.6, dx + 1.6, -2.9, 6.3, 0.5, 0.8, seed=kind)
    box("Dark", (dx, -3.0, 0.35), (4.4, 1.8, 0.7))

    def win(x, z, w=1.7, h=1.9):
        box("Window", (x, -2.02, z), (w, 0.12, h))
        box("Dark", (x, -2.12, z), (0.16, 0.2, h))
        box("Dark", (x, -2.12, z), (w, 0.2, 0.16))
        box("Pale", (x, -2.15, z + h / 2 + 0.25), (w + 0.9, 0.5, 0.5), taper=0.8, taper_y=1)
        box("Pale", (x, -2.2, z - h / 2 - 0.2), (w + 0.7, 0.7, 0.35))
        for s in (-1, 1):
            box("Pale", (x + s * (w / 2 + 0.2), -2.1, z), (0.35, 0.4, h))
    if kind == 3:
        win(2.7, 3.4, 2.6, 2.0)
        # a sign: a mug
        box("Iron", (2.6, -3.0, 7.6), (0.14, 2.2, 0.14))
        cyl("Plank", (2.6, -3.4, 6.1), (2.6, -3.4, 7.2), 0.55, 8)
        cyl("Wax", (2.6, -3.4, 7.2), (2.6, -3.4, 7.4), 0.6, 8)
        for x in (-4.6, 0.6):
            win(x, 8.7, 1.5, 1.6)
    else:
        for x in (-4.0, 4.0):
            win(x, 3.6)
        # the balcony
        box("Dark", (0, -3.4, 7.9), (W - 1.4, 2.8, 0.6))
        for x in (-4.4, 0, 4.4):
            box("Stone", (x, -2.9, 7.2), (0.9, 1.6, 1.0), taper=1.4)
        for i in range(8):
            box("Stone", (-5.2 + i * 1.486, -4.55, 8.75), (0.55, 0.45, 1.2))
        box("Pale", (0, -4.55, 9.5), (W - 1.2, 0.7, 0.35))
        for x in (-3.4, 0, 3.4):
            win(x, 10.7, 1.6, 2.2)
    if kind == 2:
        for x in (-3.4, 3.4):
            win(x, 14.9, 1.5, 1.7)
        plate("Red", [(-1.1, 0), (1.1, 0), (1.1, -4.6), (0, -5.6), (-1.1, -4.6)][::-1], -2.35, 0.1, 16.4)
        with at((0, -2.45, 14.0)):
            hammer_sign("Brass", 0.8)
    box("Dark", (W / 2 - 2.6, 1.4, H + 2.4), (1.7, 1.7, 3.2))
    box("Dark", (W / 2 - 2.6, 1.4, H + 4.0), (2.1, 2.1, 0.5))


def hammer_sign(mat, s=1.0):
    """the hold's sign: a hammer over an anvil"""
    with at(scale=s):
        box(mat, (0, 0, 0.75), (1.5, 0.14, 0.6))
        box(mat, (0, 0, 0.05), (0.26, 0.14, 1.0))
        plate(mat, [(-1.1, -0.45), (0.9, -0.45), (0.5, -0.8), (0.35, -1.15), (0.7, -1.4), (-0.7, -1.4), (-0.35, -1.15), (-0.5, -0.8)][::-1], 0, 0.14)


for k in (1, 2, 3):
    new(f"CasaAna{k}")
    house(k)

new("ColunaAna")  # holds the cavern up: 6 thick, 46 tall
prism("Dark", [(math.cos(TAU * (i + .5) / 8) * 5, math.sin(TAU * (i + .5) / 8) * 5) for i in range(8)], 0, 1.4)
prism("Dark", [(math.cos(TAU * (i + .5) / 8) * 4.4, math.sin(TAU * (i + .5) / 8) * 4.4) for i in range(8)], 1.4, 2.6)
prism("Stone", [(math.cos(TAU * (i + .5) / 8) * 3.3, math.sin(TAU * (i + .5) / 8) * 3.3) for i in range(8)], 2.6, 38, top=0.92)
for z in (9, 24):
    prism("Pale", [(math.cos(TAU * (i + .5) / 8) * 3.75, math.sin(TAU * (i + .5) / 8) * 3.75) for i in range(8)], z, z + 2.0)
for k in range(8):
    with at((0, 0, 0), (0, 0, TAU * k / 8)):
        runes("RuneOff", -1.1, 1.1, -3.5, 10, 0.95, 1.05, seed=k)
        box("Dark", (0, -3.1, 17), (0.8, 0.5, 11))
prism("Pale", [(math.cos(TAU * (i + .5) / 8) * 3.6, math.sin(TAU * (i + .5) / 8) * 3.6) for i in range(8)], 38, 40, top=1.35)
prism("Dark", [(math.cos(TAU * (i + .5) / 8) * 5.0, math.sin(TAU * (i + .5) / 8) * 5.0) for i in range(8)], 40, 42, top=1.25)
box("Dark", (0, 0, 44), (13, 13, 4))

new("PonteAna")  # along Y, 36 long, 8 wide: the way at z = 0
box("Stone", (0, 0, -0.6), (8, 36, 1.2))
for s in (-1, 1):
    box("Dark", (s * 3.7, 0, 0.4), (0.8, 36, 0.9))
    for i in range(7):
        box("Stone", (s * 3.7, -16.5 + i * 5.5, 1.3), (1.1, 1.1, 2.6), taper=0.85)
        box("Pale", (s * 3.7, -16.5 + i * 5.5, 2.75), (1.4, 1.4, 0.4))
    box("Pale", (s * 3.7, 0, 1.6), (0.45, 36, 0.35))
for i in range(12):
    a = math.pi * (i + 0.5) / 12
    box("Dark", (0, math.cos(a) * 15.5, -11 + math.sin(a) * 9.2), (7, 4.6, 1.6), rot=(math.atan2(math.cos(a) * 9.2, -math.sin(a) * 15.5), 0, 0))
for y in (-16.5, 16.5):
    box("Stone", (0, y, -9), (7.4, 3.4, 17))

new("EscadaAna")  # 8 wide, climbs 8 over 14 (toward +Y)
for i in range(10):
    box("Stone", (0, 0.7 + i * 1.4, 0.4 + i * 0.4), (8, 1.42, 0.8 + i * 0.8))
for s in (-1, 1):
    for i in range(5):
        box("Dark", (s * 4.4, 1.4 + i * 2.8, 1.2 + i * 0.8), (1.0, 2.84, 2.4 + i * 1.6))
    box("Pale", (s * 4.4, -0.4, 1.7), (1.5, 1.5, 3.4))
    box("Pale", (s * 4.4, -0.4, 3.6), (1.1, 1.1, 0.5), taper=0.4)

new("EstatuaAna")  # a founder: 19 tall, hands on the hammer planted before him
box("Dark", (0, 0, 1), (8, 7, 2))
box("Pale", (0, 0, 2.5), (7, 6, 1))
runes("RuneOff", -2.8, 2.8, -3.55, 1.0, 0.8, 1.0, seed=9)
for s in (-1, 1):
    box("Stone", (s * 1.35, 0, 4.8), (2.0, 2.6, 3.8), taper=0.9)
    box("Dark", (s * 1.35, -0.5, 3.5), (2.3, 3.4, 1.0))
box("Stone", (0, 0, 9.0), (6.0, 3.6, 5.4), taper=1.12)
box("Dark", (0, -0.1, 7.1), (6.0, 3.9, 0.9))
box("Brass", (0, -2.1, 7.1), (1.5, 0.3, 1.1))
for s in (-1, 1):
    ball("Dark", (s * 3.6, 0, 11.2), 1.55, 1, (1, 1.05, 0.9))
    tube("Stone", [(s * 3.7, 0, 11), (s * 3.9, -0.9, 9), (s * 0.7, -3.0, 9.2)], [1.1, 1.05, 0.95], 6)
box("Stone", (0, -0.2, 13.4), (3.2, 3.0, 2.9))
box("Dark", (0, -0.1, 15.0), (3.7, 3.5, 0.8))
box("Dark", (0, -0.1, 16.1), (3.3, 3.1, 1.6), taper=0.45)
box("Stone", (0, -1.8, 13.5), (0.8, 0.8, 1.1))
for x in (-0.8, 0.8):
    box("Hole", (x, -1.7, 14.0), (0.7, 0.1, 0.3))
plate("Pale", [(-1.7, 13.2), (-0.5, 12.9), (0.5, 12.9), (1.7, 13.2), (1.8, 11.2), (1.0, 9.6), (0, 8.4), (-1.0, 9.6), (-1.8, 11.2)][::-1], -2.1, 0.9)
for x in (-0.7, 0.7):
    box("Dark", (x, -2.6, 10.6), (0.5, 0.2, 2.6), rot=(0, x * 0.2, 0))
cyl("Timber", (0, -3.1, 3.0), (0, -3.1, 9.8), 0.34, 6)
box("Dark", (0, -3.1, 3.9), (4.4, 2.0, 1.9))

# ------------------------------------------------------------------ the forges
new("ForjaAna")  # a working hearth, 6 wide: coals under a hood
bevel_box("Stone", (0, 0, 1.4), (6.0, 4.4, 2.8), 0.4)
box("Dark", (0, 0, 2.95), (6.5, 4.9, 0.4))
box("Coal", (0, 0, 3.15), (4.2, 2.9, 0.2))
for i in range(16):
    x, y = rng.uniform(-1.8, 1.8), rng.uniform(-1.1, 1.1)
    box("Ember" if i % 2 else "Coal", (x, y, 3.32), (0.6, 0.5, 0.34), rot=(rng.random(), rng.random(), rng.random()))
box("Hole", (0, -2.22, 1.3), (2.2, 0.1, 1.3))
for s in (-1, 1):
    box("Stone", (s * 2.7, 1.6, 4.6), (0.7, 0.9, 3.2))
box("Iron", (0, 0.4, 6.8), (6.0, 4.0, 1.8), taper=0.45)
box("Stone", (0, 0.4, 10.5), (2.3, 1.6, 6.0))
box("Dark", (0, 0.4, 13.5), (2.8, 2.1, 0.5))
with at((-4.4, 0.4, 2.2)):  # the bellows
    box("Timber", (0, 0, -0.9), (0.6, 1.8, 2.6))
    box("Leather", (0, 0, 0.8), (2.2, 1.7, 0.9), taper=0.9)
    box("Plank", (0, 0, 1.32), (2.5, 1.9, 0.18), rot=(0, 0.12, 0))
    box("Plank", (0, 0, 0.3), (2.5, 1.9, 0.18))
    cyl("Iron", (1.1, 0, 0.75), (1.9, 0, 0.85), 0.18, 6)

new("Bigorna")
cyl("Timber", (0, 0, 0), (0, 0, 1.4), 0.95, 9, 0.85)
ring("Iron", (0, 0, 0.9), 0.92, 0.07, sides=12, minor=4)
box("Iron", (0, 0, 1.6), (1.5, 0.9, 0.4), taper=0.7)
box("Iron", (0, 0, 1.95), (0.9, 0.6, 0.5))
box("Steel", (0, 0, 2.4), (2.2, 0.95, 0.5))
cyl("Steel", (1.1, 0, 2.42), (2.1, 0, 2.5), 0.38, 7, 0.06)
with at((-0.3, -0.1, 2.75), rot=(0, 0, 0.5)):
    box("Iron", (0, 0, 0.08), (0.5, 0.95, 0.42))
    cyl("Plank", (0, 0, 0.08), (1.7, 0, 0.06), 0.08, 5)

new("Tina")  # the quenching trough
box("Timber", (0, 0, 0.25), (4.2, 1.5, 0.5))
for y in (-0.9, 0.9):
    box("Plank", (0, y, 1.1), (4.6, 0.25, 1.6))
for x in (-2.2, 2.2):
    box("Plank", (x, 0, 1.1), (0.25, 1.7, 1.6))
for x in (-1.5, 1.5):
    box("Iron", (x, 0, 1.1), (0.25, 2.2, 1.7))
box("RuneOff", (0, 0, 1.55), (4.2, 1.6, 0.1))
cyl("Timber", (0.8, 0.3, 1.2), (1.7, -0.7, 3.2), 0.08, 5)

new("SuporteArmas")  # a rack: two axes, a hammer, shields
for x in (-2.6, 2.6):
    box("Timber", (x, 0, 2.2), (0.35, 0.5, 4.4))
    box("Timber", (x, 0, 0.15), (0.5, 1.8, 0.3))
for z in (1.4, 3.6):
    box("Timber", (0, 0.1, z), (5.4, 0.3, 0.3))
for x in (-1.8, -0.5):
    cyl("Plank", (x, -0.25, 0.4), (x, -0.25, 4.6), 0.1, 5)
    plate("Steel", [(0.1, 4.4), (0.95, 4.9), (1.1, 4.1), (0.95, 3.3), (0.1, 3.8)][::-1] if x < -1 else [(-0.1, 4.4), (-0.1, 3.8), (-0.95, 3.3), (-1.1, 4.1), (-0.95, 4.9)][::-1], -0.25, 0.16) if False else None
    with at((x, -0.25, 4.1)):
        for s in (-1, 1):
            plate("Steel", [(s * 0.1, 0.3), (s * 0.62, 0.7), (s * 0.72, 0), (s * 0.62, -0.7), (s * 0.1, -0.3)][::-s], 0, 0.14)
cyl("Plank", (0.7, -0.25, 0.4), (0.7, -0.25, 4.4), 0.11, 5)
box("Iron", (0.7, -0.25, 4.4), (1.1, 0.7, 0.7))
with at((1.95, -0.35, 2.3), rot=(math.pi / 2 - 0.15, 0, 0)):
    cyl("Red", (0, 0, -0.08), (0, 0, 0.08), 0.95, 10)
    ring("Iron", (0, 0, 0), 0.95, 0.1, sides=14, minor=4)
    ball("Iron", (0, 0, 0.1), 0.28)

new("Carvao")  # coal heap and sacks
rock("Coal", (0, 0, -0.1), (4.2, 3.4, 1.9), seed=4, rough=0.45)
for i in range(9):
    a = rng.uniform(0, TAU)
    rock("Coal", (math.cos(a) * 2.3, math.sin(a) * 1.9, 0), (0.7, 0.6, 0.5), seed=i, sub=1)
for x, y in ((2.7, 1.0), (3.4, -0.2)):
    lathe("Leather", [(0, 0), (0.75, 0.1), (0.85, 0.8), (0.55, 1.5), (0.3, 1.7), (0.42, 1.95), (0, 1.8)][::-1], 8, c=(x, y, 0))

new("Braseiro")  # an iron bowl of fire on three legs
for k in range(3):
    a = TAU * k / 3 + 0.3
    tube("Iron", [(math.cos(a) * 1.0, math.sin(a) * 1.0, 0), (math.cos(a) * 0.5, math.sin(a) * 0.5, 1.7), (math.cos(a) * 1.0, math.sin(a) * 1.0, 3.0)], 0.13, 5)
lathe("Iron", [(0, 2.4), (0.8, 2.5), (1.3, 3.2), (1.45, 3.2), (1.3, 2.6), (0.7, 2.2), (0, 2.1)][::-1], 10)
for i in range(7):
    a = TAU * i / 7
    box("Ember", (math.cos(a) * 0.65, math.sin(a) * 0.65, 3.05), (0.5, 0.5, 0.4), rot=(a, a * 2, a))
for x, y, s in ((0, 0, 2.6), (0.45, 0.2, 1.7), (-0.4, 0.25, 1.9), (0.05, -0.45, 1.6)):
    flame((x, y, 2.9), s)

new("LampadaAna")  # hangs 9 down from its origin: an iron cage of light
chain("Iron", (0, 0, 0), (0, 0, -6), 0.9, 0.12)
prism("Iron", [(math.cos(TAU * i / 6) * 1.5, math.sin(TAU * i / 6) * 1.5) for i in range(6)], -6.8, -6.0, top=0.25)
for i in range(6):
    a = TAU * i / 6
    cyl("Iron", (math.cos(a) * 1.3, math.sin(a) * 1.3, -6.8), (math.cos(a) * 1.0, math.sin(a) * 1.0, -9.0), 0.12, 4)
prism("Iron", [(math.cos(TAU * i / 6) * 1.2, math.sin(TAU * i / 6) * 1.2) for i in range(6)], -9.4, -9.0, top=1.0)
prism("Window", [(math.cos(TAU * i / 6) * 0.85, math.sin(TAU * i / 6) * 0.85) for i in range(6)], -8.95, -6.9, top=1.1)

new("Fornalha")  # the great furnace of the Old Forge: a dwarf king's face, its mouth the hearth. 34 wide, 33 tall
bevel_box("Dark", (0, 3, 1.0), (36, 12, 2.0), 1.5)
bevel_box("Stone", (0, 4, 11), (28, 8, 20), 2.0)
box("Hole", (0, -0.35, 6.2), (9.4, 1.2, 8.0))
box("Ash", (0, -0.6, 2.7), (8.8, 2.6, 1.2), taper=0.7)
for x in (-3, -1, 1.4, 3.1):
    cyl("Iron", (x, -1.1, 2.0), (x, -1.1, 4.4), 0.2, 5)
box("Iron", (0, -1.1, 4.3), (9.2, 0.35, 0.35))
# the moustache over the mouth, falling into two braids; the beard's locks below the jaw
for s in (-1, 1):
    tube("Pale", [(0, -1.2, 11.6), (s * 3, -1.6, 11.4), (s * 6.2, -1.6, 9.8), (s * 7.4, -1.5, 6.6), (s * 7.0, -1.6, 3.6)], [1.1, 1.5, 1.45, 1.2, 0.9], 7, 0.8)
    for z in (8.2, 5.6):
        with at((s * 7.3, -1.5, z)):
            box("Brass", (0, 0, 0), (2.9, 2.4, 0.7), rot=(0, 0.1 * s, 0))
    tube("Pale", [(s * 8.6, -0.4, 13.5), (s * 10.2, -0.7, 9), (s * 9.8, -0.8, 4), (s * 9.2, -0.7, 2)], [1.4, 1.5, 1.2, 0.8], 6, 0.8)
    tube("Pale", [(s * 11.4, 0.4, 14.5), (s * 12.4, 0.2, 9), (s * 11.8, 0, 2)], [1.2, 1.3, 0.8], 6, 0.8)
    # eyes under a heavy brow
    box("Hole", (s * 4.2, -0.2, 15.7), (3.6, 0.8, 1.5))
    box("RuneOff", (s * 4.1, -0.55, 15.5), (1.4, 0.3, 0.9))
    box("Stone", (s * 4.6, -0.9, 17.3), (6.4, 2.6, 1.7), rot=(0, s * -0.2, 0))
box("Stone", (0, -1.2, 14.0), (2.7, 2.6, 4.6), taper=0.6)
# the crown: the flue's hood
bevel_box("Dark", (0, 3.4, 20.6), (30, 10, 2.6), 1.6)
runes("RuneOff", -12, 12, -1.75, 20.6, 1.4, 1.6, seed=5)
for x in (-11, -5.5, 0, 5.5, 11):
    box("Brass", (x, 0.6, 23.4), (2.8, 3.6, 3.4 + (2.4 if x == 0 else 0)), taper=0.15, taper_y=0.5)
box("Stone", (0, 5, 26.5), (16, 6.5, 10), taper=0.55, taper_y=0.8)
box("Dark", (0, 5, 38), (8.6, 5, 14))
for z in (31.8, 38, 44):
    box("Iron", (0, 5, z), (9.2, 5.6, 0.7))
for s in (-1, 1):  # two flanking pipes
    cyl("Iron", (s * 15.6, 4, 2), (s * 15.6, 4, 22), 1.1, 8)
    for z in (5, 12, 19):
        cyl("Brass", (s * 15.6, 4, z), (s * 15.6, 4, z + 0.6), 1.35, 8)
    tube("Iron", [(s * 15.6, 4, 22), (s * 15.4, 4, 25), (s * 11, 4.6, 28), (s * 5, 5, 29)], 1.1, 8)

new("FogoFornalha")  # what Hilda lights: laid over the furnace's mouth
box("Ember", (0, -0.9, 3.3), (8.6, 2.0, 0.6))
for x, z in ((-3, 3.2), (-1.4, 4.4), (0.2, 5.2), (1.8, 4.2), (3.2, 3.0)):
    flame((x, -1.0, 3.4), z * 1.35)
for s in (-1, 1):
    box("Window", (s * 4.1, -0.62, 15.5), (1.5, 0.34, 1.0))

new("MoldeSino")  # the bell's mould: the clay cope open in front, bronze still stuck to its wall
box("Timber", (0, 0, 0.35), (10, 9, 0.7))
for y in (-3.2, 0, 3.2):
    box("Timber", (0, y, 0.85), (10.6, 0.9, 0.5))
O0, O1 = -math.pi / 2 + 0.95, 1.5 * math.pi - 0.95
lathe("Mortar", [(4.4, 1.1), (4.5, 2.4), (4.0, 5.0), (3.6, 8.2), (2.6, 10.2), (0, 10.6), (0, 9.4), (2.0, 9.1), (2.5, 7.6), (2.9, 5.0), (3.7, 2.2), (3.95, 1.1)], 16, a0=O0, a1=O1, close=True)
lathe("Bronze", [(3.86, 1.3), (3.6, 2.3), (2.82, 5.0), (2.5, 6.6)], 10, a0=0.75, a1=2.75)
lathe("Mortar", [(0, 8.0), (1.6, 7.7), (2.1, 5.0), (2.8, 2.2), (3.1, 1.1), (0, 1.1)], 12)  # the core
for z, r in ((2.4, 4.6), (5.6, 4.02), (8.2, 3.7)):
    lathe("Iron", [(r, z - 0.25), (r + 0.16, z - 0.25), (r + 0.16, z + 0.25), (r, z + 0.25)], 16, a0=O0 + 0.05, a1=O1 - 0.05, close=True)
with at((-3.4, -4.7, 1.9), rot=(-0.35, 0, 0.35)):  # the front piece, leaning, the sign in bronze on it
    box("Mortar", (0, 0.2, 0), (3.8, 0.7, 3.8))
    with at((0, -0.22, 0.1)):
        order_sign("Bronze", 1.35, 0, 0, 0.22)
for z, x in ((3.0, 1.0), (4.6, 1.5), (6.4, 1.1)):  # the crack
    box("Hole", (4.05 + (0.2 if z < 4 else -0.3), 1.0 - x * 0.5, z), (0.7, 0.18, 1.9), rot=(0.35 if z != 4.6 else -0.4, 0, 0))
for i in range(5):
    rock("Mortar", (rng.uniform(0.5, 4.5), rng.uniform(-5.6, -4.6), 0), (0.9, 0.8, 0.6), seed=i, sub=1)

new("Atril")  # the ledger
box("Dark", (0, 0, 0.25), (2.4, 2.2, 0.5))
box("Stone", (0, 0.1, 1.8), (1.3, 1.1, 2.7), taper=0.8)
with at((0, -0.05, 3.45), rot=(math.radians(24), 0, 0)):
    box("Dark", (0, 0, 0), (3.0, 2.2, 0.35))
    box("Leather", (0, 0, 0.25), (2.7, 1.9, 0.16))
    for s in (-1, 1):
        box("Paper", (s * 0.64, 0, 0.42), (1.22, 1.7, 0.22), rot=(0, s * 0.07, 0))
        for k in range(6):
            box("Dark", (s * 0.64, 0.6 - k * 0.22, 0.55), (0.9, 0.05, 0.02), rot=(0, s * 0.07, 0))
    box("Red", (0.1, -0.7, 0.56), (0.12, 1.0, 0.03))
candle((1.0, 0.7, 3.85), 0.8, 0.13)

new("MesaConselho")  # 20 wide, for seven: a stone table with maps, mugs and candles
bevel_box("Stone", (0, 0, 2.95), (20, 5, 0.7), 0.9)
bevel_box("Dark", (0, 0, 2.5), (18.6, 4, 0.4), 0.8)
for x in (-7.2, 0, 7.2):
    bevel_box("Dark", (x, 0, 1.25), (2.2, 3.0, 2.4), 0.4)
runes("RuneOff", -9, 9, -2.52, 2.95, 0.42, 1.0, seed=4)
box("Paper", (-1.4, -0.2, 3.34), (4.2, 2.6, 0.05), rot=(0, 0, 0.1))
box("Paper", (2.6, 0.5, 3.36), (2.0, 1.4, 0.05), rot=(0, 0, -0.4))
for x, y in ((-6.4, -0.8), (-5.6, 0.9), (4.8, -0.9), (7.0, 0.7), (0.9, 1.4)):
    cyl("Plank", (x, y, 3.3), (x, y, 4.0), 0.3, 7)
    ring("Iron", (x, y, 3.8), 0.3, 0.05, sides=8, minor=4)
for x in (-3.9, 5.9):
    candle((x, 0.6, 3.3), 0.9, 0.16)
    candle((x + 0.4, 0.3, 3.3), 0.55, 0.14)

new("CadeiraAna")
bevel_box("Dark", (0, 0, 0.8), (2.6, 2.4, 1.6), 0.3)
box("Red", (0, -0.1, 1.68), (2.1, 1.9, 0.2))
box("Stone", (0, 1.1, 3.2), (2.8, 0.6, 4.6), taper=0.75, taper_y=1)
with at((0, 0.72, 4.2)):
    hammer_sign("RuneOff", 0.6)

new("Cadinho")  # the great crucible on its gantry, 12 wide, 15 tall; the last bronze set at its lip
for s in (-1, 1):
    for y in (-2.6, 2.6):
        box("Timber", (s * 5.4, y * 0.75, 7), (0.9, 0.9, 14.2), rot=(math.copysign(0.14, y), 0, 0))
    box("Timber", (s * 5.4, 0, 4.5), (0.6, 4.6, 0.6))
box("Timber", (0, 0, 14), (13.4, 1.3, 1.3))
for x in (-5.4, 5.4):
    box("Iron", (x, 0, 14), (1.2, 1.6, 1.6))
chain("Iron", (-2.5, 0, 13.4), (-2.5, 0, 8.6), 1.0, 0.15)
chain("Iron", (2.5, 0, 13.4), (2.5, 0, 8.6), 1.0, 0.15)
with at((0, 0, 5.2), rot=(math.radians(-16), 0, 0)):
    lathe("Iron", [(0, 0), (1.5, 0.1), (2.3, 1.2), (2.5, 3.6), (2.8, 4.0), (2.8, 4.3), (2.2, 4.2), (2.1, 3.4), (0, 3.2)][::-1], 12)
    lathe("Bronze", [(0, 3.5), (2.15, 3.5)], 12)
    box("Bronze", (0, -2.7, 3.7), (0.8, 1.1, 0.25))
    for x in (-2.6, 2.6):
        cyl("Iron", (x, 0, 3.4), (x * 1.15, 0, 3.4), 0.35, 7)
box("Bronze", (0, -3.4, 0.1), (1.4, 1.0, 0.2))

new("Martinete")  # a trip hammer: the wheel's cams lift a head as big as a dwarf
box("Dark", (0, 0, 0.3), (12, 5, 0.6))
box("Stone", (-4.2, 0, 1.5), (3.0, 3.0, 2.0))
box("Iron", (-4.2, 0, 2.8), (2.4, 2.2, 0.7))
for y in (-1.6, 1.6):
    box("Timber", (0.6, y, 3.4), (0.9, 0.7, 6.0))
cyl("Iron", (0.6, -2.0, 4.8), (0.6, 2.0, 4.8), 0.3, 8)
with at((0.6, 0, 4.8), rot=(0, math.radians(9), 0)):
    box("Timber", (-0.8, 0, 0), (9.4, 0.8, 0.8))
    box("Iron", (-4.8, 0, -0.6), (1.9, 1.7, 2.6))
    box("Iron", (3.6, 0, 0), (0.5, 1.0, 1.0))
with at((5.4, 0, 3.4), rot=(math.pi / 2, 0, 0)):
    ring("Timber", (0, 0, 0), 2.6, 0.3, sides=16, minor=4)
    for k in range(4):
        box("Timber", (0, 0, 0), (5.0, 0.35, 0.35), rot=(0, 0, math.pi * k / 4))
    for k in range(6):
        a = TAU * k / 6
        box("Iron", (math.cos(a) * 2.9, math.sin(a) * 2.9, 0), (0.8, 0.5, 1.0), rot=(0, 0, a))
    cyl("Iron", (0, 0, -1.6), (0, 0, 1.6), 0.4, 8)

new("LingotesPilha")
for k, n in enumerate((4, 3, 2)):
    for i in range(n):
        box("Copper" if (i + k) % 3 else "Bronze", ((i - (n - 1) / 2) * 0.95, 0, 0.62 + k * 0.5), (0.85, 2.2, 0.45), taper=0.8)
box("Timber", (0, 0, 0.2), (4.4, 2.6, 0.4))

# ------------------------------------------------------------------ the old copper mine
new("EscoraMina")  # a timber frame 14 wide, 11 tall
for s in (-1, 1):
    box("Timber", (s * 6.4, 0, 5.2), (1.1, 1.1, 10.6), rot=(0, s * -0.05, 0))
    box("Plank", (s * 4.9, 0, 9.4), (0.6, 0.6, 3.6), rot=(0, s * 0.85, 0))
    box("Stone", (s * 6.6, 0, 0.3), (1.7, 1.7, 0.6))
    for z in (4, 10):
        box("Iron", (s * (6.6 - z * 0.05), 0, z), (1.25, 1.25, 0.25))
box("Timber", (0, 0, 10.9), (15, 1.2, 1.1), rot=(0, 0.02, 0))

new("Trilho")  # 8 long, along Y
for i in range(5):
    box("Timber", (rng.uniform(-0.1, 0.1), -3.2 + i * 1.6, 0.1), (3.4, 0.6, 0.2), rot=(0, 0, rng.uniform(-0.05, 0.05)))
for x in (-1.1, 1.1):
    box("Iron", (x, 0, 0.32), (0.2, 8.0, 0.26))

new("Vagonete")  # runs along Y, heaped with copper ore
for x in (-1.1, 1.1):
    for y in (-1.0, 1.0):
        cyl("Iron", (x - 0.12, y, 0.75), (x + 0.12, y, 0.75), 0.5, 10)
box("Timber", (0, 0, 1.1), (2.0, 3.4, 0.4))
bm = None
for s in (-1, 1):
    box("Plank", (s * 1.35, 0, 2.1), (0.2, 3.8, 1.9), rot=(0, s * 0.16, 0))
    box("Plank", (0, s * 1.75, 2.1), (2.8, 0.2, 1.9), rot=(s * -0.1, 0, 0))
    for y in (-1.5, 1.5):
        box("Iron", (s * 1.42, y, 2.1), (0.2, 0.3, 2.0), rot=(0, s * 0.16, 0))
for i in range(11):
    rock("Copper" if i % 3 == 0 else "Rock", (rng.uniform(-0.8, 0.8), rng.uniform(-1.2, 1.2), 2.6), (1.1, 1.0, 1.0), seed=i, sub=1)

new("Minerio")  # spilled ore
for i in range(13):
    a, d = rng.uniform(0, TAU), rng.uniform(0, 1.9)
    rock("Copper" if i % 3 == 0 else "Rock", (math.cos(a) * d, math.sin(a) * d, -0.05), (rng.uniform(0.8, 1.5),) * 3, seed=i + 20, sub=1)


def vein(seed, w, d, h, n):
    rock("Rock", (0, 0, 0), (w, d, h), seed=seed, rough=0.32)
    r = random.Random(seed)
    for i in range(n):
        a = r.uniform(-2.7, -0.4)
        z = r.uniform(0.25, 0.8) * h
        k = math.sqrt(max(0.05, 1 - (z / h * 1.15 - 0.3) ** 2))
        x, y = math.cos(a) * w * 0.45 * k, math.sin(a) * d * 0.45 * k
        with at((x, y, z), (r.uniform(-0.5, 0.5), r.uniform(-0.5, 0.5), a + math.pi / 2)):
            for j in range(3):
                s = r.uniform(0.35, 0.8) * (w / 7 + 0.4)
                box("Copper", (r.uniform(-0.6, 0.6) * s, -0.15, r.uniform(-0.5, 0.5) * s), (s, s, s), rot=(r.random() * 2, r.random() * 2, r.random()))


new("VeioCobre")  # one hex: copper showing in a boulder
vein(6, 3.8, 3.6, 2.9, 5)
new("ParedeMina")  # a stretch of the mine's wall: 16 wide, 17 tall, with a vein
vein(12, 17, 9, 18, 7)
new("RochaMina")
rock("Rock", (0, 0, 0), (17, 9, 18), seed=15, rough=0.34)
new("Rocha")  # one hex
rock("Rock", (0, 0, 0), (3.7, 3.4, 2.6), seed=21, rough=0.32)
rock("Rock", (1.4, -1.2, 0), (1.4, 1.2, 0.9), seed=22, sub=1)

new("Estalagmites")
for x, y, h, r in ((0, 0, 5.2, 1.2), (1.7, 0.5, 3.0, 0.8), (-1.3, 0.9, 3.8, 0.9), (0.6, -1.4, 1.9, 0.7)):
    lathe("Rock", [(0, h), (r * 0.35, h * 0.55), (r * 0.7, h * 0.2), (r, 0)], 7, c=(x, y, 0))

new("LanternaMina")  # hangs 2.6 down from its origin
cyl("Iron", (0, 0, 0), (0, 0, -1.2), 0.06, 5)
prism("Iron", [(math.cos(TAU * i / 6) * 0.55, math.sin(TAU * i / 6) * 0.55) for i in range(6)], -1.5, -1.2, top=0.3)
prism("Window", [(math.cos(TAU * i / 6) * 0.38, math.sin(TAU * i / 6) * 0.38) for i in range(6)], -2.4, -1.5)
prism("Iron", [(math.cos(TAU * i / 6) * 0.55, math.sin(TAU * i / 6) * 0.55) for i in range(6)], -2.6, -2.4)
for i in range(6):
    a = TAU * i / 6
    cyl("Iron", (math.cos(a) * 0.45, math.sin(a) * 0.45, -2.4), (math.cos(a) * 0.45, math.sin(a) * 0.45, -1.5), 0.05, 4)

new("Ferramentas")  # picks and a shovel leaning on a crate
box("Plank", (0, 0.3, 0.9), (2.4, 2.0, 1.8))
for x in (-1.15, 1.15):
    box("Timber", (x, 0.3, 0.9), (0.2, 2.1, 1.9))
for x, t in ((-0.7, 0.3), (0.5, -0.2)):
    with at((x, -1.5, 0), rot=(-0.42, t * 0.5, 0)):
        cyl("Timber", (0, 0, 0), (0, 0, 3.6), 0.1, 5)
        tube("Steel", [(-1.2, 0, 3.1), (-0.5, 0, 3.55), (0.5, 0, 3.55), (1.2, 0, 3.1)], [0.05, 0.18, 0.18, 0.05], 5)
rock("Copper", (0.3, 0.4, 1.7), (0.8, 0.7, 0.7), seed=2, sub=1)

new("BocaMina")  # the tunnel going on, black: 11 wide
box("Hole", (0, 2.0, 5.0), (10.4, 0.5, 10))
for y in (-0.6, 1.4):
    for s in (-1, 1):
        box("Timber", (s * 5.4, y, 5), (1.2, 1.0, 10), rot=(0, s * -0.04, 0))
    box("Timber", (0, y, 10.3), (12.6, 1.1, 1.2))
for i in range(4):
    box("Plank", (-3.6 + i * 2.4, -1.25, 7.6 - (i % 2) * 0.9), (2.7, 0.2, 0.7), rot=(0, (-1) ** i * 0.12, 0)) if i in (0, 3) else None

finish("Anoes", cols=8)
