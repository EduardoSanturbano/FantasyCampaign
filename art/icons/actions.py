"""Icons for the combat actions (the bar at the bottom of the combat HUD): each is the weapon (the
game's own models, art/combat/export/Weapons.glb) laid diagonally, with an effect that tells the
action apart - a slash of light, speed lines, sparks, fire, an orb, a target, a cross... Actions
with no weapon (Fôlego, the balm, the races' gifts) are the effect alone.

    blender -b --python actions.py

Writes art/icons/out/<skill id>.png (256 x 256, transparent), one per action the party can use
(shared/CombatRules.SKILLS), and art/icons/out/_sheet.png with all of them.
"""

import math
import random
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
OUT = HERE / "out"
OUT.mkdir(exist_ok=True)
WEAPONS = HERE.parent / "combat" / "export" / "Weapons.glb"

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)
for c in list(bpy.data.collections):
    bpy.data.collections.remove(c)

scene = bpy.context.scene
for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        pass
scene.render.resolution_x = scene.render.resolution_y = 256
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
try:
    scene.view_settings.view_transform = "Standard"
except TypeError:
    pass

rng = random.Random(3)


# ------------------------------------------------------------------ materials
def material(name, rgb, emit=0.0, alpha=1.0):
    if alpha < 1:
        return None  # soft halos rendered as grey opaque discs here: left out (the colours carry it)
    emit = emit * 0.22  # strong emission washes every colour to white in the render
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = 0.45
    if emit > 0:
        b.inputs["Emission Color"].default_value = (*rgb, 1)
        b.inputs["Emission Strength"].default_value = emit
    if alpha < 1:
        b.inputs["Alpha"].default_value = alpha
        for attr, value in (("surface_render_method", "BLENDED"), ("blend_method", "BLEND")):
            try:
                setattr(m, attr, value)
            except (AttributeError, TypeError):
                pass
    return m


WEAPON_LOOK = {"Steel": (0.75, 0.77, 0.8), "Dark": (0.12, 0.12, 0.13), "Leather": (0.3, 0.16, 0.08),
               "Brass": (0.8, 0.58, 0.22), "Rune": (1.0, 0.45, 0.1), "Wood": (0.42, 0.26, 0.13),
               "Crystal": (0.4, 0.7, 1.0), "Gold": (0.9, 0.72, 0.3)}

# ------------------------------------------------------------------ the weapons, from the game's file
bpy.ops.import_scene.gltf(filepath=str(WEAPONS))
weapon_parts = {}
for ob in list(bpy.data.objects):
    if "__" in ob.name and ob.type == "MESH":
        piece, kind = ob.name.split("__")[0], ob.name.split("__")[1].split(".")[0]
        ob.data.materials.clear()
        rgb = WEAPON_LOOK.get(kind, (0.5, 0.5, 0.5))
        ob.data.materials.append(material("W_" + kind, rgb, emit=3.0 if kind in ("Rune", "Crystal") else 0.0))
        weapon_parts.setdefault(piece, []).append(ob)
    elif ob.type in ("MESH", "EMPTY"):
        if ob.name.startswith("ANCHOR") or ob.type == "EMPTY":
            ob.hide_render = True
for parts in weapon_parts.values():
    for ob in parts:
        ob.hide_render = True
        ob.parent = None

