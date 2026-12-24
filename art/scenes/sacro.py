"""The Order's things: the bell (one model for the church, the crypt, the Tower and the travel
board), the crypt under Brumavale's church, and the Tower of the Bell with its ash plain."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import *

start()

# ------------------------------------------------------------------ bells
new("Sino")
bell()

new("SinoJugo")  # the headstock the bell hangs from: its foot (z 0) is where the bell's crown ends
box("Timber", (0, 0, 0.55), (4.6, 0.95, 0.9), taper=0.9)
box("Timber", (0, 0, 1.2), (2.6, 0.85, 0.5), taper=0.7)
for x in (-0.55, 0.55):
    box("Iron", (x, 0, 0.55), (0.22, 1.08, 1.02))
    box("Iron", (x, 0, -0.1), (0.22, 0.3, 0.6))
for x in (-2.1, 2.1):
    box("Iron", (x, 0, 0.55), (0.24, 1.02, 0.96))
cyl("Iron", (-2.9, 0, 0.55), (2.9, 0, 0.55), 0.17, 8)

new("SinoQuebrado")  # a bell that failed: half sunk in the ash, a piece missing
with at((0, 0, -0.7), rot=(math.radians(28), math.radians(16), 0.3)):
    lathe("Patina", BELL[::-1], 18, a0=0.9, a1=TAU - 0.1)
    lathe("Hole", [(1.9, 0.03), (1.6, 0.45), (1.3, 1.1), (1.1, 1.8), (0.95, 2.6), (0, 3.0)], 18, a0=0.92, a1=TAU - 0.12)
    ring("Bronze", (0, 0, 2.5), 1.16, 0.07, sides=18, minor=5)
    for a in range(3):
        ring("Patina", (0, 0, 3.5), 0.4, 0.11, sides=10, rot=(math.pi / 2, 0, a * math.pi / 3), minor=5)
    with at((0, -1.36, 1.48), rot=(-0.2, 0, 0)):
        order_sign("Bronze", 0.6, 0, 0, 0.14)
with at((2.5, -0.8, 0.12), rot=(math.radians(74), 0.2, 0.9)):
    lathe("Patina", [(1.95, 0), (1.7, 0.5), (1.42, 1.05), (1.3, 1.5)], 6, c=(-1.7, 0, 0), a0=-0.4, a1=0.42)
rock("Ash", (0.2, 0.2, -0.25), (5.2, 4.6, 0.9), seed=3, rough=0.2)

new("Corrente")  # hangs down 6 from its origin
chain("Iron", (0, 0, 0), (0, 0, -6), link=0.95, thick=0.13)

# ------------------------------------------------------------------ the crypt
new("PilarCripta")  # half in the wall (at its back, +Y), its rib reaching 9 over the room
box("Dark", (0, 0.4, 0.5), (4.0, 3.4, 1.0))
box("Dark", (0, 0.4, 1.2), (3.5, 3.0, 0.4))
box("Stone", (0, 0.8, 6.0), (2.4, 2.2, 9.4))
cyl("Stone", (0, -0.35, 1.4), (0, -0.35, 10.4), 0.62, 8)
for x in (-1.05, 1.05):
    cyl("Stone", (x, 0.1, 1.4), (x, 0.1, 10.4), 0.34, 6)
box("Dark", (0, 0.4, 10.7), (3.4, 3.2, 0.5))
box("Dark", (0, 0.4, 11.15), (3.9, 3.7, 0.4))
rib = [(0, 0.3 - 9.6 * (1 - math.cos(a)), 11.3 + 6.4 * math.sin(a)) for a in [math.pi / 2 * i / 7 for i in range(8)]]
for p, q in zip(rib, rib[1:]):
    p, q = Vector(p), Vector(q)
    d = q - p
    box("Stone", (p + q) / 2, (1.5, d.length * 1.06, 1.0), rot=(math.atan2(d.z, -d.y) * -1, 0, 0))


def skull(c, s=1.0, turn=0.0):
    with at(c, (0, 0, turn), s):
        ball("Bone", (0, 0, 0.42), 0.4, 2, (0.86, 1.05, 0.95))
        box("Bone", (0, -0.3, 0.12), (0.42, 0.34, 0.26))
        for x in (-0.16, 0.16):
            box("Hole", (x, -0.4, 0.42), (0.17, 0.1, 0.17))
        box("Hole", (0, -0.47, 0.24), (0.08, 0.04, 0.1))


def bones(c, n=5, turn=0.0):
    with at(c, (0, 0, turn)):
        for i in range(n):
            x, y, z = rng.uniform(-0.9, 0.9), rng.uniform(-0.3, 0.3), 0.12 + (i % 3) * 0.17
            a = rng.uniform(-0.4, 0.4)
            dx, dy = math.cos(a) * 0.8, math.sin(a) * 0.8
            cyl("Bone", (x - dx, y - dy, z), (x + dx, y + dy, z), 0.09, 5)
            for s in (-1, 1):
                ball("Bone", (x + s * dx, y + s * dy, z), 0.15)


new("NichoCripta")  # a stretch of the wall, 10 wide 12 tall, its back at +Y: three shelves of the old dead
box("Hole", (0, 0.9, 5.6), (7.4, 0.3, 9.6))
for z in (1.2, 4.2, 7.2):
    box("Stone", (0, -0.1, z), (7.4, 2.0, 0.42))
for x in (-4.3, 4.3):
    box("Brick", (x, 0, 6.0), (1.6, 2.2, 12.0))
box("Brick", (0, 0.1, 0.5), (7.2, 2.0, 1.0))
box("Brick", (0, 0.1, 11.6), (7.2, 2.0, 1.0))
arch("Stone", 7.0, 7.6, 0.8, 2.4, n=9, legs=False)
for x in (-4.0, 4.0):
    box("Stone", (x, -0.1, 3.9), (0.9, 2.4, 7.6))
    box("Dark", (x, -0.1, 7.6), (1.3, 2.6, 0.5))
skull((-2.4, -0.2, 1.4), 1.15, 0.2)
bones((0.3, 0, 1.4), 7)
skull((2.5, -0.25, 1.4), 1.1, -0.35)
# a shrouded body on the middle shelf
tube("Cloth", [(-2.9, 0, 4.85), (-2.3, 0, 5.05), (-1.2, 0, 5.1), (0.4, 0, 5.0), (2.0, 0, 4.85), (2.9, 0, 4.8)], [0.3, 0.46, 0.62, 0.55, 0.42, 0.3], 7, 0.8)
for x in (-1.7, -0.3, 1.1):
    ring("Leather", (x, 0, 5.02), 0.58, 0.05, sides=10, rot=(0, math.pi / 2, 0), minor=4)
skull((-1.9, -0.1, 7.4), 1.1, 0.5)
skull((-0.8, -0.3, 7.4), 1.0, -0.2)
bones((1.6, 0, 7.4), 6)
for x, h in ((3.0, 0.5), (2.6, 0.8)):
    candle((x, -0.7, 7.4), h, 0.13)

new("ParedeCripta")  # a plain stretch of the same wall: big blocks, a few standing out, a bell sign carved
box("Brick", (0, 0.3, 6.0), (10, 1.6, 12.0))
for i in range(14):
    x, z = rng.uniform(-4, 4), 0.7 + (i % 9) * 1.2
    box("Stone", (x, -0.52, z), (rng.uniform(1.4, 2.4), 0.3, 1.0))
box("Dark", (0, -0.4, 0.5), (10, 0.9, 1.0))
box("Dark", (0, -0.4, 11.7), (10, 0.9, 0.6))
lathe("Dark", [(0, -0.05), (2.0, -0.05), (2.0, 0.35), (0, 0.35)], 20, c=(0, 0, 0)) if False else None
with at((0, -0.62, 6.4)):
    order_sign("Pale", 1.7, 0, 0, 0.24)

new("Sarcofago")  # two hexes long (along X): the lid is a sleeping monk
bevel_box("Dark", (0, 0, 0.25), (7.2, 3.3, 0.5), 0.3)
bevel_box("Stone", (0, 0, 1.25), (6.6, 2.8, 1.6), 0.25)
for x in (-2.2, 0, 2.2):
    for y in (-1.42, 1.42):
        box("Dark", (x, y, 1.25), (1.5, 0.1, 1.0))
bevel_box("Pale", (0, 0, 2.2), (6.9, 3.1, 0.35), 0.3)
box("Pale", (-2.6, 0, 2.52), (0.9, 1.5, 0.35))  # the pillow
ball("Pale", (-2.5, 0, 2.95), 0.45, 2, (1.15, 0.95, 0.9))
box("Pale", (-0.4, 0, 2.62), (3.2, 1.5, 0.6), taper=0.8)
box("Pale", (1.9, 0, 2.55), (1.9, 1.3, 0.45), taper=0.8)
box("Pale", (2.9, 0, 2.75), (0.4, 1.0, 0.7))
for s in (-1, 1):
    box("Pale", (-0.9, s * 0.45, 2.98), (1.5, 0.36, 0.3), rot=(0, 0, s * -0.5))
with at((-0.2, 0, 2.98), rot=(-math.pi / 2, 0, math.pi / 2)):
    order_sign("Dark", 0.42, 0, 0, 0.12)

new("SarcofagoAberto")  # its lid slid off: only ash inside
bevel_box("Dark", (0, 0, 0.25), (7.2, 3.3, 0.5), 0.3)
for y in (-1.25, 1.25):
    box("Stone", (0, y, 1.25), (6.6, 0.4, 1.6))
for x in (-3.1, 3.1):
    box("Stone", (x, 0, 1.25), (0.4, 2.2, 1.6))
box("Ash", (0, 0, 1.45), (5.8, 2.1, 0.3))
for x in (-2.2, 0, 2.2):
    for y in (-1.48, 1.48):
        box("Dark", (x, y, 1.25), (1.5, 0.1, 1.0))
with at((0.7, 1.9, 1.15), rot=(math.radians(50), 0, 0.12)):
    bevel_box("Pale", (0, 0, 0), (6.9, 3.1, 0.35), 0.3)
rock("Ash", (-2.4, -1.9, -0.05), (2.6, 1.6, 0.45), seed=5, rough=0.2)

new("PilarQuebrado")  # one hex: low, so the camera sees over it
box("Dark", (0, 0, 0.3), (3.5, 3.5, 0.6))
box("Dark", (0, 0, 0.75), (3.0, 3.0, 0.35))
cyl("Stone", (0, 0, 0.9), (0, 0, 2.3), 1.2, 8)
cyl("Stone", (0.15, 0.1, 2.3), (0.35, 0.25, 3.0), 1.1, 8, 0.45)
with at((1.7, -1.3, 0.65), rot=(0.2, math.pi / 2, 0.6)):
    cyl("Stone", (0, 0, -0.8), (0, 0, 0.8), 0.85, 8)
for i in range(4):
    rock("Stone", (rng.uniform(-1.9, 1.9), rng.uniform(-1.9, -1.1), 0), (0.7, 0.6, 0.45), seed=i)

new("Candelabro")  # iron, five candles
cyl("Iron", (0, 0, 0.25), (0, 0, 5.2), 0.13, 6)
for k in range(3):
    a = TAU * k / 3 + 0.5
    tube("Iron", [(math.cos(a) * 1.1, math.sin(a) * 1.1, 0.05), (math.cos(a) * 0.6, math.sin(a) * 0.6, 0.35), (0, 0, 0.7)], 0.1, 5)
ball("Iron", (0, 0, 2.6), 0.24)
for k in range(4):
    a = TAU * k / 4
    c, s = math.cos(a), math.sin(a)
    tube("Iron", [(0, 0, 3.9), (c * 0.7, s * 0.7, 3.8), (c * 1.15, s * 1.15, 4.2), (c * 1.15, s * 1.15, 4.6)], 0.08, 5)
    cyl("Iron", (c * 1.15, s * 1.15, 4.6), (c * 1.15, s * 1.15, 4.7), 0.27, 7)
    candle((c * 1.15, s * 1.15, 4.7), 0.7 + 0.15 * (k % 3), 0.14)
cyl("Iron", (0, 0, 5.2), (0, 0, 5.3), 0.3, 7)
candle((0, 0, 5.3), 0.95, 0.16)

new("Velas")  # melted together on the floor
lathe("Wax", [(0, 0.12), (0.8, 0.1), (1.0, 0)], 9)
for x, y, h, r in ((0, 0, 1.3, 0.2), (0.4, 0.2, 0.8, 0.17), (-0.4, 0.15, 0.95, 0.16), (0.1, -0.45, 0.55, 0.18), (-0.5, -0.35, 0.4, 0.15)):
    candle((x, y, 0.05), h, r)

new("AltarCripta")
box("Dark", (0, 0, 0.3), (9.5, 4.6, 0.6))
box("Dark", (0, 0, 0.85), (8.3, 3.7, 0.5))
box("Stone", (0, 0, 2.2), (6.4, 2.2, 2.3))
box("Pale", (0, 0, 3.5), (7.4, 2.9, 0.4))
box("Red", (0, -0.02, 3.73), (2.6, 3.0, 0.08))
box("Red", (0, -1.5, 2.7), (2.6, 0.08, 2.0))
with at((0, -1.58, 2.6)):
    order_sign("Brass", 0.75, 0, 0, 0.08)
for x in (-3.1, -2.6, 2.7, 3.2):
    candle((x, 0.3 * (1 if x > 0 else -1), 3.7), 0.6 + abs(x) * 0.12, 0.17)
box("Leather", (0.1, 0.4, 3.85), (1.3, 0.95, 0.16), rot=(0, 0, 0.2))
box("Paper", (0.1, 0.4, 3.97), (1.15, 0.85, 0.08), rot=(0, 0, 0.2))

new("EscadaCripta")  # the way down from the cemetery: a doorway 6 wide, steps up into the dark
box("Hole", (0, 3.4, 5.0), (6.0, 0.3, 9.0))
for i in range(8):
    box("Stone", (0, 0.3 + i * 0.4, 0.4 + i * 0.8), (6.0, 0.9, 0.8))
for s in (-1, 1):
    box("Brick", (s * 3.9, 1.4, 6.0), (1.8, 4.4, 12.0))
box("Brick", (0, 1.4, 11.2), (6.4, 4.4, 1.8))
arch("Stone", 6.0, 6.4, 0.9, 1.2, n=9, y=-0.6)
for s in (-1, 1):
    box("Dark", (s * 3.45, -0.6, 0.4), (1.3, 1.5, 0.8))

new("CordaSino")  # the rope of the crypt's bell: 7 down from its origin, frayed
tube("Leather", [(0, 0, 0), (0.05, 0, -3), (0.2, 0, -6.4)], 0.1, 6)
ball("Leather", (0.2, 0, -6.5), 0.24)
cyl("Leather", (0.2, 0, -6.6), (0.25, 0, -7.2), 0.1, 6, 0.26)

# ------------------------------------------------------------------ the Tower of the Bell
new("Torre")  # 92 to the belfry's roof; its front (the door) at y = -12.6
HT = 74
lathe("Dark", [(0, 4), (15, 4), (15, 2.4), (16.6, 2.4), (16.6, 1.2), (18.2, 1.2), (18.2, 0), (0, 0)], 8, c=(0, 0, 0))
levels = [(12.4, 3.5), (11.6, 24), (11.2, 24.6), (10.6, 46), (10.2, 46.6), (9.7, 66), (9.7, HT)]
lathe("Stone", [(0, HT)] + levels[::-1] + [(0, 3.5)], 16)
for r, z in ((12.0, 24.2), (11.0, 46.2), (10.6, 66)):
    lathe("Dark", [(r, z), (r + 0.5, z + 0.3), (r + 0.5, z + 1.2), (r, z + 1.6), (r - 1.2, z + 1.6), (r - 1.2, z)], 16, close=True)
for k in range(8):  # the buttresses, between the faces
    a = TAU * (k + 0.5) / 8
    with at((0, 0, 0), (0, 0, a)):
        box("Stone", (12.6, 0, 12), (4.4, 2.2, 24), taper=0.55, taper_y=0.85)
        box("Dark", (12.1, 0, 24.6), (2.4, 2.4, 1.2), rot=(0, 0.35, 0))
        box("Stone", (11.2, 0, 34), (2.2, 1.7, 20), taper=0.5, taper_y=0.85)
for k in range(8):  # tall blind slits, black
    a = TAU * k / 8 - math.pi / 2
    for z, r in ((36, 11.0), (56, 10.3)):
        if k % 2 == (z == 56):
            with at((math.cos(a) * r, math.sin(a) * r, z), (0, 0, a + math.pi / 2)):
                box("Hole", (0, 0, 0), (0.9, 0.6, 8))
                box("Dark", (0, -0.05, 4.4), (1.8, 0.8, 0.8))
                box("Dark", (0, -0.05, -4.4), (1.8, 0.8, 0.8))
with at((0, -12.2, 4)):  # the portal
    box("Hole", (0, 0.4, 5.6), (7.6, 1.0, 11.0))
    arch("Dark", 7.2, 7.2, 1.3, 2.6, n=9, y=-0.4)
    arch("Stone", 9.8, 7.2, 1.0, 1.6, n=11, y=0.1)
    for s in (-1, 1):
        for i in range(3):
            box("Timber", (s * (0.62 + i * 1.18), -0.3, 4.2), (1.1, 0.35, 8.4 - i * 0.35))
        for z in (1.4, 4.2, 7.0):
            box("Iron", (s * 1.8, -0.52, z), (3.5, 0.16, 0.42))
        ring("Iron", (s * 0.8, -0.72, 4.6), 0.5, 0.1, sides=12, rot=(math.pi / 2, 0, 0), minor=5)
    with at((0, -0.75, 9.0)):
        order_sign("Brass", 1.2, 0, 0, 0.2)
    for i in range(5):
        box("Dark", (0, -2.4 - i * 1.0, -0.4 - i * 0.8), (10 + i * 0.8, 1.4, 0.8))
# the belfry: eight pointed openings round the bell (set at z = 77), a broken crown and spire
for k in range(8):
    a = TAU * (k + 0.5) / 8
    with at((math.cos(a) * 9.0, math.sin(a) * 9.0, 0), (0, 0, a)):
        box("Stone", (0, 0, 80.5), (1.9, 2.2, 13))
        box("Dark", (0.2, 0, 87.2), (2.7, 2.8, 0.9))
        cyl("Dark", (0.4, 0, 87), (0.9, 0, 95 if k % 3 else 91), 0.8, 5, 0.06)
    a = TAU * k / 8
    with at((math.cos(a) * 8.5, math.sin(a) * 8.5, 0), (0, 0, a - math.pi / 2)):
        arch("Stone", 4.6, 82.6, 0.8, 1.2, n=6, pointed=0.5, legs=False)
        box("Dark", (0, 0, 74.8), (5.4, 0.6, 1.6))
lathe("Dark", [(0, 88.4), (10.4, 88.4), (10.4, 87.2), (0, 87.2)], 8)
lathe("Dark", [(7.2, 88), (4.6, 96), (2.6, 104), (0.2, 114)], 8)
tube("Iron", [(0, 0, 112), (0.1, 0, 116.5)], 0.25, 5)
box("Timber", (0, 0, 86.2), (15.5, 1.4, 1.4))

new("EstatuaCapuz")  # a hooded keeper, its hands round a small bell
box("Dark", (0, 0, 0.6), (4.4, 4.4, 1.2))
box("Dark", (0, 0, 1.5), (3.7, 3.7, 0.6))
lathe("Stone", [(0, 9.0), (0.95, 8.7), (1.35, 7.4), (1.5, 6.0), (1.35, 4.6), (1.55, 3.0), (1.85, 1.8), (0, 1.8)], 9)
lathe("Stone", [(0, 11.3), (0.35, 11.1), (0.85, 10.5), (1.02, 9.7), (0.95, 8.9), (1.25, 8.2)], 9, c=(0, 0.1, 0))
box("Hole", (0, -0.78, 9.8), (0.95, 0.5, 1.15), taper=0.7)
for s in (-1, 1):
    tube("Stone", [(s * 1.3, 0, 7.8), (s * 1.55, -0.5, 6.7), (s * 0.7, -1.7, 6.2)], [0.55, 0.62, 0.7], 6)
with at((0, -1.95, 5.1), scale=0.42):
    bell("Patina", "Bronze", sign=False, sides=10)

new("EstandarteSino")  # a tall banner of the Order, torn by the wind
cyl("Timber", (0, 0, 0), (0, 0, 12), 0.17, 6)
cyl("Timber", (-1.9, 0, 11.2), (1.9, 0, 11.2), 0.12, 6)
plate("Cloth", [(-1.7, 11.0), (1.7, 11.0), (1.7, 5.6), (1.2, 4.4), (0.9, 5.4), (0.3, 3.4), (-0.3, 5.0), (-0.9, 3.9), (-1.3, 5.2), (-1.7, 4.8)][::-1], -0.18, 0.1)
with at((0, -0.28, 8.4)):
    order_sign("Pale", 1.15, 0, 0, 0.1)
ball("Iron", (0, 0, 12.1), 0.26)

finish("Sacro", cols=6)
