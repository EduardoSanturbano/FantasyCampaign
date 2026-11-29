# Hair: what we learned

Lessons from studying hair with the user (anime-style Roblox hair, built in code in Blender).
Read before modeling any hair.

## The lock (the base of everything)
- The outline leaves a point and comes back to it: **rounded root**, never a square cut (`root_round`).
- Thick at the base, thinning toward the tip.
- **Never straight, and mostly a single curve: a crescent moon (C), not an S.** The tip may hook,
  but always continuing the same curve, never against the direction of travel. (The early S sketch
  was about "not straight", not about the S itself.)
- **No extra bend at the very end.** The tip just continues the lock's curve, with the curvature
  fading out; a last "closing hook" (leftover of the S idea) makes the tip look crooked.
- Side locks: a parenthesis-shaped crescent; even width, both edges curving the same way, the tip
  curling inward toward the face at the bottom. Not a V with one straight edge.
  They sit at the **front corners of the face** (~42 deg from centre), not on the sides of the head
  (`hair_L8.py`). The arc must be generous: a lock that comes forward toward the camera looks, in
  perspective, like it opens outward even when it comes back in slightly.
- A **bulge in the middle** of a side lock (out over the cheek, back in) reads as **wavy** hair. Right
  for wavy styles (the user likened L8 to a wavy anime heroine); **straight** hair keeps the curvature
  but without that mid bulge: one smooth arc.
- One or two side locks per side are both valid; two is just a different style.
- **Cross-section is a V-folded plank (chevron), not a round tube** (`chevron=0.45`): even thickness,
  a crease down the middle, sharp edges along the length. Round/cupped smooth sections look like
  toothpaste or modelling clay. (Source: the user's reference video of a hair artist using a Bezier
  curve with a V bevel profile.)
- Better still, the user's sketch: **a sheet of paper folded down the middle** (`fold=115`): two flat
  faces meeting at a ridge, thin and even, keeping its width like a strip, then closing to a point.
- With a fold, the wings slope back toward the head: place the ridge at least
  `half-width * sin((180 - fold) / 2) + 0.035` off the skin, measured on the real (rounded-square)
  head surface, or the lock sinks into the head (`hair_L6.py: profile_point`).
- Keep locks narrow (~0.2 on a 1.2 head) and taper from early (~20% of the length) so the change
  from wide to thin is gradual; a strip that stays wide and then closes fast looks abrupt.
- A lock that goes over the top and down the front must be **one continuous curve**; building the
  top part and the falling part separately leaves an "elbow" where they meet.
- The **thickness must taper with the width** and close at the tip. A constant thickness leaves a
  backward "fin" at every tip that looks folded/deformed wherever the tip hooks.
- The width direction must not flip between segments where a lock bends sharply (twisted tips).
- **Never bend a lock sideways (in its own plane) tighter than its half-width**: the inner edge folds
  over itself ("claw" tips). Hooks must be gentle and start only once the lock is already thin.
- Segments are spaced evenly by arc length (`_catmull` resamples); uneven spacing put sharp bends on
  too few segments. Working at a larger scale does not help: the geometry is scale-independent.

## Rule for now: symmetry
Build both sides mirrored (left = right). It keeps the design readable while we learn.

## Building a part (e.g. a fringe)
1. **Blocks first**: big masses that leave a shared root point (see `hair_L2.py`).
2. **Then segment** each block into locks: all start at the root, overlap, and their tips line up
   along the block's bottom edge; further out = longer and more swept.
3. Plan a **direction** per block before placing locks; a fringe without blocks looks short and messy
   ("cut at 3 a.m.").

## How many locks per block (personality)
- **Feminine: about 5 locks per block** (recommended starting point).
- More locks give freedom for **messy** looks: good for masculine hair, and feminine depending on style.
- Fewer, orderly locks read calm and composed.
- Reference: `hair_L7.py` (7 per block, orderly, tips at eye level) was judged **100% right as a calm,
  serene masculine fringe**. Its height is the reference for that personality.

## Long hair (back)
- Back locks are wider and leave points close together at the crown; each follows the head to
  the nape, then falls in **one soft convex arc**: the natural curve of hair, swelling slightly
  outward around the shoulders and closing gently toward the end (an elongated oval silhouette).
  No S anywhere. **The narrowing (taper) stays at the tips.** (An earlier "curvature only at the
  tips" made the fall rigidly straight; the user corrected it: the whole lock curves, only the
  *width reduction* lives at the tips.)
- Hair at the sides may **pass into the arm**; routing it around the shoulder distorts the hairstyle
  and leaves gaps.
- **Plan the whole head together**: every lock (fringe, side, back) leaves one shared root at the top.
  Building parts separately with their own roots made the top messy.
