# Hair: what we learned (style catalog)

Everything the user taught, step by step, so any hairstyle here can be **replicated** without
repeating the mistakes. Read it fully before modeling hair.

How this file is organised:
1. **General principles**: valid for every style.
2. **Style catalog**: one section per style, each with its **recipe** (what to do, with numbers and
   the kit function) and its **path** (what was tried, what went wrong, and why). Styles never
   cancel each other: they are options in a repertoire. Rules that contradict between styles are
   on purpose; follow the section of the style being built.
3. **Process**: how to work with the user.

When a new lesson arrives, add it to the right section with the reason, and record the failed
attempt in the style's "path" (a superseded idea is still useful: it says what not to do).

---------------------------------------------------------------------------------------------------

## 1. General principles (every style)

### The lock
- A lock leaves a point and closes back to a point: the root is never a square cut.
- **Cross-section: a sheet of paper folded down the middle** (`fold` degrees between the two faces),
  thin and even, ridge facing out, sharp edges along the length. Not a round tube or a cupped smooth
  section: those look like toothpaste or modelling clay. (Source: the user's reference video of a
  hair artist using a Bezier curve with a V bevel profile, and the user's folded-paper sketch.)
  - Straight style: `fold=115`. Wavy style: `fold=150` (less folded).
- The folded wings slope back toward the head: place the ridge at least
  `half-width * sin((180 - fold) / 2) + 0.035` off the skin (`wing_gap()`), measured on the real
  head surface (`head_point()`), or the lock sinks into the head.
- **Never straight.** The curve depends on the style (crescent for straight locks; S from the waist
  for wavy back locks). In every style the tip **continues the lock's movement**: no extra bend at
  the very end, never a hook against the direction of travel.
- **Curvature and shortening are different things.** The narrowing (taper) has its own place
  (style-specific), independent of where the lock curves.
- The thickness tapers with the width and closes at the tip (a constant thickness left a backward
  "fin" that looked folded wherever the tip hooks).
- Never bend a lock sideways (in its own plane) tighter than its half-width: the inner edge folds
  over itself ("claw" tips). The width direction must not flip between segments.
- Segments are spaced evenly by arc length (`_catmull` resamples). Scale does not matter: the
  geometry is scale-independent; check problems with close-up renders instead.
- Wide locks need a long opening at the root; a short one looks like a square cap on the head.

### The head and the silhouette
- The Roblox R6 head is **round in plan and a flat-topped rounded square in profile**. Preview on it
  (the kit builds it), never on a cube.
- **The hair's outer surface is a round dome, not the head's shape** (`round_out()`): hair at a
  constant distance from the head inherits a square silhouette.
- Volume and silhouette are the hair's identity (no physics).
- Plan the whole head together; parts built separately with their own roots make the top messy.
- Overlapping layers need small height offsets (z-fighting); generated sheets need outward normals.
- Where hair is combed flat (e.g. into twin-tail roots), use one continuous grooved sheet, not many
  locks converging on one point (they cross and look like shingles).

### Character and coherence
- Decide the character first: **straight or wavy, calm or messy, length**. Every part of one
  hairstyle must share it (a calm straight fringe and wavy side locks are each valid but clash).
- Locks per block set the personality: ~5 per block is the feminine starting point; more locks give
  freedom for messy looks; few orderly locks read calm.

### Color
- In the catalog most hairs are one color; movement and shape carry them (the Teto texture is the
  exception). The kit's grayscale strand texture has 4 tone columns, light ridge and dark edges per
  lock, darker inner layers, a highlight band and lighter tips; in game it is multiplied by the
  player's hair color.

### Roblox
- Limit: **20k triangles per mesh part**. Split the hair into parts or lower `segs` when over.

---------------------------------------------------------------------------------------------------

## 2. Style catalog

### Style A: straight, long, calm (APPROVED; "nice for 2022")
Kit: `fringe()`, `side_locks()`, `long_back()`, `root_cover()`. Example: `examples/feminine_long_straight.py`.

**Recipe**
- Lock: `fold=115`, ~0.2 wide on the 1.2 head, tapering from early (~20%) so the change is gradual.
  One crescent curve whose curvature fades toward the tip.
- Symmetric (left mirrors right).
- **Fringe** (`FRINGE_CALM_7`): blocks first, then segment. Two mirrored blocks leave the centre
  part and sweep outward; inside each block the locks go in order (inner ones shorter near the
  part, outer ones longer and more swept), tips lined up along the block's bottom edge, at eye
  level. 7 orderly locks per block = the calm masculine fringe (judged 100% right).
- **Side locks** at the **front corners of the face** (~42 deg from centre), not the sides of the head.
  Wavy variant (`SIDE_WAVY`): a parenthesis arc with a bulge over the cheek, coming back in at the
  chin. Straight variant (`SIDE_STRAIGHT`): one smooth arc, no bulge. 1 or 2 per side are both valid.
  Widen them (~0.3) to cover the band between the fringe and the hair over the ears.
- **Long back** (`long_back()`): wider locks (~0.32) from one shared root at the top, on the round
  dome, then **one soft convex arc**: swelling slightly around the shoulders and closing toward
  the end (oval silhouette). **Full width almost to the end** (taper only in the last ~15%). Hair
  over the ears falls in its own direction and **may pass into the arm**. Long: past the waist, to
  the top of the thighs (Akame-style).
- `root_cover()` closes the slit between the fringe roots and the back roots.

**Path (what went wrong on the way)**
- First tries: thick round tubes, a boxy scalp cap, everything one color, short hair: "segmented",
  "solid cylinders", "square on top".
- An early S sketch was over-read: the point was "not straight"; locks became S-shaped. Fixed to
  crescents; tips hooking backwards removed.
- Fringe built without blocks looked "cut at 3 a.m."; blocks with a direction fixed it.
- Locks built as an over-the-top part plus a falling part met at an "elbow": make one curve.
- Tips deformed: constant thickness ("fin"), then in-plane bends tighter than the half-width
  ("claw"); fixed by tapering the thickness, even spacing and gentle late hooks.
- "Curvature only at the tips" made the long hair rigidly straight; the user meant the *taper*
  lives at the tips, while the whole lock curves.
- Constant extra volume made the silhouette square; projecting onto the round dome fixed it.
- Routing hair around the shoulder distorted the shape and left gaps; let it pass into the arm.

### Style B: long, wavy, voluminous, asymmetric (IN PROGRESS)
Reference: a catalog hair analysed by the user. Use this analysis as a **checklist per view**:
- **Front**: lots of movement, waves all along, especially at the back. Fringe split into **3
  pieces**, **not symmetric**; side locks of **different lengths**.
- **Top**: the hair leaves a **root line (a part line), not a point**; the fold is **wider**;
  **centre locks much thicker** than the edge ones.
- **Side**: the hair **contours the elbow space** (respects it, does not pass through); from about half
  of the back length the locks gain an **S movement**.
- **Back**: **tips end at different heights**; the split down the middle shows the S clearly.

**Approved so far: the back lock** (kit: `wavy_back_lock(col, mat, name, phi, width, tip_z, root_theta)`;
study `art/hair/wavy/W1_back_lock.py`)
- `fold=150`. Centre lock thick (~0.5), edge locks thin (~0.24) and a little shorter.
- **Root further back** (~30 deg behind the crown, not at the top centre), opening from a point in a
  **V** (like an arrow tip), not a rounded U (`root_v=True` for edge locks; the centre lock's peanut
  profile also starts from a point).
- Over the round dome, then the soft arc of the fall.
- **Centre lock (on the axis) = a peanut over the WHOLE lock** seen from the back: rounded from the
  root to the tip, two lobes, and the **waist at exactly half of the lock's length** (head part
  included, computed from the real lengths). `strand(..., width_profile=peanut)` with
  `peanut(t) = sin(pi t)^0.55 * (1 - 0.34 exp(-((t - 0.5) / 0.11)^2))`.
