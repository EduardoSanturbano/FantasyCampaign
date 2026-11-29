"""Generates the shared, tileable fabric overlay textures used on every outfit in Roblox.

Each texture is black with partial transparency: in Roblox a MeshPart's Color shows through
the transparent pixels, so the texture only darkens the threads, fibers and grain and the
piece can take any color. Tiles are seamless (integer number of periods per tile) and cover
1 stud each (export_outfit.py uses a 1-stud cube projection).

Run: python art/clothes/make_fabric_textures.py  ->  art/clothes/export/fabric/<kind>.png
"""

import math
import random
from pathlib import Path

from PIL import Image

SIZE = 256
OUT = Path(__file__).resolve().parent / "export" / "fabric"   # inside the approved upload folder
OUT.mkdir(parents=True, exist_ok=True)


def value_noise(seed, cells):
    """Tileable smooth noise in [0, 1]."""
    rnd = random.Random(seed)
    grid = [[rnd.random() for _ in range(cells)] for _ in range(cells)]

    def sample(x, y):
        gx, gy = x * cells, y * cells
        x0, y0 = int(gx) % cells, int(gy) % cells
        x1, y1 = (x0 + 1) % cells, (y0 + 1) % cells
        tx, ty = gx - int(gx), gy - int(gy)
        tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
        a = grid[y0][x0] + (grid[y0][x1] - grid[y0][x0]) * tx
        b = grid[y1][x0] + (grid[y1][x1] - grid[y1][x0]) * tx
        return a + (b - a) * ty
    return sample


def make(kind, darkness):
    """darkness(u, v) -> 0..1, how much the color is darkened at that point."""
    img = Image.new("RGBA", (SIZE, SIZE))
    px = img.load()
    for y in range(SIZE):
        for x in range(SIZE):
            d = max(0.0, min(1.0, darkness(x / SIZE, y / SIZE)))
            px[x, y] = (0, 0, 0, round(d * 255))
    img.save(OUT / f"{kind}.png")
    print("saved", OUT / f"{kind}.png")


def weave(threads, depth, slub_seed, slub_cells, slub_amount, grain_amount):
    slub = value_noise(slub_seed, slub_cells)
    grain = value_noise(slub_seed + 1, 32)

    def f(u, v):
        warp = 0.5 + 0.5 * math.sin(2 * math.pi * threads * u)
        weft = 0.5 + 0.5 * math.sin(2 * math.pi * threads * v)
        cross = 1 - warp * weft            # dark between threads
        return depth * cross + slub_amount * slub(u, v) + grain_amount * grain(u, v) - 0.02
    return f


make("linen", weave(threads=24, depth=0.16, slub_seed=1, slub_cells=8, slub_amount=0.08, grain_amount=0.05))
make("wool", weave(threads=16, depth=0.11, slub_seed=2, slub_cells=6, slub_amount=0.12, grain_amount=0.08))
make("canvas", weave(threads=20, depth=0.14, slub_seed=3, slub_cells=8, slub_amount=0.09, grain_amount=0.06))

# Knit: vertical ribs
rib_noise = value_noise(4, 8)
make("knit", lambda u, v: 0.2 * (0.5 - 0.5 * math.cos(2 * math.pi * 10 * u)) + 0.08 * rib_noise(u, v))

# Leather: no threads, soft grain and creases
leather_a, leather_b = value_noise(5, 24), value_noise(6, 6)
make("leather", lambda u, v: 0.12 * leather_a(u, v) + 0.12 * leather_b(u, v) - 0.03)
