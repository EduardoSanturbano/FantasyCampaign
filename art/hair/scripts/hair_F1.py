"""F1 "Lâmina": long, straight, heavy hair that widens into a triangle as it falls to the thighs.
Thin pointed bangs, three tapering ribbons framing each side of the face, side volume over the
ears, and a three-layer back mass of uneven locks over a continuous base sheet (no gaps).
Never wider than the torso, so swinging arms stay clear; the bottom flares away from the legs.
Every root starts buried inside the scalp dome so no lock end shows."""

import math
import random

rnd = random.Random("F1")
col = hair_collection("H_F1")
mat = MAT  # set by run_hair.py

scalp("H_F1_Scalp", col, mat)

# --- Crown: flat locks lying on the dome, radiating back from under the bangs ---------------
for i in range(10):
    u = -1 + 2 * i / 9
    lock(f"H_F1_Crown{i}", col, mat,
         [(u * 0.24, -0.1, 5.38), (u * 0.42, 0.32, 5.3), (u * 0.6, 0.7, 4.95), (u * 0.72, 0.84, 4.35)],
         0.3 + rnd.uniform(-0.04, 0.04), 0.05, swell=1.1, peak=0.4, taper_from=0.7, segs=12,
         out_hint=(u * 0.3, 0.4, 1))

# --- Bangs: thin pointed locks of uneven width and length, a slight part left of center --------
BANGS = [(-0.66, 4.98, 0.2), (-0.5, 4.88, 0.26), (-0.31, 4.84, 0.24), (-0.14, 4.92, 0.18), (0.02, 4.82, 0.26),
         (0.2, 4.87, 0.22), (0.38, 4.84, 0.26), (0.55, 4.92, 0.2), (0.68, 5.0, 0.16)]
for i, (x, tip_z, w) in enumerate(BANGS):
    lean = 0.07 if x > -0.14 else -0.07  # locks fall away from the part
    lock(f"H_F1_Bang{i}", col, mat,
         [(x * 0.4, 0.05, 5.4), (x * 0.64, -0.5, 5.26), (x * 0.86 + lean * 0.5, -0.77, 5.0), (x * 0.9 + lean, -0.81, tip_z)],
         w, 0.045, swell=1.15, peak=0.25, taper_from=0.35, taper_pow=1.1, segs=14, out_hint=(0, -1, 0.35))

# --- Face-framing ribbons: three per side, flat, tapering early, gentle S-curve ---------------
FRAME = [  # (root, path..., width)
    ([(0.38, -0.42, 5.22), (0.66, -0.73, 4.76), (0.71, -0.81, 4.2), (0.63, -0.83, 3.7), (0.67, -0.85, 3.08)], 0.25),
    ([(0.48, -0.3, 5.16), (0.77, -0.6, 4.62), (0.81, -0.75, 4.02), (0.74, -0.79, 3.5)], 0.19),
    ([(0.3, -0.5, 5.18), (0.56, -0.77, 4.82), (0.59, -0.83, 4.3), (0.53, -0.85, 3.84)], 0.14),
]
for s in (-1, 1):
    tag = "L" if s < 0 else "R"
    for k, (pts, w) in enumerate(FRAME):
        lock(f"H_F1_Frame{tag}{k}", col, mat, [(s * x, y, z) for x, y, z in pts], w, 0.045,
             swell=1.2, peak=0.15, taper_from=0.3, taper_pow=1.2, segs=18, out_hint=(s * 0.4, -1, 0))
    # side volume over the ear, joining the back mass
    lock(f"H_F1_Side{tag}", col, mat,
         [(s * 0.45, 0.05, 5.22), (s * 0.88, 0.05, 4.7), (s * 0.92, 0.45, 4.1), (s * 0.93, 0.8, 3.4), (s * 0.96, 0.9, 2.4)],
         0.4, 0.09, swell=1.25, peak=0.3, taper_from=0.55, segs=18, out_hint=(s, 0.3, 0))

# --- Base sheet: one continuous surface behind the locks, widening down the back --------------
lock("H_F1_Sheet", col, mat,
     [(0, 0.3, 5.05), (0, 0.8, 4.45), (0, 0.8, 3.9), (0, 0.9, 2.8), (0, 0.96, 2.0)],
     1.55, 0.05, swell=1.3, peak=0.9, taper_from=0.97, tip=0.85, segs=16, sides=8, out_hint=(0, 1, 0))


# --- Back mass: three layers of uneven locks; outer layers shorter so the long ones show ------
def back_layer(tag, count, y_off, length_bias):
    for i in range(count):
        u = -1 + 2 * i / (count - 1) + rnd.uniform(-0.04, 0.04)
        a = math.radians(u * 86)
        width = rnd.uniform(0.24, 0.44)
        tip_z = 1.7 + 0.12 * abs(u) + length_bias + rnd.uniform(-0.22, 0.22)
        pts = [(math.sin(a) * 0.42, math.cos(a) * 0.42, 5.08 - 0.1 * abs(u)),
               (math.sin(a) * 0.84, math.cos(a) * 0.82 + 0.04 + y_off, 4.55),
               (u * 0.84, 0.74 + y_off, 3.95),
               (u * 0.94, 0.84 + y_off, 2.9),
               (u * 1.0, 0.95 + y_off, tip_z)]
        lock(f"H_F1_{tag}{i}", col, mat, pts, width, rnd.uniform(0.06, 0.09),
             swell=1.3, peak=0.45, taper_from=0.62 + rnd.uniform(-0.06, 0.06), taper_pow=1.3,
             segs=20, out_hint=(u * 0.4, 1, 0))


back_layer("BackA", 13, 0.0, 0.0)
back_layer("BackB", 12, 0.06, 0.12)
back_layer("BackC", 9, 0.12, 0.3)
print("HAIR", len(col.objects), "objects")
