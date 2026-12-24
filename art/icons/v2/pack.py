"""Packs art/icons/v2/svg/*.svg (written by draw.py) into two atlases of 8 x 5 cells of 128 px, in
the same alphabetical order as src/shared/ActionIcons.luau: export/ActionIcons2D.png, and
export/ActionIcons2D_off.png, greyed, for the actions that can't be used now. Edge draws the SVGs."""
import subprocess, tempfile
from pathlib import Path
from PIL import Image, ImageEnhance

H = Path(__file__).resolve().parent
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
CELL, COLS, K = 128, 8, 4  # K: drawn larger, then reduced
icons = sorted((H / "svg").glob("*.svg"))
rows = -(-len(icons) // COLS)
S = CELL * K
imgs = "".join(f'<img src="{p.as_uri()}" style="position:absolute;left:{i % COLS * CELL}px;top:{i // COLS * CELL}px;width:{CELL}px;height:{CELL}px">' for i, p in enumerate(icons))
with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
    t = Path(t); (t / "a.html").write_text(f"<body style='margin:0'>{imgs}", encoding="utf-8")
    subprocess.run([EDGE, "--headless=new", f"--user-data-dir={t / 'e'}", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files", "--default-background-color=00000000",
                    f"--force-device-scale-factor={K}", f"--screenshot={t / 'a.png'}", f"--window-size={CELL * COLS},{CELL * rows}", (t / "a.html").as_uri()], check=True, capture_output=True)
    big = Image.open(t / "a.png").convert("RGBA").copy()
print(big.size, len(icons))
out = H.parent / "export"
atlas = big.resize((CELL * COLS, CELL * rows), Image.LANCZOS)
atlas.save(out / "ActionIcons2D.png")
a = atlas.getchannel("A")
off = ImageEnhance.Brightness(ImageEnhance.Color(atlas.convert("RGB")).enhance(0.15)).enhance(0.62).convert("RGBA")
off.putalpha(a); off.save(out / "ActionIcons2D_off.png")