# glTF axes: the meshes come in Y-up; their own frame (Blender scripts) was +Z up, forward -Y.
# Re-centre each piece on its fist and lay it diagonally: the business end up-right.
def place_weapon(col, piece, scale=1.0, angle=45, offset=(0, 0, 0), flip=False):
    out = []
    for src in weapon_parts.get(piece, []):
        ob = src.copy()
        ob.data = src.data
        ob.hide_render = False
        col.objects.link(ob)
        out.append(ob)
    if not out:
        return out
    # bounding box in world space
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for ob in out:
        for c in ob.bound_box:
            w = ob.matrix_world @ Vector(c)
            lo = Vector(map(min, lo, w))
            hi = Vector(map(max, hi, w))
    centre = (lo + hi) / 2
    size = max(hi - lo)
    # the longest axis becomes the icon's diagonal
    dims = hi - lo
    axis = max(range(3), key=lambda i: dims[i])
    to_z = Matrix.Identity(4)
    if axis == 0:
        to_z = Matrix.Rotation(math.radians(90), 4, "Y")
    elif axis == 1:
        to_z = Matrix.Rotation(math.radians(-90), 4, "X")
    spin = Matrix.Rotation(math.radians(-angle if not flip else angle), 4, "Y")
    k = 1.7 * scale / size
    m = Matrix.Translation(offset) @ spin @ Matrix.Scale(k, 4) @ to_z @ Matrix.Translation(-centre)
    for ob in out:
        ob.matrix_world = m @ ob.matrix_world
    return out


# ------------------------------------------------------------------ effect shapes
def mesh_object(col, name, bm, mat):
    if mat is None:
        bm.free()
        return None
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    me.materials.append(mat)
    col.objects.link(ob)
    return ob


def box(col, center, size, mat, rot=(0, 0, 0)):
    bm = bmesh.new()
    r = bmesh.ops.create_cube(bm, size=1.0)
    m = (Matrix.Translation(center) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y")
         @ Matrix.Rotation(rot[0], 4, "X") @ Matrix.Diagonal((*size, 1)))
    bmesh.ops.transform(bm, matrix=m, verts=r["verts"])
    return mesh_object(col, "box", bm, mat)


def sphere(col, center, radius, mat, subdiv=2):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=radius)
    bmesh.ops.translate(bm, vec=Vector(center), verts=bm.verts)
    return mesh_object(col, "sphere", bm, mat)


def cone(col, base, tip, radius, mat, sides=6):
    bm = bmesh.new()
    length = (Vector(tip) - Vector(base)).length
    r = bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=radius, radius2=0.0, depth=length)
    d = (Vector(tip) - Vector(base)).normalized()
    rot = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation((Vector(base) + Vector(tip)) / 2) @ rot, verts=r["verts"])
    return mesh_object(col, "cone", bm, mat)


def arc(col, center, radius, start, end, width, mat, thick=0.04, taper=True):
    """a flat crescent in the icon's plane (XZ): a slash"""
    bm = bmesh.new()
    n = 20
    rows = []
    for i in range(n + 1):
        t = i / n
        a = math.radians(start + (end - start) * t)
        w = width * (math.sin(math.pi * t) if taper else 1.0) + 0.005
        p_in = Vector((math.cos(a) * (radius - w / 2), 0, math.sin(a) * (radius - w / 2))) + Vector(center)
        p_out = Vector((math.cos(a) * (radius + w / 2), 0, math.sin(a) * (radius + w / 2))) + Vector(center)
        rows.append([bm.verts.new(p_in + Vector((0, -thick, 0))), bm.verts.new(p_out + Vector((0, -thick, 0))),
                     bm.verts.new(p_out + Vector((0, thick, 0))), bm.verts.new(p_in + Vector((0, thick, 0)))])
    for a, b in zip(rows, rows[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], b[j], b[i]))
    return mesh_object(col, "arc", bm, mat)


def sparkle(col, center, size, mat):
    """a four-pointed star"""
    box(col, center, (size, 0.02, size * 0.18), mat)
    box(col, center, (size * 0.18, 0.02, size), mat)
    box(col, center, (size * 0.5, 0.02, size * 0.12), mat, rot=(0, math.radians(45), 0))
    box(col, center, (size * 0.5, 0.02, size * 0.12), mat, rot=(0, math.radians(-45), 0))


def sparks(col, around, spread, count, size, mat):
    for _ in range(count):
        p = Vector(around) + Vector((rng.uniform(-spread, spread), -0.2, rng.uniform(-spread, spread)))
        sparkle(col, p, size * rng.uniform(0.5, 1.0), mat)


