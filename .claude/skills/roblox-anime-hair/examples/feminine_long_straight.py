"""Example: the first approved base hair (feminine, long, straight; calm fringe, wavy side locks).

    blender -b --python ../kit/run_hair.py -- feminine_long_straight.py FemLong
Character: calm and straight at the back; note the side locks here are the wavy style the user
asked to keep (each part is valid; for strict coherence use side_locks(..., locks=SIDE_STRAIGHT))."""

fringe(col, MAT, "Fringe", block=FRINGE_CALM_7)
side_locks(col, MAT, "Side", locks=SIDE_WAVY)
long_back(col, MAT, "Back")
root_cover(col, MAT, "Root")
