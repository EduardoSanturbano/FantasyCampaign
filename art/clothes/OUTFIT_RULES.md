# Outfit rules and checklist

Read this before designing or changing any outfit. Every rule here came from a mistake that
reached the game.

## Design (what the user asked for)

- Theme: **mercenaries** who meet in a tavern. Casual clothes with personality, not "adventurer gear"
  and not nobility. Each outfit gets its own character (suspenders → studious, herbalist, mage).
- About **3 close, muted period colors**. No bright or eccentric colors.
- No round parts. No decorative props (flowers, envelopes, pouches for show).
- Folds and depth, with a fabric texture (`fabric()` in clothing_lib2.py).
- **Shoulders always covered**: sleeves rise above the top of the arm.
- No two outfits sharing the same signature piece (two shoulder capes read as a "winter skin").
- Make outfits one at a time, from the user's reference images.

## Mobility rule (R6 swings: walk 74°, jump 64°, sit 90°)

- Below the waist, only **side panels** or **pieces attached to a leg** are allowed.
- Anything long that hangs from the Torso blocks the legs. Split it into one panel per leg (see F1 skirt).
- A piece that hangs from the Torso below the waist stops at the hip flare (about 0.35 below the torso).

## Geometry that leaks skin (check every time)

- **No surface may sit exactly on a body face.** Two coplanar faces flicker and the skin shows through.
  - Soles: bottom at -1.04 or lower (0.1 thick, offset -0.99), never flush at -1.00.
  - In general, keep at least 0.02 of clearance past every body face.
- **Leg pieces must be closed on top and rise above the leg** (top ≥ 1.02 in leg space).
  Mid-stride, the leg's top face turns toward the camera. Leg pieces with `open_top=True` expose it.
- Arm pieces: same rule at the shoulder (sleeves already rise above the arm).
- **Fold troughs must stay outside the body.** A piece's half-size minus its fold amplitudes and
  noise must still clear the body by ≥ 0.01, or skin pokes through as pale spots (M1's chest).
  The torso is 2 × 1, so body pieces need roughly ≥ 2.12 × 1.12 when they have 0.03 folds.
- Necklines cut with a boolean must stay shallow: the cutter's back face has to end inside the
  garment's front wall (in front of the body face), or the cut opens a hole onto the skin.
  Don't patch a hole with a plate; it lands on top of the collar.
- The hands and the head are the only skin meant to show.

**Automated:** `run_outfit.py` lifts any piece whose top ends within 0.03 of a body part's top face
to +0.045 (prints `LIFTED`). `audit_limbs.py` checks every built outfit; run it before uploading:
`blender -b casual_outfits.blend --python audit_limbs.py`, and all lines must say OK.
Collars and anything near the head: keep them out of the face (they clip into it). When unsure, leave the collar out.

## Pipeline checks before upload

1. `blender -b casual_outfits.blend --python run_outfit.py -- outfit_XX XX_Name`, then look at the sheet.
2. `blender -b casual_outfits.blend --python pose_check.py -- XX_Name 50` (and 74). Look for any
   skin on the legs, torso or arms mid-stride.
3. Feminine outfits are conformed to the hourglass torso; check the torso fit in the sheet.
4. Colors are authored in sRGB; `fabric()` converts them to linear. Don't bypass it.
5. Export: `export_outfit.py`. Anchors are 0.04-unit cubes; detail pieces must be bigger than 0.06
   on some axis or they get mistaken for anchors.

## Mythic archive

Outfits kept for later as rare/mythic rewards (not in the creator):
- **F4_Exile** (winter, fur collar): script `scripts/mythic_F4_Exile.py`, GLB and renders in `mythic/`,
  model asset 115819395290837, in-place copy at ServerStorage/ArchivedOutfits/F4_Exile.
- M3 Aristocrat (old design): `scripts/archive_aristocrat.py`.

## Getting it into Roblox

- New outfit: POST a Model asset, insert it, run the full import with `export/meta.lua`.
- Changed geometry only: PATCH the existing Model asset with the new GLB, insert it into
  ServerStorage, run `reimport_outfits.luau` in Edit mode (it keeps colors, slots and fabrics),
  then **save the place** (Outfits exist only in the place, not in git).
- Images can't be PATCHed: upload new ones and swap the IDs.
- Blender "Left" is R6 "Right"; no 180° turn is needed.