def flame(col, base, height, mat_outer, mat_inner):
    for k in range(5):
        dx = rng.uniform(-0.18, 0.18)
        h = height * rng.uniform(0.6, 1.0)
        cone(col, Vector(base) + Vector((dx, 0, 0)), Vector(base) + Vector((dx * 1.6, 0, h)), 0.2, mat_outer)
    cone(col, Vector(base) + Vector((0, -0.05, 0)), Vector(base) + Vector((0, -0.05, height * 0.6)), 0.13, mat_inner)


def ring(col, center, radius, width, mat):
    arc(col, center, radius, 0, 360, width, mat, taper=False)


# ------------------------------------------------------------------ the icons
WHITE = material("FX_White", (0.95, 0.95, 1), emit=4)
GLOW_W = material("FX_GlowW", (1, 1, 1), emit=2, alpha=0.25)
GOLD = material("FX_Gold", (1, 0.7, 0.15), emit=4)
GLOW_G = material("FX_GlowG", (1, 0.8, 0.3), emit=2, alpha=0.25)
RED = material("FX_Red", (0.85, 0.06, 0.05), emit=2)
BLOOD = material("FX_Blood", (0.6, 0.02, 0.02))
ORANGE = material("FX_Orange", (1, 0.35, 0.02), emit=5)
YELLOW = material("FX_Yellow", (1, 0.78, 0.15), emit=6)
BLUE = material("FX_Blue", (0.15, 0.45, 1), emit=5)
GLOW_B = material("FX_GlowB", (0.4, 0.7, 1), emit=2, alpha=0.3)
PURPLE = material("FX_Purple", (0.6, 0.25, 1), emit=5)
GREEN = material("FX_Green", (0.15, 0.8, 0.3), emit=4)
GLOW_GR = material("FX_GlowGr", (0.3, 1, 0.45), emit=2, alpha=0.3)
STONE = material("FX_Stone", (0.45, 0.43, 0.4))
DARKSTONE = material("FX_DarkStone", (0.08, 0.07, 0.07))
GLASS = material("FX_Glass", (0.62, 0.74, 0.8))
CORK = material("FX_Cork", (0.45, 0.3, 0.16))
WOOD = material("FX_Wood", (0.42, 0.26, 0.13))
STEEL = material("FX_Steel", (0.75, 0.77, 0.8))
TARGET_R = material("FX_TargetR", (0.85, 0.15, 0.1))
TARGET_W = material("FX_TargetW", (0.95, 0.93, 0.88))


def icon_golpe(c):
    place_weapon(c, "Espada", 1.0, 45, (-0.1, 0, -0.1))
    arc(c, (0.1, 0, -0.1), 0.85, 100, 10, 0.22, WHITE)
    arc(c, (0.1, 0, -0.1), 0.85, 100, 10, 0.45, GLOW_W)


def icon_estocada(c):
    place_weapon(c, "Espada", 1.0, 45, (-0.15, 0, -0.15))
    for k in range(4):
        box(c, (-0.55 + k * 0.12, -0.1, -0.15 - k * 0.12 + 0.35), (0.6, 0.02, 0.035), WHITE, rot=(0, math.radians(-45), 0))
    sparkle(c, (0.62, -0.2, 0.62), 0.45, YELLOW)


def icon_machadada(c):
    place_weapon(c, "Machado", 1.0, 40)
    arc(c, (0.0, 0, 0.0), 0.95, 150, 20, 0.28, ORANGE)
    arc(c, (0.0, 0, 0.0), 0.95, 150, 20, 0.5, GLOW_G)


