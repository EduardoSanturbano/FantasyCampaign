"""Wavy style, study W8: the side fringe ONE LOCK AT A TIME. Step 1: the lock next to the middle
locks (W7_S2h), with the middle fringe and the back. Uses W7_fringe.py with only this side lock.

    blender -b --python ../../../.claude/skills/roblox-anime-hair/kit/run_hair.py -- W8_side1.py W8 study
"""
from pathlib import Path

BUILD_SIDE = ["W7_S2h"]
exec(Path(r"C:/Users/Eduardo/Documents/FantasyCampaign/art/hair/wavy/W7_fringe.py").read_text(encoding="utf-8"))