- **The S begins at the waist.** The centre lock stays **symmetric**: its S runs **in depth** (seen from
  the side): from the waist it goes out (away from the back), comes back in, and the **tip flicks
  outward** at the very end. The depth movement must be big enough to read past the head outline.
- **The S moves the hair without thickening it, and the space gained is not lost** (the lock does not
  snap back to its old line and widen to compensate). Edge locks (off the axis) do it sideways: a
  small opposite **dip** where the S begins, then the move toward the centre, keeping the space
  gained, with the tip closing inside the movement.
- **Taper only at the very end** (~last 12%) on the edge locks; the centre lock's taper is the end of
  its peanut.

**Path (what went wrong on the way)**
- A full S wave over the lower half on every lock: the centre lock drifted sideways and broke the
  symmetry. Moving its wave to depth only: symmetric, but **flat and straight from the back**.
- Mirrored edge waves (width swelling and pinching): visible from the back, but the lock "thickened
  and went back to the normal fall"; the model's S does not thicken.
- Taper tied to the start of the S: the lock **shortened too early** ("curvature and shortening are
  different things").
- A waist only in the lower half: the peanut has to span root to tip, waist at the exact middle;
  fixing the middle fixed the rest.
- Roots at the top centre and rounded (U): wrong; further back and V.

**The whole back** (study `art/hair/wavy/W2_back.py`)
- **The centre lock is completely different from the others**: it is the approved lock above (V root
  further back). **The other locks come out of a LINE: the CENTRE line of the head, running front to
  back down the middle** (seen from above, like a part; the user drew it over our top view: "ISSO é
  uma linha"). Each lock starts at its own point on that line and goes sideways and down over the
  dome to its position.
- **Seen from above the other locks are STRAIGHT, PARALLEL BANDS side by side** (the reference's
  straight green lines): each pair starts on the line and goes sideways and a little back in a
  straight line (plan path straight: `dome_z()` keeps it on the dome without bending it), all at the
  same heading (`HEADING 116`). Uniform-width strips only tile when parallel: fanned rays opened
  gaps toward the edge. Spacing along the line = width / sin(heading), a bit tighter (x0.88) because
  the bands meet the head's edge at a slant and need more cover when they turn down. **No band
  overlaps another**; each starts a little sunk (`-0.03` at the root: the small depression where it
  begins), so the bands read as steps.
- **The root is a CUT, not a thin start** (the user's "corte / encaixe" sketch): the lock has its full
  width from the very start. Build it starting past the line, then cut it along the line (bisect at the
  plane x = 0, `cut_at_line`); the cut edges of the left and right locks fit edge to edge on the line.
- **The locks WIDEN as they fall, exactly as much as needed to complete each other** (the user marked
  one lock on the reference: narrow where it leaves the head, widest right before the shortening). Do
  NOT widen by a fixed factor: that put one lock inside another and swallowed the centre lock. Build
  the hanging hair as ONE sheet (`Sheet` in `W2_back.py`): at each height a curve around the back
  whose middle sits on the centre lock's ridge (so it follows the centre's depth S), pushed behind
  the body below the head; the centre lock keeps its own real width (measured from its mesh); the rest
  of the curve out to `PHI_OUT` is split among the other locks in proportion to their widths. Each
  lock's width at each height = its slot (+4%), blended from its own width as it leaves the head; the
  tip shortening then separates them. Measure the spans (angles per height) to check: neighbours
  should meet with ~1 deg overlap.
- **Glued while hanging**: after leaving the head each lock slides to its place in the hanging sheet
  (`hang_phi`, edge to edge around the back with ~20% overlap, since the folded wings leave slits), and
  the space is gained in a SHARED direction (mostly back, a little outward): radial pushes fanned the
  locks apart along their length. Only the tips separate (taper + flick).
- **Crown pair** (the bigger V around the centre lock's small one): straight locks from the crown,
  beside the centre lock, heading back (`CROWN`: y 0.4, heading 142, width 0.42). Then the bands,
  thickest next to the crown (0.28 down to 0.21).
- **Check with a matte render** (`art/hair/wavy/check_views.py`: no gloss): reflections hid the band
  edges and steps.
- **Only the centre lock is a peanut. The other locks are STRAIGHT**: uniform width along the whole
  lock (each its own width: thick in the middle, thinner outward), still with the wave that gains
  space, and shortening only at the tip (`straight_profile`: root opening 10%, full width, taper in
  the last ~16%). Repeating the peanut makes the locks slide into each other.
- **The whole hair is glued together and separates only where the tips shorten.** The S sits at the
  same heights for every lock (`S_TOP 3.8`, `S_LEN 1.75`, about the centre lock's waist down), so the
  locks wave in step as one mass; only the tips (taper + flick) come apart.
- **Space gained must be visible from above**: the S moves the lower part outward AND back (behind
  the arm) and keeps it (`gain - back swing + tip flick`, wave ~0.34 on the pairs, 0.38 on the centre
  lock's depth S), so from the top you see the lower hair further out than the upper hair.
- Each keeps the approved movement (waist at half, S from the waist, tip flick). Tips at different
  heights, not mirrored.
- Path (misread three times before getting it): (1) part line, but every lock fanned from the back end
  and the centre lock was treated like the others; (2) an arc around the head at a constant angle (a
  U / half moon from above); (3) a straight segment ACROSS the head (still read as a half moon). The
  line runs front to back. Read the user's sketches literally and check the top view against them.
  Then the roots were all at the same depth, jammed inside each other with no size order, and the
  S gained too little space (invisible from above). Then every lock was a copy of the centre
  peanut, each with its own S: they slid into each other and looked loose (the user's "estranheza").
  Then the roots still came out one inside the other on the line and the locks curved over the top
  (radial paths over the dome); the user drew straight green lines over the reference. Then the
  bands started thin (a root opening) instead of cut, and the hanging locks spread apart along their
  length (each gained space in its own radial direction).

**New approach: build the back by GLUING, one lock at a time** (study `art/hair/wavy/W3_glued.py`).
The whole-sheet solve (W2) left many segments incomplete. Instead: the back (centre) lock first; then
ONE lock on each side glued to it; then the next ones glued to those, outward. A glued lock's inner
edge follows the REAL edge of its neighbour, measured from the neighbour's mesh at every height
(`Edge`: outermost vertex per height, plus the direction from the section's middle to that edge, so
the new lock continues the neighbour's cross-section); it joins right after leaving the head
(`smooth(f / 0.18)`), widens toward the tip (widest before the shortening) and only
separates where the tips shorten. **The neighbours are never wider than the back lock**; the back
lock is the widest (0.62 in W3): a glued lock is at most `cap` 0.8 of its neighbour's width at each
height (so it also follows the back lock's peanut). **Smooth everything measured**: the raw edge jumps from vertex to
vertex (the mesh is faceted) and a glued lock copied that as a trembling outline (the user saw it in
Blender). Measure every 0.02, average the edge along the height (`smooth_list`, 3 passes), relax the
lock's path (Laplacian, including the joint where it leaves the head) and its width table. Check in
gray solid shading like Blender's viewport (`art/hair/wavy/check_solid.py`): textures hide wobbles, from 0.36 widening only to 1.15x. Over the head it keeps the W2 rules (root cut on the line,
straight band, depression where it begins).

**The whole back by gluing** (`W3_glued.py`, `PAIRS`): pairs outward, each glued to the previous
pair's measured edge; widths 0.36 -> 0.22 (cap 0.8 of the neighbour, the neighbour's width taken as
its widest so far going down, so its own tip does not squeeze the next lock); tips a little shorter
outward and uneven, not mirrored (a lock ending below its neighbour would lose its edge).
- **Keep the hang behind the body.** Each lock continues its neighbour's fold, which slopes slightly
  inward: the curl adds up pair after pair until the outer locks enter the torso and the arms. Floor
  below the head: `y >= 0.62 + half-width * |slant| + 0.04`, reached gradually from the head down to
  the shoulder (an abrupt floor left bumps at the shoulders). Check with a vertex count inside the
  torso/arm boxes (0 everywhere).
- Tried: making each glued lock face away from the sheet (kit `out_hint` now takes a function) instead
  of away from the head: it twisted the joints at the head and pulled the strips apart. Back to the
  default facing.
- **The shoulder** (the user's sketch on the reference): of the five locks on each side, the **most
  forward one joins the SIDE lock**: it is NOT glued to the next one (it breaks the uniformity on
  purpose), crosses the head like the other bands, then falls **in front of the shoulder** and narrows
  to a point (full width at the cut, narrowing from ~35% of its length), ending around the chest
  (`front_lock`). The **second** goes back and contours the shoulder, glued to the back sheet. The
  distance between the two is the room for the shoulder. Front view: `art/hair/wavy/check_front.py`.
- **The first and second stay together down the side of the head** and separate only at the shoulder
  (`split_z` ~4.36): the first leaves the second over the top of the shoulder, to the front.
- **The back must not reach the front of the head** (that room belongs to the fringe): thinner side
  locks, the 5th about half of the first (0.32, 0.26, 0.22, 0.19, 0.16), so the line of roots ends
  further back. Smooth the joint where each lock leaves the head over more points (blend `f/0.3`,
  relax the last 5 head points, 60 passes).
- **Smoothing must stay on the dome.** Plain smoothing cuts the corner where a lock wraps over the
  round head: that stretch sank under the scalp and the sides of the head looked bare. Alternate
  short smoothing with pushing points back out onto the hair dome (`relax_on_dome`).
- **The second lock has more physics: it FALLS** straight down the side of the head (gravity) and only
  near the shoulder curves back around it to join the others (`drop_z` 4.42, turn finished by z 4.06,
  just above the shoulder; the floor behind the body follows the same ramp). Gluing it back right
  after leaving the head looked stiff. Close side view: `art/hair/wavy/check_side_close.py`.

**Rebuilt from the back lock on EXACT edges** (study `art/hair/wavy/W4_rebuild.py`, the current one).
- Glue to the neighbour's edge taken from its own RINGS (each ring of a folded lock is: left edge,
  ridge, right edge; read them before the cut), not measured from the mesh by height bins: on narrow,
  turning locks the bins picked the wrong edge and gaps opened between locks after they were thinned.
  The outer edge is the one further out on that side and further forward.
- The new lock's ridge = neighbour's edge + half its width along the neighbour's surface (`cos` of
  the wing slope) + up the wing (`sin`): its inner edge lands exactly on the neighbour's edge.
- **Above the shoulder the sheet wraps AROUND the head** (each lock placed by angle around the
  vertical axis at the neighbour's radius), so the side locks hang down the sides of the head; **from
  the shoulder down it continues flat behind the back**. Continuing the surface flat everywhere
  would leave the side locks floating behind the head.
- **Gravity, the user's drawing on the reference**: the side locks fall straight down the side of the
  head and curve back only over the shoulder (`SHOULDER_TURN` 4.28 -> 4.04; behind the body by the
  top of the torso). The 1st stays with the 2nd and goes over the shoulder to the front.
- My W3 "second lock falls" change looked like nothing changed: the glue chain still pulled the
  whole side back right after the head. The fix had to be in the sheet (wrap around the head), not in
  one lock.

**Rejected, reverted: W4 "section surface with slots"** (commit 011b9bb). One curve per height with
each lock in an arc-length slot, locks facing the surface: the numbers looked good (gaps ~0.01), but
it changed the whole look of the back for the worse and I reworked the 1st lock more than the 2nd,
which was the one the user asked about. W4 is back to the exact-edge version (499ec42).
Lessons: change only what the user points at (here: the 2nd lock's fall and the abrupt S); do not
rebuild a part the user did not question; judge by the look, not only by measurements.

**W4: the 2nd lock stays straight longer** (`straight=0.15`, asked twice: 0.09 then more: it keeps falling straight down
from where it leaves the head before joining the others, then goes over the shoulder as before).
The 1st is built from the original 2nd's edge, so it does not change.
- Rejected before it (commit bc19a69): a rebuilt "falling" 2nd with a new band direction and a
  hand-made path over the shoulder: "clearly wrong". The user asked for ONE thing (keep the straight
  start a bit longer); do exactly that, as a small parameter on what already exists.

**W4: the SEAM** (snap edges like an artist pulling vertices). Widening locks did not guarantee they
touch: the folded edges never land where they are aimed (spaces, or overlaps again). Instead, after
all locks are built and BEFORE the root cut (which reorders vertices), each of the four locks after
the back one (not the 1st) has its INNER edge vertices (outer face + thickness twin) moved onto the
previous lock's OUTER edge (the first one onto the back lock's edge).
- **The seam is for hiding the scalp: STRONG AT THE ROOTS, fading out by ~60% of the lock** (`seam`:
  full to t 0.3, gone by t 0.6). My first version did the opposite (from below the head down to the
  shortening): it missed the roots and, near the bottom, distorted the 2nd lock's end.
- Match edges by NEAREST POINT on the neighbour's edge polyline, not by height: over the head the
  bands run sideways, so height does not tell which points face each other. Never drag from far
  (fade out beyond 0.15).
- Scalp check: `check_scalp_W4.py` (head red, 2nd lock blue): any red between locks is bare scalp.
- **The 2nd lock's seam holds longer and reaches further** (`reach` 0.45, `hold` 0.5): it falls
  straight for a while, further from the 3rd, so with the normal seam (reach 0.15, fading from 30% of
  the lock) it let go of the 3rd too early. Same rule (strong on top, fading below), just later.
- **Smooth LINES last**: the seam (moving edge vertices) and the floor behind the body (a hard clamp)
  left small sharp ripples along the edges. The floor is now a soft maximum, and after the seam every
  lock's six vertex tracks are relaxed along the length (`smooth_tracks`, roots and tip point left
  alone). Check: sharpest bend between consecutive segments per lock (`check_kinks_W4.py`): 5-9 deg.
- Check by ANGLE per height (`check_cover_W4.py`, >0 = gap, <0 = overlap, degrees): after snapping
  the neighbours meet at 0 to -0.5 (touching); measuring by nearest distance cannot tell a gap from
  two locks lying over each other.
- The body is in its own collection "Dummy" (kit `run_hair.py`): hide it with the eye icon.

**Fringe (study `art/hair/wavy/W5_fringe.py`, built on W4).** The reference's side locks come out
from BEHIND the fringe, so the fringe comes first. Step 1 (draft, size and position only): 3 big
blocks, to be split into locks later. Not symmetric: A (left of the front view) the biggest and
longest, sweeping to its side down past the eye; B in the middle, narrower and shorter, UNDER the
other two; C (right of the front view) medium, shorter than A. Each block starts at its own
place along the front edge of the roots, right in front of the back's last band (from all one
point they left wedges of scalp between them; too far forward left scalp between the fringe and the
back), over the round dome, one crescent turn toward its side, full width to ~60% then narrowing.
Check view: `check_front_W5.py` (A orange, B green, C blue).
- **The back must END IN A STRAIGHT LINE across the head** (its front edge), or the fringe has
  nothing clean to connect to: the bands' chevrons ended in a V. Fix (most on the front band, less
  on the ones behind): headings 116, 116, 110, 100, 90 from the crown forward, so the front band goes
  straight sideways and its front edge is a straight line; the wedges this opens over the head are
  closed by seaming the front band onto the next one (over the head only, reaching further).
- The fringe roots sit ON that line (`Y_FRONT`), each block at its own place along it; each path
  starts exactly where its root meets the line (starting behind it made the big block double back
  and twist at the root).
- **The fringe roots are a CUT on the line too** (like the back locks on the centre line): each block
  is built from behind the line and cut there (`cut_at_front_line`, a hair under the back's front
  band so no scalp shows), full width at the root; the three roots tile the line side by side.
- A block can't be too wide or turn too early: a flat block wider than ~0.5 cannot bend round the
  head's curve without a crease, and a wide block turning toward its side early folds its inner edge
  (the "claw"). Spread the turn along the block; the outer ends of the line belong to the side locks.
  Tried and rejected: facing the blocks from a lower centre (made folded flaps).
- **Personality: the MIDDLE block is narrower, shorter and lies UNDER the two side blocks**, which
  reach over it toward the middle (layers: B lowest, then A, then C). That also closes the two
  notches ("entradas") the three cut roots made between them. Making the middle one smaller was
  not enough: the side blocks have to be WIDENED toward the middle (outer edges kept) so they lie
  over it for most of its length (A 0.72, C 0.56 over B 0.3). No seam here: seaming cannot give the
  look of locks lying over each other.
- **The middle block comes OUT FROM BETWEEN the two side blocks**: it does not start on the line; it
  starts hidden under their meeting point (`from_under` theta 42, pointed root), hangs lower (tip z
  4.48) and fills the gap as they part, its edges under theirs (connected to both).
- **The two side blocks do NOT overlap each other**: they meet edge to edge on the line (A [-0.58,
  0], C [0, 0.58]); the right one must be wide enough to leave no notch on the head.
- Orientation: in our front view +X is on the image's right; the reference shows the big piece on
  the left, so A is at negative phi.

**Fringe split into locks** (study `art/hair/wavy/W6_fringe_locks.py`, on W4). Left and right blocks:
4 locks each; middle block: 3. Each lock follows its block (same root line and sweep) at its own
place across the block's width (places closing in a little toward the tip), its own length (tips at
different heights) and a gentle sideways wave of its own (the front checklist: lots of movement),
sagging with the head's curve. SEAM (strong at the roots, fading downward, nearest point): inside
each side block, between the middle locks, middle to the side blocks' inner locks, and the two side
blocks where they meet on the line. Side lock roots are cut on the line, TUCKED a little under the
back's front band (`Y_FRONT + 0.15`: the band's real edge sits behind the computed line, and a strip
of scalp showed). Check view: `check_front_W6.py`.
- Cleanup: the part of each root behind the line DIVES under the back's front band (it stuck up
  through the band as jagged ends); the middle locks start right under the side blocks' meeting
  point and the two side blocks seam longer there (no gap at the centre); lines smoothed with
  `smooth_tracks` BEFORE the seam (smoothing after the seam pulled the joined edges apart again).