def icon_racha_escudo(c):
    ring(c, (-0.25, 0.1, -0.15), 0.5, 0.12, STONE)
    box(c, (-0.25, 0.12, -0.15), (0.9, 0.05, 0.9), STONE, rot=(0, math.radians(45), 0))
    for a in (20, 70, 130):
        box(c, (-0.25 + math.cos(math.radians(a)) * 0.22, 0.05, -0.15 + math.sin(math.radians(a)) * 0.22), (0.45, 0.02, 0.05), DARKSTONE, rot=(0, math.radians(-a), 0))
    place_weapon(c, "Machado", 0.85, 30, (0.2, -0.2, 0.15))


def icon_punhalada(c):
    place_weapon(c, "Adaga", 0.8, 45)
    for k in range(4):
        sphere(c, (0.35 + rng.uniform(-0.1, 0.25), -0.2, 0.2 - k * 0.22), 0.06 + 0.02 * k, BLOOD, 1)


def icon_golpe_baixo(c):
    place_weapon(c, "Adaga", 0.8, 135, (0, 0, 0.15))
    arc(c, (0.0, 0, 0.45), 0.8, 200, 330, 0.2, WHITE)
    arc(c, (0.0, 0, 0.45), 0.8, 200, 330, 0.4, GLOW_W)


def icon_flechada(c):
    place_weapon(c, "Arco", 1.0, 0, (-0.35, 0, 0))
    box(c, (0.15, -0.15, 0.0), (1.4, 0.03, 0.05), WOOD)
    cone(c, (0.85, -0.15, 0), (1.05, -0.15, 0), 0.07, STEEL, 4)
    for dz in (-0.07, 0.07):
        box(c, (-0.5, -0.15, dz), (0.25, 0.02, 0.08), RED)


def icon_tiro_certeiro(c):
    for r, m in ((0.75, TARGET_R), (0.55, TARGET_W), (0.35, TARGET_R), (0.15, TARGET_W)):
        ring(c, (0.2, 0.1, 0.1), r - 0.1, 0.2, m)
    box(c, (-0.25, -0.15, -0.35), (1.3, 0.03, 0.05), WOOD, rot=(0, math.radians(-45), 0))
    cone(c, (0.12, -0.15, 0.02), (0.22, -0.15, 0.12), 0.07, STEEL, 4)


def icon_missil(c):
    place_weapon(c, "Cajado", 1.15, 45, (-0.25, 0, -0.25))
    sphere(c, (0.45, -0.3, 0.45), 0.24, BLUE)
    sphere(c, (0.45, -0.25, 0.45), 0.4, GLOW_B)
    sparks(c, (0.45, 0, 0.45), 0.45, 5, 0.18, BLUE)


def icon_chama(c):
    place_weapon(c, "Cajado", 1.15, 45, (-0.3, 0, -0.3))
    flame(c, (0.3, -0.3, 0.2), 0.75, material("FX_Fire", (1, 0.22, 0.0), emit=5), YELLOW)


def icon_pancada(c):
    place_weapon(c, "Maca", 1.0, 45, (-0.15, 0, -0.15))
    sparkle(c, (0.5, -0.25, 0.5), 0.8, YELLOW)
    sparks(c, (0.5, 0, 0.5), 0.35, 3, 0.2, WHITE)


def icon_prece(c):
    box(c, (0, -0.1, 0.05), (0.28, 0.06, 1.3), GOLD)
    box(c, (0, -0.1, 0.25), (0.9, 0.06, 0.28), GOLD)
    sphere(c, (0, 0, 0.1), 0.7, GLOW_G)
    sparks(c, (0, 0, 0), 0.7, 6, 0.16, YELLOW)


def icon_runa(c):
    place_weapon(c, "Runica", 1.05, 45)
    arc(c, (0, 0, 0), 0.9, 110, 0, 0.18, ORANGE)
    sparks(c, (0.3, 0, 0.3), 0.5, 5, 0.18, ORANGE)


def icon_faca(c):
    for k, (dx, dz) in enumerate(((-0.35, -0.1), (0.15, 0.25))):
        ob = place_weapon(c, "FacaVoo", 0.6, 60, (dx, -0.1 * k, dz))
    for k in range(3):
        box(c, (-0.65 - k * 0.05, -0.1, -0.35 + k * 0.18), (0.45, 0.02, 0.03), WHITE, rot=(0, math.radians(-30), 0))


