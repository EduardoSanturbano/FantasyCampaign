---
name: roblox-anime-hair
description: Model anime-style hair for Roblox R6 characters in Blender, in code, with the techniques taught step by step by a human artist (folded-paper locks, blocks then segmenting, round silhouette, natural curvature). Use whenever the task is to create, change or review a hairstyle, a fringe/bangs, side locks, long hair, twin tails or any hair mesh for a Roblox character.
---

# Roblox anime hair

A toolkit and a process for building hair that keeps at least the quality level reached with the
user. Everything needed is in this folder:

- `notes.md`: **every rule learned, with the reason.** Read it fully before modeling. It is the
  memory of all the mistakes already made and corrected.
- `kit/hair_lib.py`: the library. Use the **approved builders** at the end of the file
  (`fringe`, `side_locks`, `long_back`, `root_cover`, `ref_lock`, `head_point`, `round_out`), not raw
  `strand()` calls with ad-hoc numbers.
- `kit/run_hair.py`: builds a hairstyle script on a standard R6 dummy (rounded Roblox head) and
  renders a preview sheet. Needs only Blender 4.2+.
- `examples/feminine_long_straight.py`: the first approved base hair.

## Run

```
cd <this skill folder>/examples
blender -b --python ../kit/run_hair.py -- my_style.py MyStyle          # full body views
blender -b --python ../kit/run_hair.py -- my_style.py MyStyle study    # close face/top/back views
```
Output: `out/<MyStyle>_sheet.png` (read it to look) and `out/<MyStyle>.blend`.
A style script just calls builders with `col` and `MAT`, e.g.:
```python
fringe(col, MAT, "Fringe", block=FRINGE_CALM_7)
side_locks(col, MAT, "Side", locks=SIDE_STRAIGHT)
long_back(col, MAT, "Back")
root_cover(col, MAT, "Root")
```

## Process (do not skip steps)

1. **Decide the character first**: straight or wavy, calm or messy, length. Every part must share
   it (a valid fringe and valid side locks can still clash).
2. **Symmetric** (left mirrors right) unless the user says otherwise.
3. Build **in small steps the user can check**: fringe, then side locks, then the long part, then
   the whole. Plan **blocks with a direction** before placing locks; all locks share one root at the
   top of the head.
4. After each step, render (`study` mode for close views, including **top and back**), **look at the
   sheet yourself**, fix obvious problems, then show the user and **wait for feedback**.
5. When the user corrects something, add the lesson to `notes.md` with the reason. Do not change
   parts the user approved unless asked; if you only notice a mismatch, ask.
6. Check at close range anything that looks off (tips, roots, gaps): crop or render a close camera
   instead of guessing; scale does not matter, the geometry is scale-independent.

## Quick rules (details and reasons in notes.md)

- Lock = a sheet of paper folded at ~115 degrees, thin, ~0.2 wide on a 1.2 head, rounded root,
  tapering from early; one crescent curve, never an S; the tip only continues the curve.
- Hair surface = a **round dome** around the head (the head is flat-topped; following it looks square).
- Long hair: one soft convex arc (swell, then close); full width until the last ~15%.
- Side hair may pass into the arm; do not bend it around the shoulder.
- Fringe: ~5 locks per block for feminine; more = messier; 7 orderly = calm masculine.
- Roblox limit: **20k triangles per mesh part**; split the hair into parts or lower `segs` if over.

## Bringing a hair into a Roblox game (not done in the reference project yet)

Join the hair objects, export GLB, upload as a Model (Open Cloud), insert it and parent it to the
character's Head as an Accessory (Handle welded to the Head). Color: the strand texture is
grayscale and meant to be multiplied by the player's hair color; test how to tint it in Studio
(SurfaceAppearance Color vs a black-alpha overlay on MeshPart.Color) before committing to one.