- Roblox: at most 20k triangles per mesh part: two joined parts in the hidden "Roblox_parts"
  collection, Hair_Back (~17.5k) and Hair_Fringe (~5.9k); the separate locks stay for editing.

**Fringe, redone from the user's drawing** (study `art/hair/wavy/W7_fringe.py`, on W4). The 3-blocks
draft (W5/W6) was wrong: the locks came out from INSIDE the back, did not look like a fringe, piled up
instead of joining, and the long sweep was on the wrong side. The drawing over the reference shows:
- ONE part on top of the head (slightly right of centre) where every fringe lock comes out, ON TOP of
  the back, with a natural LIFT (the hair rises off the head before it falls).
- Middle fringe: 3 different locks falling from the part toward the centre-left (the left one bows
  out, the middle one runs down, the right one is short and narrow).
- Side fringe: 5 locks sweeping to the right of the front view: the top one arcs up over the head
  and comes down by the temple with a hooked tip; 2 hatched ones lie UNDER; 2 long ones go down past
  the cheek.
- How: the drawn paths are taken in pixels and mapped onto the head (`to_model`): the round dome on
  top easing onto the REAL head surface over the forehead and face (mapped on the dome alone the
  fringe floated ~0.2 in front of the face); scale measured from the head in the drawing.
