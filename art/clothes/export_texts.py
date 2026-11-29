"""Run inside Blender (blender -b casual_outfits.blend --python export_texts.py):
writes every outfit/library script stored in the .blend to art/clothes/scripts/."""

from pathlib import Path

import bpy

out = Path(bpy.data.filepath).parent / "scripts"
out.mkdir(exist_ok=True)
for text in bpy.data.texts:
    if text.name.startswith(("clothing_lib", "outfit_", "archive_", "render_sheet")):
        (out / f"{text.name}.py").write_text(text.as_string(), encoding="utf-8")
        print("exported", text.name)
