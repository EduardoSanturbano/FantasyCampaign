"""Wavy style, study W1: one back lock, thick (centre) and thin (edge) versions.
The approved lock now lives in the kit as wavy_back_lock() (notes.md, style B).

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- W1_back_lock.py W1 study
"""

wavy_back_lock(col, MAT, "W1_Thick", 180, 0.5, 2.0, 30, tone=2)   # centre: thick, rooted further back
wavy_back_lock(col, MAT, "W1_Thin", 142, 0.24, 2.3, 30, tone=3)   # edge: thin, a little shorter