def heart(c, center, size, mat):
    x, z = center[0], center[2]
    sphere(c, (x - size * 0.28, center[1], z + size * 0.15), size * 0.33, mat)
    sphere(c, (x + size * 0.28, center[1], z + size * 0.15), size * 0.33, mat)
    cone(c, (x, center[1], z + size * 0.1), (x, center[1], z - size * 0.65), size * 0.55, mat, 4)


def icon_folego(c):
    heart(c, (0, -0.1, 0.05), 1.0, RED)
    for k in range(3):
        arc(c, (0, 0, 0), 0.7 + k * 0.12, 200 + k * 30, 320 + k * 30, 0.06, GREEN, taper=True)


def icon_balsamo(c):
    # a small flask of purple-bark balm
    bm = bmesh.new()
    r = bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.45, radius2=0.45, depth=0.6)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((0, 0, -0.25)), verts=r["verts"])
    mesh_object(c, "liquid", bm, material("FX_Balm", (0.6, 0.25, 0.85), emit=1.5))
    bm = bmesh.new()
    r = bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.5, radius2=0.2, depth=1.1)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((0, -0.02, 0.0)), verts=r["verts"])
    mesh_object(c, "glass", bm, GLASS)
    box(c, (0, 0, 0.62), (0.26, 0.26, 0.25), CORK)
    sparks(c, (0, 0, 0.2), 0.6, 4, 0.16, PURPLE)


def icon_segundo_folego(c):
    heart(c, (0, -0.1, 0.0), 0.9, RED)
    for k in range(8):
        a = math.radians(k * 45)
        box(c, (math.cos(a) * 0.75, 0, math.sin(a) * 0.75), (0.32, 0.02, 0.06), GOLD, rot=(0, -a, 0))


def icon_ate_a_morte(c):
    # the sword in a ring of red: fighting on past the end
    ring(c, (0, 0.2, 0), 0.82, 0.14, RED)
    place_weapon(c, "Espada", 1.05, 45)
    sparks(c, (0, 0, 0), 0.6, 4, 0.18, RED)


def icon_faisca(c):
    sparkle(c, (0, -0.2, 0.05), 1.0, PURPLE)
    sparks(c, (0, 0, 0), 0.65, 6, 0.25, material("FX_Pink", (1, 0.6, 0.95), emit=5))
    sphere(c, (0, 0, 0.05), 0.4, material("FX_GlowP", (0.75, 0.45, 1), emit=2, alpha=0.3))


def icon_vinculo(c):
    for side in (-1, 1):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.5)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((side * 0.25, 0, 0)) @ Matrix.Rotation(math.radians(side * 35), 4, "Y") @ Matrix.Diagonal((0.45, 0.1, 1.0, 1)), verts=bm.verts)
        mesh_object(c, "leaf", bm, GREEN)
    sphere(c, (0, 0.1, 0), 0.8, GLOW_GR)
    sparks(c, (0, 0, 0), 0.7, 4, 0.15, GREEN)


def icon_martelo_runico(c):
    place_weapon(c, "Martelo", 1.0, 40)
    sparks(c, (0.45, 0, 0.45), 0.4, 6, 0.2, ORANGE)


def icon_pele_de_pedra(c):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.75)
    for v in bm.verts:
        v.co *= rng.uniform(0.85, 1.1)
    mesh_object(c, "rock", bm, STONE)
    for a in (30, 150, 260):
        box(c, (math.cos(math.radians(a)) * 0.35, -0.72, math.sin(math.radians(a)) * 0.35), (0.4, 0.02, 0.05), DARKSTONE, rot=(0, math.radians(-a), 0))