- **The hair's outer surface is a round dome, not the head's shape.** The Roblox head is a flat-topped
  rounded square, so hair at a constant distance from it (even with extra volume) inherits a
  **square** silhouette. Place the top and side locks exactly on an ellipsoid enclosing the head
  (`hair_L9.py: round_out`, radii ~0.78/0.8/0.76 around z 4.6): round outline, more lift at the
  corners, and it also closes gaps there.
- Side locks of the front can be widened to cover the band between the fringe and the hair over
  the ears (holes seen from the top).
- **Keep full width almost to the end** (taper only in the last ~15%): narrowing early makes the
  hair look thin and lose volume too soon.
- Long straight feminine (Akame-style) goes past the waist, to the top of the thighs.
- When the user only points out a mismatch, do not change approved parts on your own; ask first.

## Reference study: long wavy, voluminous, asymmetric (catalog hair, user's analysis)
Not yet practised; these contradict some "straight style" rules on purpose, because the style differs.
- Mostly one color in the catalog (the Teto texture is the exception); movement and shape carry it.
- **Lots of movement**: waves all along, especially in the back.
- **Asymmetric**: the fringe is split into 3 pieces; side locks of different lengths.
- From the top: the hair leaves a **root line (a part line), not a single point**; the fold is
  **wider (less folded)**; **centre locks are much thicker** than the ones at the edges.
- From the side: the hair **contours the elbow space** (respects it instead of passing through);
  from about half of the back length on, the locks gain an **S movement** (wavy style only).
- From the back: **tips end at different heights** (movement); the split down the middle of the back
  makes the S shapes clearly visible.
- Practised (`art/hair/wavy/W1_back_lock.py`): back lock with fold ~150, thick centre (~0.5) and thin
  edge (~0.24) versions, soft arc in the upper half, one S over the lower half. Wide locks need a long
  rounded root (`root_round` ~0.12) or the root looks like a square cap. **The centre back lock (on
  the axis, not from the sides of the root line) must stay symmetric** and still show the S from the
  back: its **edges undulate as mirror images** (`strand(..., edge_wave=0.32, edge_wave_from=0.5)`,
  width swelling and pinching), plus a wave in depth seen from the side. A depth-only wave looked flat
  and straight from the back. Off-axis locks wave sideways.
- Wavy back lock roots start **further back** (behind the top, ~30 deg from the crown) and open
  in a **V** (`root_v=True`: straight sides from the point, like an arrow tip), not a rounded U.
- The depth wave must be **big enough to push out past the head's outline**, so the S reads from the
  top too (the reference shows stacked V bands from above).
- **Curvature/waves and shortening (taper) are different things**: keep the taper only at the very
  end (~last 12%) even on wavy locks.
- Wavy back lock from the back = **a peanut over the WHOLE lock**: rounded from the root to the tip,
  two lobes, and the **waist at exactly half of the lock's length** (head part included; computed
  from the real lengths). **The S begins at the waist.** Use `strand(..., width_profile=peanut)`
  (`peanut(t) = sin(pi t)^0.55 * (1 - 0.34 exp(-((t-0.5)/0.11)^2))`). Seen from the side, from the waist the lock goes out, comes back in, and
  the tip flicks outward at the very end (`W1_back_lock.py`: `dip` at the pinch, path `s` + `flick`).
- (Earlier attempt, superseded for the centre lock:) **the wavy S as a SHIFT that keeps the space gained**, not a wave that swells and returns: a smooth
  step sideways (or in depth), after a small opposite dip where it begins, with the width barely
  changing. The narrowing starts where the S starts and follows an S profile (`taper_s=True`, `dip`),
  so the **tip closes inside the S** instead of stretching out after it.
- **Use the user's per-view analysis as a checklist for each part** (top / side / back / front) and
  state which items a step covers and which wait for a later step.

## Coherence
- Every part of one hairstyle must share the same character: **straight vs wavy, calm vs messy**.
  Valid parts can clash: the calm straight L7 fringe and the wavy L8 side locks are each fine but
  do not go together. Decide the hairstyle's character first, then build every block in it.

## Surfaces
- Where hair is combed flat (the top of the head into tail roots), use **one continuous grooved
  sheet**, not many locks converging on one point. Converging locks cross, look like shingles and
  flicker.
- Overlapping layers need a small height offset, or they z-fight.
- Recalculate normals outward on generated sheets.

## Shape and color
- Volume and silhouette are the hair's identity (no physics): puffy, rounded, bigger than the head.
- Not one flat color: per-lock tones (4-column atlas), lock shading light in the middle and dark at
  the edges, darker inner layers, a highlight band, lighter tips (`make_hair_texture.py`).
- Long hair never wider than the torso (arms swing beside it).

## Process
- Preview on a **round** Roblox head (`run_hair.py` swaps the cube), so wrong locks stand out.
- Study mode: `blender -b art/clothes/casual_outfits.blend --python art/hair/run_hair.py -- hair_X H_X F study`
  then `python art/hair/make_hair_sheet.py H_X study` (close face views).
- Work in small steps the user can check: one lock, then one block, then one part.
