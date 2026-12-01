"""Pointed elf ears, run as a style script through the hair kit (it builds the R6 dummy with the
rounded Roblox head and renders the preview sheet):

    blender -b --python .claude/skills/roblox-anime-hair/kit/run_hair.py -- art/races/elf_ears.py Ears_Elf study

Head: rounded 1.2 cube centered at (0, 0, 4.6), front is -Y, the character's right is +X.
Each ear is a leaf-shaped plate rooted on the side of the head, its tip sweeping out, up and
back. The face turns outward and a little forward so it reads from the front and the side.
The face has a raised rim around a shallow bowl, and the plate cups slightly (edges forward).
Colored with the skin tone in game (MeshPart.Color), so the material is plain.
"""

import bmesh
from mathutils import Vector

EAR_LEN = 0.6        # visible length, from the head's side to the tip
ROOT_W = 0.46        # height of the ear at the head
THICK = 0.075
BOWL = 0.03          # how deep the bowl sinks into the face
CUP = 0.05           # edges curl forward by this much
SINK = 0.16          # how far the root goes into the head (hides the seam)
ROOT = Vector((0.55, 0.06, 4.6))
TIP_DIR = Vector((0.85, 0.42, 0.62))   # out, back, up
FACING = Vector((0.75, -0.6, 0.0))     # the face looks outward and forward
N = 24                                 # points per edge

skin_mat = bpy.data.materials.new("EarSkin")
skin_mat.use_nodes = True
next(n for n in skin_mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.75, 0.66, 0.55, 1)


def outline():
    """Leaf outline: u along the ear (0 = buried root, 1 = tip), v across it (+ = upper edge).
    Upper edge gently convex, lower edge a full lobe that tapers into the tip."""
    upper = [(i / N, ROOT_W * 0.4 * (1 - i / N) ** 1.1 + 0.02 * math.sin(math.pi * i / N)) for i in range(N + 1)]
    lower = []
    for i in range(N - 1, 0, -1):
        u = i / N
        lower.append((u, -ROOT_W * 0.6 * (1 - u) ** 0.9 * (1 + 0.25 * math.sin(math.pi * min(u / 0.5, 1)))))
    return upper + lower


def bowl_outline(pts):
    """The bowl's edge: the outline pulled toward the ear's center line, kept off the tip."""
    return [(0.12 + u * 0.68, v * 0.5 - 0.02) for u, v in pts]


def build_ear(side):
    d = Vector((TIP_DIR.x * side, TIP_DIR.y, TIP_DIR.z)).normalized()
    f = Vector((FACING.x * side, FACING.y, FACING.z))
    f = (f - f.dot(d) * d).normalized()       # face normal, perpendicular to the ear's axis
    w = d.cross(f).normalized()
    if w.z < 0:
        w = -w                                 # +v is the upper edge
    root = Vector((ROOT.x * side, ROOT.y, ROOT.z))
    length = EAR_LEN + SINK
    vmax = ROOT_W * 0.6

    def place(u, v, depth):
        cup = CUP * min(abs(v) / vmax, 1) ** 2 + 0.06 * u * u   # edges and tip curl forward
        return root + d * (u * length - SINK) + w * v + f * (depth + cup)

    bm = bmesh.new()
    pts = outline()
    inner = bowl_outline(pts)
    front = [bm.verts.new(place(u, v, THICK / 2)) for u, v in pts]
    back = [bm.verts.new(place(u, v, -THICK / 2)) for u, v in pts]
    floor = [bm.verts.new(place(u, v, THICK / 2 - BOWL)) for u, v in inner]
    k = len(pts)
    for i in range(k):
        j = (i + 1) % k
        bm.faces.new((front[i], front[j], back[j], back[i]))   # outer wall
        bm.faces.new((front[j], front[i], floor[i], floor[j]))  # rim sloping into the bowl
    bm.faces.new(floor)
    bm.faces.new(list(reversed(back)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.triangulate(bm, faces=[fc for fc in bm.faces if len(fc.verts) > 4])

    me = bpy.data.meshes.new(f"Ear_{'R' if side > 0 else 'L'}")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(me.name, me)
    col.objects.link(ob)
    me.materials.append(skin_mat)
    for p in me.polygons:
        p.use_smooth = True
    return ob


for s in (1, -1):
    build_ear(s)
