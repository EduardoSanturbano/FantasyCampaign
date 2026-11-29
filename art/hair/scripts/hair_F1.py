"""F1 "Lâmina": long, straight, heavy hair that widens into a triangle as it falls to the thighs.
Built from ~80 thin cupped strands radiating from the crown (anime-style hair modeling):
pointed bangs, face-framing locks, side locks routed behind the shoulders, three back layers
(outer ones shorter so the long tips show), a few flyaway wisps and an ahoge."""

import math
import random

rnd = random.Random("F1")
col = hair_collection("H_F1")
mat = MAT  # set by run_hair.py
D = math.radians

scalp("H_F1_Scalp", col, mat)

# --- Crown cover: short strands lying on the dome so it never shows ---------------------------
for i in range(12):
    phi = D(i * 30 + rnd.uniform(-8, 8))
    strand(f"H_F1_Top{i}", col, mat, fall_path(phi, theta0=0.04, leave=1.05, lift=0.02, tip_z=9),
           rnd.uniform(0.32, 0.4), cup=0.25, peak=0.3, taper_from=0.55, segs=8)

# --- Bangs: pointed, uneven, a slight part left of center ---------------------------------------
for i in range(11):
    phi = D(-36 + i * 7.2 + rnd.uniform(-2, 2))
    tip_z = 4.84 + 0.1 * abs(math.degrees(phi)) / 36 + rnd.uniform(-0.03, 0.04)
    lean = 0.06 if math.degrees(phi) > -5 else -0.06
    p0, p1, p2 = dome_point(0.22, phi, -0.04), dome_point(0.7, phi, 0.05), dome_point(1.12, phi, 0.08)
    tip = p2 + (p2 - p1).normalized() * 0.02
    tip.z, tip.x, tip.y = tip_z, p2.x + lean, p2.y - 0.05
    strand(f"H_F1_Bang{i}", col, mat, [p0, p1, p2, tip], rnd.uniform(0.2, 0.3),
           cup=0.35, peak=0.3, taper_from=0.4, segs=8)

# --- Face-framing locks: in front of the shoulders down to the chest ---------------------------
for s in (-1, 1):
    for k, (deg, tip_z, w) in enumerate(((42, 3.05, 0.34), (52, 3.45, 0.3), (61, 3.8, 0.26))):
        strand(f"H_F1_Frame{'L' if s < 0 else 'R'}{k}", col, mat,
               fall_path(D(s * deg), leave=1.3, lift=0.02 * k, tip_z=tip_z + rnd.uniform(-0.1, 0.1), front=True),
               w, cup=0.32, peak=0.3, taper_from=0.5, segs=12)

# --- Sides: over the ears, routed behind the shoulders --------------------------------------
for s in (-1, 1):
    for k in range(5):
        deg = 68 + k * 10 + rnd.uniform(-3, 3)
        strand(f"H_F1_Side{'L' if s < 0 else 'R'}{k}", col, mat,
               fall_path(D(s * deg), leave=1.55, lift=0.03 + 0.02 * (k % 2), tip_z=rnd.uniform(2.5, 3.3), flare=1.2),
               rnd.uniform(0.26, 0.34), cup=0.3, peak=0.25, taper_from=0.4, segs=12)

# --- Back: three layers; outer layers shorter so the long inner tips show (triangle silhouette)
for layer, (count, lift, lo, hi) in enumerate(((14, 0.0, 1.6, 2.0), (12, 0.05, 1.9, 2.4), (10, 0.1, 2.3, 2.9))):
    for i in range(count):
        deg = 115 + (250 - 115) * i / (count - 1) + rnd.uniform(-4, 4)
        strand(f"H_F1_Back{layer}_{i}", col, mat,
               fall_path(D(deg), leave=1.6, lift=lift, tip_z=rnd.uniform(lo, hi), flare=1.28),
               rnd.uniform(0.28, 0.4), cup=0.28, peak=0.3, taper_from=0.45 + rnd.uniform(-0.05, 0.05), segs=14)

# --- Flyaway wisps and an ahoge -------------------------------------------------------------
for i in range(4):
    phi = D(rnd.choice((-1, 1)) * rnd.uniform(20, 60))
    strand(f"H_F1_Wisp{i}", col, mat,
           fall_path(phi, theta0=0.3, leave=rnd.uniform(0.9, 1.15), lift=0.1, tip_z=9),
           0.16, cup=0.2, peak=0.3, taper_from=0.35, segs=8, curl=0.5)
strand("H_F1_Ahoge", col, mat, [(0, 0.05, 5.42), (0.02, -0.04, 5.7), (0.08, -0.26, 5.8), (0.14, -0.42, 5.68), (0.12, -0.44, 5.56)],
       0.09, cup=0.2, peak=0.2, taper_from=0.25, segs=10, out_hint=(0, 0, 1))
print("HAIR", len(col.objects), "objects")
