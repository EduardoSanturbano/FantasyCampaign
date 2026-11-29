"""Grayscale strand texture shared by every hair (multiplied by the player's hair color in game).

An atlas of TONES columns. Each lock samples one column, so neighbouring locks differ in tone.
Inside a column, U runs around the lock's cross-section: the outer face (u 0..0.5) is lit in
the middle and darker at the edges (reads as a rounded lock); the inner face (u 0.5..1) is dark.
V runs root (0) -> tip (1): darker roots, a strong highlight band, lighter tips, fine strands.

    python art/hair/make_hair_texture.py
"""

from pathlib import Path

import numpy as np
from PIL import Image

TONES = (0.74, 0.86, 0.98, 1.1)  # keep in sync with hair_lib.TONES
COL_W, H = 128, 1024
rng = np.random.default_rng(7)
out = Path(__file__).parent / "export"
out.mkdir(exist_ok=True)

v = np.linspace(0, 1, H)[:, None]
u = np.linspace(0, 1, COL_W, endpoint=False)[None, :]
# across the lock: bright ridge on the outer face, dark edges and underside
outer = u < 0.5
ridge = np.where(outer, 0.62 + 0.5 * np.sin(np.pi * np.clip(u / 0.5, 0, 1)) ** 0.8, 0.5)

columns = []
for tone in TONES:
    strands = np.zeros(COL_W)
    x = 0
    while x < COL_W:
        w = int(rng.integers(2, 5))
        strands[x:x + w] = rng.normal(0.0, 0.08)
        x += w
    drift = (np.sin(v[:, 0] * 7 + rng.uniform(0, 6)) * 2).astype(int)
    lines = np.stack([np.roll(strands, d) for d in drift])
    root = 0.5 + 0.5 * np.clip(v / 0.2, 0, 1) ** 0.7
    sheen = 0.34 * np.exp(-((v - 0.2) / 0.045) ** 2) * outer * (0.6 + 3 * np.clip(lines, 0, None))
    tips = 0.14 * np.clip((v - 0.6) / 0.4, 0, 1) ** 1.4
    columns.append(np.clip(tone * ridge * (0.9 + lines) * root + sheen + tips, 0, 1))

img = np.concatenate(columns, axis=1)
Image.fromarray((img * 255).astype(np.uint8), "L").convert("RGB").save(out / "hair_strands.png")
print("saved", out / "hair_strands.png", img.shape)