- **Do not copy only the front view: check the roots from above and from the side.** Easing from the
  dome onto the face made every lock go FORWARD from the part and then come BACK (the dome stands
  ~0.15 in front of the forehead). Map onto the real head surface the whole way; drawn points above
  the head (the arc rising over it) keep the depth of the top of the forehead (else they sank into
  the back). The lift is small (0.08) and only near the part.
- **Seam the fringe locks across the fan** (middle 1-2-3, then the side ones from the middle to the
  top arc), joined down to where they shorten (`hold` 0.55): they only come apart at the tips.
  Smooth first, seam after.
- **The side fringe must not cross the face or the back locks**:
  - past the face edge the drawn x is compressed (the side of the head is where the 1st and 2nd
    back locks come down); any vertex inside the head is pushed out to its surface (`push_out_of_head`);
  - fringe vertices touching a back lock go to its OUTER side (`push_over`, BVH nearest);
  - the top arc is kept IN FRONT of the back's front band by construction (y <= line - 0.12): pushing
    it over the band crumpled it; the hook at its tip also distorted it (clean arc instead);
  - lift over the top of the head goes UP (half of it), not forward; too much made a tuft.
  Checks: `check_cross_W7.py` (fringe vertices within 0.01 of the side back locks).
- One side first, then it is copied to the other side (the user's plan). The side fringe is then
  rebuilt ONE LOCK AT A TIME, starting next to the middle locks (study `W8_side1.py`, which runs
  `W7_fringe.py` with `BUILD_SIDE`): step 1, the hatched lock next to the middle (from the part to the
  cheek, the middle of the drawn band between its two outlines), seamed to the middle fringe.
- **NO MORE OVERLAPPING (user's rule from here on)**: a new lock's root sits BESIDE its neighbour's
  root on the line (edge to edge), never on the same point; seamed edge to edge. Check: x-ranges
  per height seen from the front (`check_overlap_W8.py`): ~-0.01 = touching.
- The hatched lock is a band of about EVEN width (the hatching runs across it), narrowing only near
  the tip (`taper_from` 0.72, square root on the line).

**Still to do** (in this order): contour of the elbow (the outer locks' S currently swings out over
the arms); side locks of different lengths; the 3-piece asymmetric fringe last (it even changes the lock).

---------------------------------------------------------------------------------------------------

## Reference models

Well-made catalog hairs chosen by the user (list: `art/hair/reference_models/REFERENCES.md`) are
exported from Studio as `.obj` into `art/hair/reference_models/` to MEASURE how they are built
(roots, widths, layering, lift, where locks part). Study only: never copied, never committed. Reading
real 3D geometry beats rebuilding 3D from a 2D drawing (most of the fringe mistakes came from that).

Tools (`art/hair/reference_models/`): `split_obj.py` (one .obj per hair), `attachments.json` (each
accessory's HairAttachment CFrame, read from Studio: it can be ROTATED, the goggles hair is turned
90 degrees), `analyze_ref.py` (run through the kit: places the hair on the kit's R6 head and splits
it into its loose pieces), `view_ref.py` (each piece coloured, mesh edges drawn), `measure_ref.py`.

**Study 1: White Messy Anime Hair w/ Punk Goggles (115731064853500)**, the user's favourite.
- Budget: ~3.9k triangles in all (Roblox accessories sit around 4k).
- The hair is ONE MAIN BODY (967 vertices, ~1.6k triangles) plus thin loose ribbons; the rest are
  the goggles. The body is an open, low-poly surface (mean edge 0.16), not separate folded locks:
  the locks are FACETS cut into its silhouette, with jagged pointed tips, and layers that touch
  (many non-manifold edges where layers meet).
- Volume (how far the body stands off the head): front 0.09 (lies close over the forehead), sides
  0.25 on average (up to 0.8 where it flares), back 0.26, top 0.37 (up to 0.5 above the head).
- Silhouette: widest at the temples (z 4.8-5.0, about 2.2 wide against a 1.2 head), narrowing toward
  the bottom: a short hair ending at the nape (z 3.94), wide on top, tight below.
- MESSINESS = 43 thin loose ribbons laid OVER the body: curved crescents, median 0.58 long, 0.17
  wide and only ~0.04 thick (almost flat plates), 28 at the front (fringe strands), 10 on top (curls
  sticking up), 5 at the sides, none at the back. The back stays clean; the detail lives at the front
  and on top.

**Study 2: Anime Girl Hairstyle (White) (17106982150)**, the one used to teach style B.
- Budget: ~4k triangles; 33 pieces. Not one body this time: a set of BIG PIECES, each a closed,
  thick bundle (depth 0.2-0.5), not a thin plate.
- Back: a main shell (P00, ~1k triangles, almost closed: 9 open edges) with vertical ridges, plus two
  long WIDE back pieces (1.9 and 1.1 wide) from the crown (z 5.5) to the waist (z 2.3), and a few thin
  ribbons laid over the back to mark the split down the middle.
- Fringe: 8 bundles rooted on top at the front (z 5.4-5.5) around one part point, 0.4-1.25 wide,
  hanging to z 4.1-4.8 (eyes to cheeks), each a different size.
- SIDE LOCKS START HIDDEN AT EAR LEVEL (z 4.26, x +-0.63, a little behind the ear) under the main hair
  and hang IN FRONT of the body down to the waist: they do not come from the top of the head. (This
  is how "the side locks come out from behind the fringe" is built.)
- Volume: about 0.25 off the head all round (top 0.24, sides 0.23, back 0.26); straight sides, about
  1.6 wide (a bob-like frame around the face), the long hair behind.
- 13 thin ribbons (median 1.0 long, 0.25 wide, 0.08 thick), 10 of them at the front: thin accents over
  the bundles, like study 1.

**Study 3: Hatsune Miku Headphones [New Version] (126335321442619)**, "sharper, more abrupt".
- ~4k triangles but only 18 pieces, and they are MIRRORED PAIRS: the whole hair is symmetric.
- A simple, TIGHT cap (P00, only 147 vertices, mean edge 0.25): 0.07 off the forehead, 0.12 at the
  sides, 0.17 at the back, 0.2 on top. The "abrupt" look = few large flat facets and sharp crescents,
  not many small pieces.
- Fringe: pairs of long thin CRESCENTS (1.3 long, 0.38-0.47 wide, only 0.06-0.08 thick) starting
  together at the top-front centre (x +-0.07) and sweeping down and out to each side, plus a wide
  thin inner curtain behind them and two short centre locks.
- Twin tails: two big thick pieces (2.9 long, 1.1 wide, 0.48 thick) from the sides of the head (z
  5.14) down to the waist; the accessories (headphones) are extra pieces at the ears.

**Study 4: Cute Girl Pigtails w/ Hairclips & Bows (74826411010068)**, "beautiful".
- ~4k triangles, 37 pieces. A main shell (~1.26k triangles, almost closed) covers the head AND the
  long back down to the waist (z 2.38), wide (2.4) at the bottom.
- Each PIGTAIL is a BUNDLE of 4-5 separate long locks (2.3-2.5 long, 0.35-0.68 wide, 0.13-0.3 thick)
  that all start at ONE knot point at the side of the head (x +-0.67, y 0.16, z 4.97, under the
  bow) and fan out and curl downward; the two sides are built differently (not mirrored).
- The pull toward the knots shows on the head: long locks from the crown (z 5.7) sweep down over the
  side of the head into the pigtail (2.3 long), with shorter ones from the crown to the sides.
- Fringe: a blunt, straight-cut block of many narrow straight locks (with grooves) in the middle,
  framed by long curved crescents from the top-front down to the chin on each side.
- Volume: top 0.32 (up to 0.44), back 0.35, sides 0.16, forehead 0.1.
- 15 thin ribbons (median 0.36 long, 0.13 wide), mostly at the sides (near the knots).

**Study 5: Black Messy Wolfcut w/ Sleepy Cat Face (88771289734076)**.
- ~3.9k triangles, 56 pieces (the cat on top is one of them).
- A CLOSED SCALP CAP under everything (P00, 291 vertices, no open edges): a head-shaped shell only
  ~0.1 off the head all round (top, sides, back), from the nape to the top. It guarantees the scalp
  never shows between locks (where the face is, its texture must be see-through).
- On top of it, ~45 thick folded locks (1.0-1.5 long, 0.3-0.6 wide, 0.2-0.5 thick) radiating from the
  crown (z 5.2-5.5) and falling outward with tips curling out, overlapping like SHINGLES.
- Layered in tiers: an upper layer falls over the head; a LOWER layer at the nape flares out in spiky
  tips below it (the wolfcut shape: full on top, flicked out at the bottom).
- Few thin ribbons (6, at the front); the messiness comes from the many separate thick locks.

**Study 6: Black Messy Windy Hair w/ Scarf (108400620530298)**.
- ~4k triangles, 34 pieces (the scarf is part of them). Short hair, built in STACKED TIERS: each tier
  is a shell ring around the head whose bottom edge is a ZIG-ZAG of pointed facets (the lock tips);
  the tiers overlap like a pine cone: a lower ring at the nape, a middle ring, the top on top.
- The top (P00, ~2k triangles, finer mesh: mean edge 0.10) is WIND-SWEPT: everything starts at a
  WHORL (a spiral point) on the crown and sweeps to one side, with thin strands flying off that side
  (asymmetric on purpose).
- Volume: top 0.39 (up to 0.59), sides 0.37, front 0.24: a big, airy top over a short hair.
- 11 thin ribbons (median 0.58 long, 0.12 wide, ~0.03 thick), 8 at the front.

**Study 7: Super Fluffy Loose Cat Ears Hairstyle (97008407638139)**.
- ~4k triangles, 48 pieces. Same construction as study 2 (Anime Girl White): a main body with the
  long back to the waist (vertical ridges), a fringe from one part point, and SIDE LOCKS that start
  at ear level (z 4.4-4.6, x +-0.6-0.73) and hang in front down to the waist.
- The fringe is two big curtain pieces (1.3-1.4 wide) over the top-front, parting at the centre, with
  smaller locks under them.
- "FLUFFY" = MANY THIN RIBBONS: 36 of them (median 0.67 long, 0.19 wide, ~0.04 thick), 20 at the front,
  9 at the sides, 6 over the back; against 13 on the plain Anime Girl. Fluffiness is how many thin
  strands are laid over the same base, not a different base.
- Volume: top 0.2, sides 0.2, front 0.16, back 0.33.

**Study 8: Catboy Anime Cat Ear Halloween Hair (132700104935097)**: a short masculine cut.
- ~3.9k triangles, 30 pieces (the ears among them). Like study 6, built in TWO TIERS at the back:
  an upper closed shell whose hem is a zig-zag of petal-shaped points, and a lower tier under it
  (z down to 3.8) with its own zig-zag, peeking out between the upper points.
- The FRONT gets the detail: the fringe is the densest piece (~600 vertices for 1.3 wide): many thin
  locks hanging from the top-front, with longer side pieces framing the face.
- Volume: a high top (0.42 above the head), sides 0.24, back 0.17: full on top, close at the nape.
- 21 thin ribbons (median 0.67 long, 0.13 wide), mostly at the sides (10) and on top (5).

**Study 9: Messy Hair w/ Y2K Punk Cat Beanie (13388773290)**: hair UNDER A HAT.
- ~4k triangles, 55 pieces. The beanie (crown + a thick rolled brim, cat ears, pins) covers the whole
  top; the hair is built ONLY where it shows, below the brim.
- Front: ~25-30 separate thin curved locks (median 0.73 long, 0.25 wide, ~0.06 thick) spilling out
  from under the brim over the forehead, fanned and curled at the tips, densely overlapped.
- Back: one ring under the brim with a zig-zag hem of pointed tips (like the tiers of studies 6 and
  8), and nothing above it (the hat covers it).
- Useful for our game (helmets, hoods): with headgear, build only a ring of hair that comes out under
  the edge (front locks + a zig-zag ring at the back), not the whole hair.

**Study 10: White Anime Cat Hair (77302733250920)**: the same family as studies 2 and 7.
- ~4k triangles, 68 pieces: a main body with the long back to the waist (z 2.2), two MIRRORED wide
  back layers over it (2.4 wide, from the crown to the waist), a dense fringe (~400 vertices) with
  layered curtain pieces over it, and side locks from ear level (z 4.4, x +-0.71) that FLARE OUTWARD
  as they fall (to x +-1.34).
- 38 thin ribbons (median 0.67 long, 0.21 wide, ~0.03 thick): 20 front, 10 sides, 5 top, 3 back.
- Volume: top 0.25, sides 0.17, back 0.27.

**What the 10 references teach (synthesis)**
1. **Budget**: every one sits at ~4k triangles, accessories included. Detail is spent where it is
   seen: the front (fringe) and the top; the back is simple.
2. **A base first, locks on top.** None is built like our early studies (only separate ribbon
   locks). Each has a BASE that already covers the head, then locks laid over it:
   - a closed scalp cap ~0.1 off the head (study 5): the scalp can never show, no seams needed;
   - or a main shell / body with the long back (studies 1, 2, 4, 7, 10);
   - or stacked rings with zig-zag hems, like a pine cone (studies 6, 8; study 9 under a hat).
3. **Three sizes of pieces**: the base; thick folded bundles (0.2-0.5 thick) for fringe, side and
   back locks; and THIN RIBBONS (~0.03-0.08 thick, 0.1-0.25 wide, 0.4-1.3 long) as accents.
4. **Fluffy vs calm = how many thin ribbons**, not a different base: 13 on the plain Anime Girl, 36
   on the Super Fluffy, 43 on the messy goggles hair, 6 on the wolfcut. For our game (less fluffy):
   a good base + bundles, and only a FEW ribbons, at the front and on top, none on the back.
5. **Roots**: the fringe comes out of ONE part point on top (most of them); side locks start HIDDEN
   at ear level under the main hair and hang in front of the body (studies 2, 7, 10); pigtails are
   bundles fanning from ONE knot, with crown locks sweeping into it (study 4).
6. **Volume**: about 0.2-0.4 off the head on top and at the back, closer at the sides (0.1-0.25) and
   closest at the forehead (0.07-0.1): full on top, tight at the face.
7. **Silhouette**: short cuts are wide at the temples and tight at the nape (studies 1, 8); long cuts
   keep straight sides about 1.6 wide framing the face, the length behind.
8. **"Abrupt" (Miku)** = few, large, flat facets and sharp crescents, mirrored; "messy" = many
   separate thick locks (wolfcut) or many thin ribbons (goggles); "windy" = everything sweeping to
   one side from a whorl.
9. **Headgear (study 9)**: build only what shows below the edge: front locks + a zig-zag ring at the
   back. The way to do helmets and hoods in our game.

**F1: a feminine hair from scratch with the references' method** (`art/hair/new/F1_long_calm.py`).
Built in a few rounds instead of dozens: a CAP over the scalp (open at the face, middle tone, the
strand texture running down it, closed at the crown), the BACK in two tiers from the crown, the
SIDES as a tier from the crown down over the ears, the FRINGE from one part on top, SIDE LOCKS from
ear level in front of the shoulders, and only 3 thin accents (front and top). Lessons on the way:
a cap alone on top reads as a HELMET (locks must cover the top from the crown in every direction);
the darkest texture tone on the cap shows as dark patches; regular fringe tips read as saw teeth
(uneven lengths, later and softer taper). ~4.9k triangles (a little over the ~4k of the references).

**F2: only the references' method, no older rule** (`art/hair/new/F2_ref_method.py`): a closed body
with ridges and a zig-zag hem including the long back, thick closed lens-section bundles, back layers,
a few ribbons. NOT GOOD (the user judged F1 not good either): the fringe bundles crumple where they
fan out of one point, side locks read as tubes, back layers stand off as slabs, flat shading looked
crude. Honest limit: the references are hand-modelled shapes; reproducing their statistics in code
gives the right structure but not their craft. Better paths: model by hand in Blender with the
references open (I can set up scenes, measure and check), or start from licensed base meshes.

**F3 bob and F4 low ponytail** (`art/hair/new/F3_bob.py`, `F4_ponytail.py`; drafts, NOT reviewed
by the user yet, made before the user redirected the work to the catalog hairs). New silhouettes
with the approved builders, since L9/F1/F2 were all the same long straight hair.
- Bob: the long-hair hanging arc swings the tips back over the shoulders, which reads as a duck
  tail on short hair; a bob's hem must tuck IN toward the neck (`bob_lock`: tuck and close at the
  hem). Short locks need fewer segments (36) or the hair passes 20k triangles.
- Ponytail: locks combed back to a knot must keep full width until near the knot (taper ~0.8), or
  the back of the head shows between them; side locks must first come DOWN over the temple and
  only then sweep back, or the hairline sits too high (reads as a receding hairline).

---------------------------------------------------------------------------------------------------

## 3. Process
- Work in **small steps the user can check**: one lock, then one block, then one part, then the whole.
- Before each step, list which checklist items it covers and which wait for a later step.
- After each step render (`study` mode for close views, including **top and back**), **look at the
  sheet yourself**, check anything odd at close range, then show the user and wait for feedback.
- When the user corrects something, record the lesson (with the reason) and the failed attempt here.
- Do not change parts the user approved, or parts they said to leave alone; if you only notice a
  mismatch, ask first.
