"""F1 "Lâmina": long, straight, heavy hair that widens into a triangle as it falls.
Pointed bangs above the brows, face-framing locks to the chest, a two-layer back mass to the
waist with a jagged line of tips. Never wider than the torso, so swinging arms stay clear.
Every root starts buried inside the scalp cap so no lock end shows."""

import math
import random

rnd = random.Random("F1")
col = hair_collection("H_F1")
mat = MAT  # set by run_hair.py

scalp("H_F1_Scalp", col, mat)

# --- Crown: locks lying on the cap, radiating back from under the bangs ---------------------
for i in range(9):
    u = -1 + 2 * i / 8
    lock(f"H_F1_Crown{i}", col, mat,
         [(u * 0.26, -0.05, 5.2), (u * 0.38, 0.3, 5.27), (u * 0.55, 0.64, 5.0), (u * 0.66, 0.76, 4.5)],
         0.28, 0.06, swell=1.1, taper_from=0.75, segs=12, out_hint=(u * 0.3, 0.3, 1))

# --- Bangs: seven wide locks, uneven lengths, a slight part left of center ---------------------
BANGS = [(-0.62, 4.98), (-0.42, 4.9), (-0.22, 4.86), (-0.04, 4.93), (0.16, 4.85), (0.38, 4.9), (0.6, 4.97)]
for i, (x, tip_z) in enumerate(BANGS):
    lean = 0.08 if x > -0.04 else -0.08  # locks fall away from the part
    lock(f"H_F1_Bang{i}", col, mat,
         [(x * 0.55, 0.0, 5.22), (x * 0.75, -0.42, 5.32), (x * 0.92 + lean * 0.5, -0.7, 5.12), (x * 0.95 + lean, -0.75, tip_z)],
         0.27, 0.07, swell=1.15, taper_from=0.6, segs=12, out_hint=(0, -1, 0.35))

# --- Face-framing locks: down past the cheeks to the chest, in front of the torso -------------
for s in (-1, 1):
    tag = "L" if s < 0 else "R"
    lock(f"H_F1_Frame{tag}0", col, mat,
         [(s * 0.42, -0.4, 5.12), (s * 0.68, -0.66, 4.7), (s * 0.68, -0.76, 4.0), (s * 0.65, -0.78, 3.5), (s * 0.62, -0.78, 3.2)],
         0.26, 0.1, swell=1.2, taper_from=0.7, segs=16, out_hint=(0, -1, 0))
    lock(f"H_F1_Frame{tag}1", col, mat,
         [(s * 0.5, -0.22, 5.1), (s * 0.8, -0.46, 4.6), (s * 0.82, -0.64, 3.95), (s * 0.8, -0.68, 3.6)],
         0.26, 0.1, swell=1.2, taper_from=0.65, segs=14, out_hint=(s * 0.7, -1, 0))
    # side volume over the ear, joining the back mass
    lock(f"H_F1_Side{tag}", col, mat,
         [(s * 0.45, 0.05, 5.15), (s * 0.82, 0.05, 4.7), (s * 0.86, 0.4, 4.15), (s * 0.86, 0.66, 3.6)],
         0.36, 0.12, swell=1.25, taper_from=0.7, segs=14, out_hint=(s, 0.2, 0))


# --- Back mass: two layers fanning from the head down the back into a triangle ---------------
def back_layer(tag, count, y_off, width, thick, length_bias):
    for i in range(count):
        u = -1 + 2 * i / (count - 1)
        a = math.radians(u * 88)
        root = (math.sin(a) * 0.4, math.cos(a) * 0.4, 5.05 - 0.1 * abs(u))
        crown = (math.sin(a) * 0.8, math.cos(a) * 0.78 + 0.04 + y_off, 4.55)
        nape = (u * 0.82, 0.68 + y_off, 3.95)
        mid = (u * 0.9, 0.72 + y_off, 3.1)
        tip_z = 2.25 + 0.22 * abs(u) + length_bias + rnd.uniform(-0.08, 0.08)
        bottom = (u * 0.98, 0.8 + y_off, tip_z)
        lock(f"H_F1_{tag}{i}", col, mat, [root, crown, nape, mid, bottom], width, thick,
             swell=1.3, taper_from=0.78, segs=18, out_hint=(u * 0.4, 1, 0))


back_layer("BackIn", 11, 0.0, 0.32, 0.1, 0.0)
back_layer("BackOut", 10, 0.09, 0.3, 0.1, 0.16)
print("HAIR", len(col.objects), "objects")