def icon_sopro(c):
    for k in range(6):
        t = k / 5
        sphere(c, (-0.7 + t * 1.3, -0.1, -0.3 + t * 0.6 + rng.uniform(-0.1, 0.1)), 0.12 + t * 0.25, ORANGE if k % 2 else YELLOW, 1)
    flame(c, (0.45, -0.2, 0.2), 0.7, ORANGE, YELLOW)


def slash(c, center, length, width, angle, mat):
    """a tapered rip: a long thin diamond"""
    bm = bmesh.new()
    pts = [(-length / 2, 0), (0, width / 2), (length / 2, 0), (0, -width / 2)]
    lo = [bm.verts.new((x, -0.03, z)) for x, z in pts]
    hi = [bm.verts.new((x, 0.03, z)) for x, z in pts]
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    bm.faces.new(lo[::-1])
    bm.faces.new(hi)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(center) @ Matrix.Rotation(math.radians(-angle), 4, "Y"), verts=bm.verts)
    return mesh_object(c, "slash", bm, mat)


def icon_garras(c):
    for k in range(3):
        slash(c, (-0.35 + k * 0.35, -0.1, 0.0 + (k - 1) * 0.05), 1.7, 0.2, 60, RED)


def icon_luz(c):
    sphere(c, (0, -0.1, 0), 0.4, YELLOW)
    sphere(c, (0, 0, 0), 0.7, GLOW_G)
    for k in range(12):
        a = math.radians(k * 30)
        box(c, (math.cos(a) * 0.72, 0, math.sin(a) * 0.72), (0.35 if k % 2 else 0.22, 0.02, 0.06), GOLD, rot=(0, -a, 0))


def icon_raio_de_luz(c):
    box(c, (0, -0.1, 0), (2.4, 0.04, 0.22), YELLOW, rot=(0, math.radians(-40), 0))
    box(c, (0, -0.05, 0), (2.4, 0.04, 0.5), GLOW_G, rot=(0, math.radians(-40), 0))
    sparkle(c, (0.6, -0.2, 0.5), 0.5, WHITE)
    sparkle(c, (-0.6, -0.2, -0.5), 0.3, YELLOW)


# ------------------------------------------------------------------ the classes' new actions
def arrow(c, tail, head, mat_fletch=RED):
    t, h = Vector(tail), Vector(head)
    d = h - t
    ang = math.degrees(math.atan2(d.z, d.x))
    mid = (t + h) / 2
    box(c, mid, (d.length, 0.03, 0.05), WOOD, rot=(0, math.radians(-ang), 0))
    cone(c, h - d.normalized() * 0.05, h + d.normalized() * 0.18, 0.07, STEEL, 4)
    for s in (-1, 1):
        box(c, t + d.normalized() * 0.1 + Vector((0, 0, s * 0.05)), (0.22, 0.02, 0.07), mat_fletch, rot=(0, math.radians(-ang), 0))


def icon_guarda_alta(c):
    sphere(c, (0, 0.3, 0), 0.85, GLOW_B)
    ring(c, (0, 0.2, 0), 0.8, 0.1, BLUE)
    place_weapon(c, "Espada", 1.05, 0, (0, -0.2, 0))


def icon_desafio(c):
    place_weapon(c, "Espada", 1.0, 70, (-0.1, 0, -0.1))
    for a in (40, 75, 110):
        r = math.radians(a)
        box(c, (0.55 + math.cos(r) * 0.25 - 0.3, -0.25, 0.35 + math.sin(r) * 0.25), (0.4, 0.02, 0.08), RED, rot=(0, -r, 0))


def icon_derrubar(c):
    place_weapon(c, "Machado", 0.9, 30, (-0.25, 0, -0.1))
    arc(c, (0.15, -0.1, -0.2), 0.6, 150, 20, 0.16, ORANGE, taper=False)
    cone(c, (0.68, -0.1, 0.0), (0.72, -0.1, -0.3), 0.14, ORANGE, 4)
    sparkle(c, (0.6, -0.25, 0.6), 0.35, YELLOW)
    sparkle(c, (0.25, -0.25, 0.75), 0.22, YELLOW)


