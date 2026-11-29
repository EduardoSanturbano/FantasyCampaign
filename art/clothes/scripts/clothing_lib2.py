
import bpy, bmesh, math, random
from mathutils import Vector, noise

PARTS = {
    "Torso": Vector((0, 0, 3)), "Left Arm": Vector((-1.5, 0, 3)), "Right Arm": Vector((1.5, 0, 3)),
    "Left Leg": Vector((-0.5, 0, 1)), "Right Leg": Vector((0.5, 0, 1)), "Head": Vector((0, 0, 4.6)),
}

def collection(name):
    col = bpy.data.collections.get(name)
    if not col:
        col = bpy.data.collections.new(name); bpy.context.scene.collection.children.link(col)
    return col

def clear_collection(name):
    col = bpy.data.collections.get(name)
    if col:
        for ob in list(col.objects): bpy.data.objects.remove(ob, do_unlink=True)

# ---------------------------------------------------------------- fabric materials
FABRICS = {
    # kind: (weave scale, weave strength, grain scale, grain strength, roughness)
    "linen":   (32.0, 0.09, 2.5, 0.10, 0.95),
    "wool":    (24.0, 0.07, 1.8, 0.14, 1.0),
    "knit":    (14.0, 0.22, 2.0, 0.08, 1.0),
    "canvas":  (28.0, 0.08, 2.2, 0.12, 0.9),
    "leather": (0.0, 0.0, 7.0, 0.14, 0.6),
}

def fabric(name, rgb, kind="linen"):
    """Cloth material: base color modulated by a woven pattern, fiber noise and
    ambient occlusion in the folds. Everything procedural (baked for Roblox later)."""
    scale, strength, gscale, gstrength, rough = FABRICS[kind]
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = rough
    nt.links.new(bsdf.outputs[0], out.inputs[0])
    coord = nt.nodes.new("ShaderNodeTexCoord")
    # Colors are authored as sRGB (0-255, like any image editor); Blender's color nodes are
    # scene-linear, so convert. Without this every color comes out lighter and washed out.
    def to_linear(c):
        c = c / 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    linear = [to_linear(c) for c in rgb]
    base = nt.nodes.new("ShaderNodeRGB"); base.outputs[0].default_value = (*linear, 1)

    # value that multiplies the base color
    value = None
    def mul(a, b):
        m = nt.nodes.new("ShaderNodeMath"); m.operation = "MULTIPLY"
        nt.links.new(a, m.inputs[0])
        if isinstance(b, float): m.inputs[1].default_value = b
        else: nt.links.new(b, m.inputs[1])
        return m.outputs[0]
    def lerp1(fac_out, strength):
        # 1 - strength + strength * fac
        m = nt.nodes.new("ShaderNodeMapRange")
        nt.links.new(fac_out, m.inputs["Value"])
        m.inputs["To Min"].default_value = 1 - strength; m.inputs["To Max"].default_value = 1.0
        return m.outputs[0]
    if strength > 0:
        # Straight threads on every face: sin(x + y) runs across the garment (vertical
        # threads/ribs on front, back and sides) and sin(z) gives the horizontal weft.
        sep = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(coord.outputs["Object"], sep.inputs[0])
        def math_node(op, a, b=None):
            m = nt.nodes.new("ShaderNodeMath"); m.operation = op
            for i, src in enumerate((a, b)):
                if src is None: continue
                if isinstance(src, float): m.inputs[i].default_value = src
                else: nt.links.new(src, m.inputs[i])
            return m.outputs[0]
        def stripes(coord_out):
            ang = math_node("MULTIPLY", coord_out, scale * 6.2832)
            sn = math_node("SINE", ang)
            return math_node("MULTIPLY_ADD", sn, 0.5) if False else math_node("ADD", math_node("MULTIPLY", sn, 0.5), 0.5)
        across = stripes(math_node("ADD", sep.outputs["X"], sep.outputs["Y"]))
        value = lerp1(across, strength)
        if kind != "knit":
            value = mul(value, lerp1(stripes(sep.outputs["Z"]), strength))
    n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = gscale; n.inputs["Detail"].default_value = 6.0
    nt.links.new(coord.outputs["Object"], n.inputs["Vector"])
    grain = lerp1(n.outputs["Fac"], gstrength * 2)
    value = grain if value is None else mul(value, grain)
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 0.25
    aof = nt.nodes.new("ShaderNodeMapRange"); nt.links.new(ao.outputs["AO"], aof.inputs["Value"])
    aof.inputs["To Min"].default_value = 0.55; aof.inputs["To Max"].default_value = 1.0
    value = mul(value, aof.outputs[0])
    col_mul = nt.nodes.new("ShaderNodeMix"); col_mul.data_type = "RGBA"; col_mul.blend_type = "MULTIPLY"
    col_mul.inputs[0].default_value = 1.0
    nt.links.new(base.outputs[0], col_mul.inputs[6])
    comb = nt.nodes.new("ShaderNodeCombineColor")
    for i in range(3): nt.links.new(value, comb.inputs[i])
    nt.links.new(comb.outputs[0], col_mul.inputs[7])
    nt.links.new(col_mul.outputs[2], bsdf.inputs["Base Color"])
    mat.diffuse_color = (*linear, 1)
    mat["fabric"] = kind
    return mat

