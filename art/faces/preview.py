"""Builds preview sheets from the rendered layers. Run after generate_faces.py.

- preview.png: every face (eyes in the first color) on three skin tones
- eyes.png: a few faces with each eye color
- beards.png: facial hair layers tinted with hair colors
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent
PNG = ROOT / "png"
TILE = 230
GAP = 14
BG = (18, 15, 14, 255)
GOLD = (186, 150, 92)
LABEL = (200, 190, 170)

SKINS = [(218, 180, 145), (160, 115, 80), (80, 54, 38)]
HAIR_TINTS = [(40, 33, 30), (110, 76, 48), (184, 92, 52)]
# Keep in sync with CharacterOptions.EyeColors.
EYE_COLORS = {
    "Preto": (34, 28, 26),
    "Marrom": (96, 62, 38),
    "Azul morto": (120, 140, 156),
    "Claro": (190, 184, 168),
    "Verde-acastanhado": (110, 112, 66),
}
FACES = ["M_Stoic", "M_Resolute", "M_Wanderer", "M_Youthful", "M_Keen", "M_Broad",
         "F_Serene", "F_Resolute", "F_Melancholic", "F_Bright", "F_Fox", "F_Gentle"]
BEARDS = ["Stubble", "Wanderer", "Goatee", "Moustache"]

font = ImageFont.truetype("georgia.ttf", 20)
small = ImageFont.truetype("georgia.ttf", 16)


def load(name):
    return Image.open(PNG / f"{name}.png").convert("RGBA")


def tinted(img: Image.Image, color) -> Image.Image:
    """Multiplies the layer by a color, like Decal.Color3 does in Roblox."""
    r, g, b, a = img.split()
    cr, cg, cb = color
    r = r.point(lambda v: v * cr // 255)
    g = g.point(lambda v: v * cg // 255)
    b = b.point(lambda v: v * cb // 255)
    return Image.merge("RGBA", (r, g, b, a))


def face_layers(name, eye_color):
    return [load(f"{name}_Base"), tinted(load(f"{name}_Iris"), eye_color), load(f"{name}_Ink")]


def tile(skin, layers) -> Image.Image:
    t = Image.new("RGBA", (TILE, TILE), skin + (255,))
    for layer in layers:
        t.alpha_composite(layer.resize((TILE, TILE), Image.LANCZOS))
    mask = Image.new("L", (TILE, TILE), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, TILE - 1, TILE - 1), radius=28, fill=255)
    out = Image.new("RGBA", (TILE, TILE), (0, 0, 0, 0))
    out.paste(t, (0, 0), mask)
    return out


def grid(title, column_labels, rows, path):
    cols = len(column_labels)
    width = GAP + cols * (TILE + GAP)
    height = 60 + 30 + len(rows) * (TILE + GAP)
    sheet = Image.new("RGBA", (width, height), BG)
    d = ImageDraw.Draw(sheet)
    d.text((GAP, 18), title, font=font, fill=GOLD)
    for c, text in enumerate(column_labels):
        d.text((GAP + c * (TILE + GAP), 60), text, font=small, fill=LABEL)
    y = 90
    for row in rows:
        for c, img in enumerate(row):
            sheet.alpha_composite(img, (GAP + c * (TILE + GAP), y))
        y += TILE + GAP
    sheet.convert("RGB").save(path)
    print("saved", path)


def main():
    first_eye = next(iter(EYE_COLORS.values()))
    grid("Rostos", FACES,
         [[tile(skin, face_layers(n, (96, 62, 38))) for n in FACES] for skin in SKINS],
         ROOT / "preview.png")

    striking = ["M_Fierce", "M_Mocking", "M_Cold", "M_Gloomy", "F_Warrior", "F_Mocking", "F_Sharp", "F_Cold"]
    eyes = list(EYE_COLORS.values())
    grid("Rostos marcantes", striking,
         [[tile(skin, face_layers(n, eyes[(i + r) % len(eyes)])) for i, n in enumerate(striking)]
          for r, skin in enumerate(SKINS[:2])],
         ROOT / "striking.png")

    sample = ["M_Stoic", "M_Youthful", "F_Serene", "F_Bright"]
    grid("Cores dos olhos", list(EYE_COLORS),
         [[tile(SKINS[0], face_layers(n, color)) for color in EYE_COLORS.values()] for n in sample],
         ROOT / "eyes.png")

    combos = [(b, f) for b in BEARDS for f in ("M_Stoic", "M_Youthful")]
    grid("Pelos faciais (tingidos com a cor do cabelo)", [f"{b} / {f[2:]}" for b, f in combos],
         [[tile(SKINS[r], face_layers(f, first_eye) + [tinted(load(f"Beard_{b}"), tint)]) for b, f in combos]
          for r, tint in enumerate(HAIR_TINTS)],
         ROOT / "beards.png")


if __name__ == "__main__":
    main()