def icon_giro(c):
    place_weapon(c, "Machado", 0.85, 40)
    arc(c, (0, 0, 0), 0.9, 20, 320, 0.18, WHITE)
    arc(c, (0, 0, 0), 0.9, 20, 320, 0.36, GLOW_W)


def icon_corte_fundo(c):
    place_weapon(c, "Adaga", 0.8, 135, (-0.15, 0, -0.1))
    slash(c, (0.2, -0.2, 0.15), 1.5, 0.22, -50, RED)
    for k in range(4):
        sphere(c, (0.35 + rng.uniform(-0.15, 0.15), -0.25, -0.15 - k * 0.2), 0.05 + 0.02 * k, BLOOD, 1)


def icon_sombras(c):
    smoke = material("FX_Smoke", (0.12, 0.08, 0.18))
    for k in range(7):
        sphere(c, (rng.uniform(-0.6, 0.6), 0.2, rng.uniform(-0.6, 0.2)), rng.uniform(0.25, 0.4), smoke, 1)
    sphere(c, (0, 0.3, -0.1), 0.9, material("FX_GlowP", (0.5, 0.2, 0.9), emit=1.5, alpha=0.3))
    place_weapon(c, "Adaga", 0.75, 45, (0.1, -0.2, 0.15))


def icon_flecha_presa(c):
    arrow(c, (-0.75, -0.15, 0.55), (0.55, -0.15, -0.45))
    for k in range(4):
        ring(c, (-0.55 + k * 0.32, -0.25, -0.55 + (k % 2) * 0.06), 0.13, 0.06, STEEL)


def icon_chuva_flechas(c):
    for dx, dz in ((-0.6, 0.3), (-0.2, 0.55), (0.2, 0.3), (0.55, 0.6), (0.0, 0.0)):
        arrow(c, (dx - 0.25, -0.15, dz + 0.45), (dx + 0.15, -0.15, dz - 0.35))


def icon_escudo_arcano(c):
    place_weapon(c, "Cajado", 1.1, 45, (-0.3, 0, -0.3))
    for k in range(6):
        a = math.radians(k * 60 + 30)
        b = math.radians(k * 60 + 90)
        p = Vector((math.cos(a), 0, math.sin(a))) * 0.6 + Vector((0.25, -0.25, 0.25))
        q = Vector((math.cos(b), 0, math.sin(b))) * 0.6 + Vector((0.25, -0.25, 0.25))
        mid = (p + q) / 2
        box(c, mid, ((q - p).length, 0.03, 0.08), BLUE, rot=(0, -math.atan2((q - p).z, (q - p).x), 0))
    sphere(c, (0.25, -0.1, 0.25), 0.55, GLOW_B)


def icon_bola_fogo(c):
    fire = material("FX_Fire", (1, 0.22, 0.0), emit=5)
    sphere(c, (0.1, -0.2, 0.1), 0.45, ORANGE)
    sphere(c, (0.1, -0.3, 0.1), 0.28, YELLOW)
    flame(c, (0.1, -0.25, 0.35), 0.6, fire, YELLOW)
    for k in range(3):
        sphere(c, (-0.45 - k * 0.15, -0.1, -0.35 - k * 0.15), 0.14 - k * 0.03, fire, 1)
    sparks(c, (0.1, 0, 0.1), 0.6, 5, 0.18, YELLOW)


def icon_bencao(c):
    place_weapon(c, "Maca", 0.95, 45, (-0.2, 0, -0.2))
    sphere(c, (0.4, -0.1, 0.4), 0.45, GLOW_G)
    sparks(c, (0.35, 0, 0.35), 0.45, 7, 0.2, YELLOW)