# ---------------------------------------------------------------- cloth geometry
def _link(ob, col, part, mat, slot):
    ob.data.materials.clear(); ob.data.materials.append(mat)
    ob["attach"] = part; ob["color_slot"] = slot; ob["fabric"] = mat.get("fabric", "")
    for c in list(ob.users_collection): c.objects.unlink(ob)
    col.objects.link(ob)
    return ob

def frustum_mesh(name, bottom, top, height, cuts=6):
    """Box with full bottom size (w, d), full top size (w, d) and full height, centered at origin."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        w, d = (top if v.co.z > 0 else bottom)
        v.co.x *= w; v.co.y *= d; v.co.z *= height
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    return me

def cloth(name, col, part, bottom, top, height, offset=(0, 0, 0), mat=None, slot="primary",
          folds=(), noise_amp=0.012, cuts=8, rot=(0, 0, 0), bevel=0.03, open_top=False, open_bottom=False, seed=0):
    """A boxy garment piece with subtle cloth folds pushed along the surface normal.
    folds: list of (kind, amplitude, frequency, zmin, zmax) in local coordinates, kinds:
      'h' horizontal ripples (bunching), 'v' vertical drapes, 'd' diagonal pulls."""
    me = frustum_mesh(name, bottom, top, height, cuts)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    bm = bmesh.new(); bm.from_mesh(me)
    bm.normal_update()
    rnd = random.Random(name + str(seed))
    phase = rnd.uniform(0, 6.28)
    for v in bm.verts:
        p = v.co; nrm = v.normal
        d = 0.0
        for kind, amp, freq, zmin, zmax in folds:
            if not (zmin <= p.z <= zmax): continue
            # fade out at the ends of the band
            t = (p.z - zmin) / max(zmax - zmin, 1e-6)
            fade = math.sin(math.pi * t) ** 0.6
            if kind == "h":
                d += amp * fade * math.sin(p.z * freq * 6.283 + phase + 0.6 * math.sin(p.x * 3 + p.y * 3))
            elif kind == "v":
                d += amp * fade * math.sin((p.x + p.y) * freq * 6.283 + phase)
            elif kind == "d":
                d += amp * fade * math.sin((p.x * 0.8 + p.z) * freq * 6.283 + phase)
        d += noise_amp * noise.noise(p * 3.1 + Vector((rnd.random(), rnd.random(), rnd.random())) * 10)
        # keep vertical edges (corners) steadier so the silhouette stays blocky
        corner = min(1.0, (abs(abs(p.x) - max(bottom[0], top[0]) / 2) + abs(abs(p.y) - max(bottom[1], top[1]) / 2)) * 6)
        v.co = p + nrm * d * (0.35 + 0.65 * corner)
    if open_top or open_bottom:
        kill = [f for f in bm.faces if (open_top and f.normal.z > 0.9) or (open_bottom and f.normal.z < -0.9)]
        bmesh.ops.delete(bm, geom=kill, context="FACES")
    bm.to_mesh(me); bm.free()
    for poly in me.polygons: poly.use_smooth = True
    if open_top or open_bottom:
        s = ob.modifiers.new("Thickness", "SOLIDIFY"); s.thickness = 0.04; s.offset = 1
    if bevel:
        b = ob.modifiers.new("Bevel", "BEVEL"); b.width = bevel; b.segments = 2; b.limit_method = "ANGLE"
        b.angle_limit = math.radians(50)
    ob.modifiers.new("Smooth", "WEIGHTED_NORMAL") if hasattr(bpy.types, "WeightedNormalModifier") else None
    ob.location = PARTS[part] + Vector(offset)
    ob.rotation_euler = [math.radians(a) for a in rot]
    return _link(ob, col, part, mat, slot)

def plate(name, col, part, size, offset=(0, 0, 0), mat=None, slot="primary", rot=(0, 0, 0), bevel=0.015, cuts=2):
    """Flat hard piece (straps, buckles, seams): a thin box, no folds."""
    return cloth(name, col, part, (size[0], size[1]), (size[0], size[1]), size[2],
                 offset=offset, mat=mat, slot=slot, folds=(), noise_amp=0.002, cuts=cuts, rot=rot, bevel=bevel)
