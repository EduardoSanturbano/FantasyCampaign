"""Grayscale strand texture shared by every hair (tinted by the player's hair color in game).

U runs across a lock (tileable), V runs root (0) -> tip (1). Not flat: individual strands with
their own brightness, darker roots, a soft sheen band, slightly lighter tips.

    python art/hair/make_hair_texture.py
"""

from pathlib import Path

import numpy as np
from PIL import Image

W, H = 512, 1024
rng = np.random.default_rng(7)
out = Path(__file__).parent / "export"
out.mkdir(exist_ok=True)

# Strands: random-width columns with their own brightness, wrapping horizontally (tileable).
col = np.zeros(W)
x = 0
while x < W:
    w = int(rng.integers(2, 6))
    col[x:x + w] = rng.normal(0.0, 0.09)
    x += w
col = (col + np.roll(col, 1) + np.roll(col, -1)) / 3  # soften strand edges

v = np.linspace(0, 1, H)[:, None]
# strands drift slightly along their length so they don't look ruled
drift = np.sin(v * 9 + rng.uniform(0, 6)) * 3
cols = np.stack([np.roll(col, int(d)) for d in drift[:, 0]])

base = 0.78 + cols
root = 0.55 + 0.45 * np.clip(v / 0.22, 0, 1) ** 0.8           # darker at the roots
sheen = 0.16 * np.exp(-((v - 0.2) / 0.06) ** 2)                 # soft highlight band near the crown
tips = 0.06 * np.clip((v - 0.7) / 0.3, 0, 1)                    # slightly lighter, thinner tips
img = np.clip(base * root + sheen + tips, 0, 1)

Image.fromarray((img * 255).astype(np.uint8), "L").convert("RGB").save(out / "hair_strands.png")
print("saved", out / "hair_strands.png")
