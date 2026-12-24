"""The Ninho de Brasa: Ignarth the chained dragon, black basalt, lava, old bones, and the bronze
seal and scale crates of the Order."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import *

start()

# ------------------------------------------------------------------ Ignarth. Lying, his head on the
# ground toward -Y. Origin under the middle of his body; the head about 27 ahead of it.
new("Ignarth")
spine = [(3.0, 29, 1.1), (6.2, 26, 1.2), (8.4, 21, 1.5), (7.2, 15.5, 2.2), (3.2, 11.0, 3.4), (0, 6.5, 4.8), (0, 1.0, 5.6), (0, -5.0, 5.4), (0, -9.5, 5.9), (-0.7, -13.0, 7.2), (-0.8, -16.4, 6.9), (-0.2, -19.4, 4.9), (0, -22.4, 3.2)]
radii = [0.35, 0.8, 1.3, 1.9, 2.7, 4.2, 5.4, 5.0, 3.7, 2.4, 1.9, 1.75, 1.7]
tube("Scale", spine, radii, 9, 0.98)
# the belly's plates, under the neck and the chest
for i in range(8, 12):
    p, q = Vector(spine[i]), Vector(spine[i + 1])
    d = (q - p)
    for k in range(3):
        c = p + d * (k + 0.5) / 3 - Vector((0, 0, radii[i] * 0.8))
        box("Belly", c, (radii[i] * 1.2, d.length / 3 * 1.1, 0.7), rot=(math.atan2(-d.z, -d.y) * -1, 0, 0))
# ridge spikes, big over the shoulders
dense = []
for (p, q, ra, rb) in zip(spine[1:], spine[2:], radii[1:], radii[2:]):
    for k in range(2):
        t = k / 2
        dense.append((Vector(p).lerp(Vector(q), t), ra + (rb - ra) * t))
for p, r in dense:
    h = 0.7 + r * 0.42
    b = [(p.x - 0.28, p.y, p.z + r * 0.86), (p.x, p.y + h * 0.6, p.z + r * 0.95 + h)]
    cyl("Spike", (p.x, p.y - 0.1, p.z + r * 0.85), (p.x, p.y + h * 0.65, p.z + r * 0.9 + h), 0.34 + r * 0.1, 4, 0.03)
# scales standing on his back and flanks
for i in range(90):
    j = rng.randrange(len(dense) // 3, len(dense) - 6)
    p, r = dense[j]
    a = rng.uniform(0.15, 1.25) * rng.choice((-1, 1))
    if a < 0 and 0 < p.y < 3 + 4:
        pass
    c = p + Vector((math.sin(a) * r * 1.0, 0, math.cos(a) * r * 0.98))
    if a < -0.75 and -4 < c.y < 5:
        continue  # the scar's place
    box("Spike" if i % 3 else "Scale", c, (0.95, 1.3, 0.35), rot=(-0.35, a, 0), taper=0.6)
# the scar on his left flank (game: x = -5.5), where the scales were cut, row by row
for r_ in range(3):
    for k in range(5):
        a = -1.2 - r_ * 0.24
        y = -3.0 + k * 1.45 + (r_ % 2) * 0.7
        box("Scar", (math.sin(a) * 5.45, y, 5.5 + math.cos(a) * 5.35), (0.5, 1.25, 1.1), rot=(0, a + math.pi / 2, 0))
# legs: the front ones reach forward, claws in the rock; the hind ones folded
for s in (-1, 1):
    tube("Scale", [(s * 3.2, -8.0, 6.0), (s * 6.4, -7.0, 5.0), (s * 6.8, -10.6, 1.6), (s * 6.4, -13.6, 0.9)], [2.0, 1.7, 1.15, 0.95], 7)
    ball("Scale", (s * 6.4, -14.2, 0.7), 1.25, 1, (1.05, 1.2, 0.62))
    for k in (-1, 0, 1):
        cyl("Bone", (s * 6.4 + k * 0.75, -15.2, 0.6), (s * 6.4 + k * 0.95, -16.8, 0.1), 0.3, 5, 0.03)
    tube("Scale", [(s * 3.6, 5.2, 5.2), (s * 6.9, 3.2, 4.6), (s * 7.4, 8.0, 2.2), (s * 7.2, 3.4, 0.9)], [2.6, 2.3, 1.4, 1.0], 7)
    ball("Scale", (s * 7.2, 2.6, 0.7), 1.2, 1, (1.05, 1.3, 0.6))
    for k in (-1, 0, 1):
        cyl("Bone", (s * 7.2 + k * 0.75, 1.5, 0.6), (s * 7.2 + k * 0.9, 0, 0.1), 0.28, 5, 0.03)
    # the wing, folded along the body: arm up and back, three fingers, torn skin between them
    sh, el, wr = Vector((s * 3.4, -6.4, 9.2)), Vector((s * 6.6, 1.0, 13.6)), Vector((s * 6.2, -7.4, 15.4))
    tube("Scale", [sh, el, wr], [1.0, 0.75, 0.6], 6)
    cyl("Bone", wr, wr + Vector((s * 0.3, -2.0, 0.9)), 0.36, 5, 0.03)
    tips = [Vector((s * 9.6, 13.0, 9.0)), Vector((s * 9.0, 10.5, 4.4)), Vector((s * 8.2, 6.0, 2.6))]
    mids = [Vector((s * 8.4, 4.6, 14.4)), Vector((s * 9.4, 3.2, 10.0)), Vector((s * 8.8, 0.6, 7.2))]
    for t, m in zip(tips, mids):
        tube("Scale", [wr, m, t], [0.5, 0.36, 0.1], 5)
    b = bm_for("Spike")
    fans = [[wr, mids[0], tips[0]], [wr, mids[1], tips[1]], [wr, mids[2], tips[2]], [wr, el + Vector((s * 0.6, -2, -3)), Vector((s * 5.6, -1.0, 6.0))]]
    for f, g in zip(fans, fans[1:]):
        for (a0, a1), (b0, b1) in zip(zip(f, f[1:]), zip(g, g[1:])):
            inner = a1.lerp(b1, 0.5).lerp(a0, 0.16 if a1 is f[2] else 0)
            for tri in ((a0, a1, inner), (b0, inner, b1)) if a1 is f[2] else ((a0, a1, b1),):
                vs = [b.verts.new(v) for v in tri]
                ws = [b.verts.new(v + Vector((s * 0.12, 0, 0))) for v in tri]
                b.faces.new(vs)
                b.faces.new(ws[::-1])
                for i in range(3):
                    b.faces.new((vs[i], vs[(i + 1) % 3], ws[(i + 1) % 3], ws[i]))
            # (the middle quads)
            if a1 is f[1]:
                vs = [b.verts.new(v) for v in (a0, b1, b0)] if (b0 - a0).length > 0.01 else None
                if vs:
                    b.faces.new(vs)
            else:
                vs = [b.verts.new(v) for v in (a0, inner, b0)]
                ws = [b.verts.new(v + Vector((s * 0.12, 0, 0))) for v in (a0, inner, b0)]
                b.faces.new(vs)
                b.faces.new(ws[::-1])
# the head: long, low, horned, chin on the ground
with at((0, -24.2, 0)):
    box("Scale", (0, 0.4, 3.0), (4.0, 4.2, 3.0), taper=0.8)
    box("Scale", (0, -3.4, 2.55), (2.9, 4.6, 1.9), taper=0.72, taper_y=0.95)
    box("Scale", (0, -5.4, 2.75), (2.3, 1.2, 1.7), taper=0.7)
    for x in (-0.6, 0.6):
        box("Hole", (x, -6.02, 3.0), (0.36, 0.12, 0.3))
        cyl("Spike", (x, -5.2, 3.4), (x * 1.2, -4.8, 4.2), 0.25, 4, 0.03)
    box("Belly", (0, -1.8, 1.0), (3.3, 7.4, 1.0), taper=1.1)
    for i in range(7):
        for s in (-1, 1):
            cyl("Bone", (s * (1.36 - i * 0.05), -1.6 - i * 0.62, 1.75), (s * (1.4 - i * 0.05), -1.65 - i * 0.62, 0.95), 0.18, 4, 0.02)
    for s in (-1, 1):
        box("Spike", (s * 1.55, -1.1, 4.25), (1.3, 2.6, 0.55), rot=(0.12, s * 0.35, s * 0.12))
        with at((s * 1.86, -1.45, 3.62), rot=(0, 0, s * 0.18)):
            box("Eye", (0, 0, 0), (0.24, 0.95, 0.5))
            box("Hole", (s * 0.08, 0, 0), (0.14, 0.16, 0.5))
        tube("Bone", [(s * 1.3, 1.6, 4.2), (s * 2.0, 3.8, 5.6), (s * 2.7, 6.2, 5.9), (s * 2.6, 8.2, 7.2)], [0.62, 0.5, 0.33, 0.04], 6)
        tube("Bone", [(s * 1.9, 1.6, 3.0), (s * 3.0, 3.2, 3.2), (s * 3.4, 4.8, 2.7)], [0.42, 0.28, 0.03], 5)
        for k in range(3):
            cyl("Spike", (s * 1.95, 0.6 + k * 0.7, 2.4 - k * 0.3), (s * (2.9 - k * 0.2), 1.6 + k * 0.8, 2.0 - k * 0.4), 0.26, 4, 0.03)

new("SeloCorrente")  # the bronze seal on his shackles: Khaz-Dorun's work, the Order's sign
cyl("Bronze", (0, -0.2, 0), (0, 0.2, 0), 1.6, 12)
with at((0, -0.28, 0)):
    order_sign("Brass", 1.15, 0, 0, 0.16)

new("EstacaCorrente")  # an iron post sunk in the basalt, 13 tall, spiked, a ring at 9.5 toward -Y
rock("Basalt", (0, 0, -0.3), (6.5, 6.0, 2.6), seed=3)
cyl("Iron", (0, 0, 0), (0, 0, 12), 1.15, 6, 0.9)
for z in (3.4, 7.4, 11.4):
    cyl("Iron", (0, 0, z), (0, 0, z + 0.8), 1.45, 6)
for k in range(3):
    a = TAU * k / 3 + 0.5
    cyl("Iron", (0, 0, 12), (math.cos(a) * 0.9, math.sin(a) * 0.9, 13.6), 0.4, 4, 0.03)
ring("Iron", (0, -1.5, 9.4), 0.95, 0.24, sides=12, rot=(0, math.pi / 2, 0))

new("EloGrosso")  # one link of the great chain, 3.4 long along X
ring("Iron", (0, 0, 0), 1.0, 0.3, sides=12, stretch=(1.42, 0.85), minor=6)


def basalt(seed, w, d, h0, h1, step=1.7):
    """six-sided columns side by side, stepped"""
    r = random.Random(seed)
    s = step
    ny, nx = int(d / (s * 0.87)) + 1, int(w / s) + 1
    for j in range(ny):
        for i in range(nx):
            x = (i + 0.5 * (j % 2)) * s - w / 2
            y = j * s * 0.87 - d / 2
            k = 1 - (x / w * 2) ** 2 * 0.55 - (y / d * 2) ** 2 * 0.3
            if k < 0.25 or r.random() < 0.07:
                continue
            h = (h0 + (h1 - h0) * r.random()) * k
            prism("Basalt", [(x + math.cos(TAU * (q + .5) / 6) * s * 0.575, y + math.sin(TAU * (q + .5) / 6) * s * 0.575) for q in range(6)], -0.4, h)


new("Basalto1")
basalt(1, 14, 7, 9, 18, 2.2)
new("Basalto2")
basalt(2, 18, 8, 14, 30, 2.6)
new("Basalto3")
basalt(3, 10, 7, 4, 10, 2.0)
new("BasaltoBaixo")  # one hex: stepping stones, low
basalt(5, 3.6, 3.4, 1.2, 3.0, 1.15)

new("PocaLava")  # one hex: a mouth of lava, a rim of rock
pts = [(math.cos(TAU * k / 11) * (1.55 + 0.25 * math.sin(k * 2.3)), math.sin(TAU * k / 11) * (1.5 + 0.25 * math.cos(k * 1.7))) for k in range(11)]
prism("Lava", pts, 0, 0.35)
for k in range(11):
    x, y = pts[k]
    rock("Basalt", (x * 1.22, y * 1.22, -0.1), (1.25, 1.1, 0.75 + 0.5 * (k % 3 == 0)), seed=k, sub=1, rot=k)

new("RioLava")  # a stretch of a lava stream, 10 long along X
b = [(x, 1.5 + 0.5 * math.sin(x * 0.9)) for x in [-5 + i for i in range(11)]]
prism("Lava", [(x, -y) for x, y in b] + [(x, y * 0.9 + 0.3 * math.sin(x)) for x, y in b[::-1]], 0, 0.22)
for i, (x, y) in enumerate(b):
    rock("Basalt", (x, -y - 0.35, -0.1), (1.6, 1.0, 0.7 + 0.4 * (i % 3 == 0)), seed=i, sub=1)
    rock("Basalt", (x + 0.4, y + 0.3, -0.1), (1.5, 1.0, 0.6 + 0.5 * (i % 4 == 1)), seed=i + 30, sub=1)

new("Costelas")  # what is left of an older dragon: ribs 11 tall
tube("Bone", [(0, -7, 0.3), (0, -2, 0.7), (0, 3, 0.7), (0, 8, 0.2)], [0.7, 0.95, 0.9, 0.5], 7)
for i in range(6):
    y = -6 + i * 2.4
    h = 10.5 - abs(i - 2.2) * 1.5
    for s in (-1, 1):
        if (i, s) == (4, 1):
            tube("Bone", [(0, y, 0.7), (s * 2.6, y, 2.2), (s * 3.4, y, 4.0)], [0.55, 0.45, 0.28], 6)
            continue
        tube("Bone", [(0, y, 0.7), (s * 2.8, y + 0.2, 2.2), (s * 4.2, y + 0.5, h * 0.55), (s * 3.1, y + 0.9, h * 0.88), (s * 1.0, y + 1.3, h)], [0.55, 0.5, 0.42, 0.3, 0.06], 6)

new("CranioDragao")  # an old skull, 6 long: two hexes along X (the snout toward -X)
with at((0, 0, 0), rot=(0, 0, 0)):
    box("Bone", (1.6, 0, 1.5), (2.8, 2.7, 2.2), taper=0.75)
    box("Bone", (-1.2, 0, 1.2), (3.6, 1.8, 1.2), taper=0.7)
    for s in (-1, 1):
        box("Hole", (0.9, s * 1.12, 1.75), (1.0, 0.5, 0.85))
        box("Hole", (-2.6, s * 0.4, 1.75), (0.5, 0.35, 0.2))
        tube("Bone", [(2.6, s * 1.0, 2.2), (4.0, s * 1.5, 2.9), (5.2, s * 1.4, 2.5)], [0.42, 0.3, 0.04], 6)
        for i in range(6):
            cyl("Bone", (-2.7 + i * 0.55, s * 0.82, 0.75), (-2.75 + i * 0.55, s * 0.88, 0.0), 0.17, 4, 0.03)
    box("Bone", (-0.6, 0, 0.2), (4.6, 1.5, 0.3))

new("CaixaEscamas")  # the hoods' crate of cut scales, a pincer on it
box("Plank", (0, 0, 0.8), (3.2, 2.2, 1.6))
for x in (-1.5, 1.5):
    box("Iron", (x, 0, 0.8), (0.25, 2.35, 1.7))
for i in range(12):
    box("Scale", (rng.uniform(-1.2, 1.2), rng.uniform(-0.7, 0.7), 1.65 + rng.uniform(0, 0.35)), (0.95, 1.1, 0.16), rot=(rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), rng.uniform(0, 3)), taper=0.7)
for i in range(4):
    box("Scale", (rng.uniform(-2.4, 2.4), rng.uniform(-2.0, -1.4), 0.1), (0.9, 1.1, 0.15), rot=(0, 0.1, rng.uniform(0, 3)), taper=0.7)

new("AltarOferta")  # the Order's stone: names in rows, one scratched out
rock("Basalt", (0, 0.4, -0.2), (6.4, 4.4, 1.6), seed=8)
box("Stone", (0, 0, 2.2), (4.4, 1.3, 4.4), taper=0.85, taper_y=1)
box("Dark", (0, -0.68, 2.0), (3.2, 0.14, 2.5))
for k in range(5):
    if k != 3:
        for i in range(2):
            box("Pale", (-0.7 + i * 1.45, -0.77, 2.95 - k * 0.48), (1.0 - 0.2 * ((k + i) % 2), 0.04, 0.16))
box("Pale", (-0.95, -0.77, 2.95 - 3 * 0.48), (0.3, 0.04, 0.2))
for t in (-0.25, 0.2, 0.05):
    box("Hole", (0.35, -0.78, 1.5 + t * 0.3), (2.0, 0.06, 0.09), rot=(0, t, 0))
with at((0, -0.72, 3.75)):
    order_sign("Brass", 0.5, 0, 0, 0.12)
box("Red", (1.4, -1.0, 0.95), (0.9, 0.5, 0.1), rot=(0.2, 0, 0.3))

finish("Ninho", cols=5)