def icon_santuario(c):
    ring(c, (0, 0.1, -0.35), 0.7, 0.1, GOLD)
    box(c, (0, -0.1, 0.2), (0.22, 0.06, 1.0), GOLD)
    box(c, (0, -0.1, 0.38), (0.65, 0.06, 0.22), GOLD)
    sphere(c, (0, 0.1, 0.0), 0.85, GLOW_GR)
    sparks(c, (0, 0, 0), 0.75, 5, 0.15, GREEN)


def icon_runa_fogo(c):
    place_weapon(c, "Runica", 1.05, 45, (-0.15, 0, -0.15))
    flame(c, (0.3, -0.3, 0.15), 0.7, material("FX_Fire", (1, 0.22, 0.0), emit=5), YELLOW)


def icon_runa_pedra(c):
    for k in range(5):
        a = math.radians(k * 72 + 20)
        box(c, (math.cos(a) * 0.55, 0.1, -0.55 + abs(math.sin(a)) * 0.2), (0.35, 0.2, 0.25), STONE, rot=(0, -a, 0))
    place_weapon(c, "Runica", 1.0, 180, (0, -0.15, 0.1))
    sparks(c, (0, 0, -0.5), 0.5, 4, 0.18, ORANGE)


ICONS = {
    "golpe": icon_golpe, "estocada": icon_estocada, "machadada": icon_machadada, "racha_escudo": icon_racha_escudo,
    "punhalada": icon_punhalada, "golpe_baixo": icon_golpe_baixo, "flechada": icon_flechada,
    "tiro_certeiro": icon_tiro_certeiro, "missil": icon_missil, "chama": icon_chama, "pancada": icon_pancada,
    "prece": icon_prece, "runa": icon_runa, "faca": icon_faca, "folego": icon_folego, "balsamo": icon_balsamo,
    "segundo_folego": icon_segundo_folego, "ate_a_morte": icon_ate_a_morte, "faisca": icon_faisca,
    "vinculo": icon_vinculo, "martelo_runico": icon_martelo_runico, "pele_de_pedra": icon_pele_de_pedra,
    "sopro": icon_sopro, "garras": icon_garras, "luz": icon_luz, "raio_de_luz": icon_raio_de_luz,
    "guarda_alta": icon_guarda_alta, "desafio": icon_desafio, "derrubar": icon_derrubar, "giro": icon_giro,
    "corte_fundo": icon_corte_fundo, "sombras": icon_sombras, "flecha_presa": icon_flecha_presa,
    "chuva_flechas": icon_chuva_flechas, "escudo_arcano": icon_escudo_arcano, "bola_fogo": icon_bola_fogo,
    "bencao": icon_bencao, "santuario": icon_santuario, "runa_fogo": icon_runa_fogo, "runa_pedra": icon_runa_pedra,
}

# ------------------------------------------------------------------ light, camera, render
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
cam.data.type = "ORTHO"
cam.data.ortho_scale = 2.3
cam.location = (0, -6, 0)
cam.rotation_euler = (math.radians(90), 0, 0)
scene.collection.objects.link(cam)
scene.camera = cam
for name, rot, energy in (("Key", (60, 0, -30), 3.5), ("Fill", (100, 0, 150), 1.2)):
    sun = bpy.data.objects.new(name, bpy.data.lights.new(name, "SUN"))
    sun.data.energy = energy
    sun.rotation_euler = [math.radians(a) for a in rot]
    scene.collection.objects.link(sun)
w = bpy.data.worlds.new("W")
scene.world = w
w.use_nodes = True
next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs["Color"].default_value = (0.35, 0.35, 0.35, 1)

cols = {}
for sid, fn in ICONS.items():
    col = bpy.data.collections.new("Icon_" + sid)
    scene.collection.children.link(col)
    fn(col)
    cols[sid] = col
for sid, col in cols.items():
    for other in cols.values():
        other.hide_render = other is not col
    scene.render.filepath = str(OUT / f"{sid}.png")
    bpy.ops.render.render(write_still=True)
print("RENDERED", len(cols))
