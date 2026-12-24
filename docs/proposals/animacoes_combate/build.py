"""Builds animacoes.html: today's motions (read from client/CombatAnims.luau) beside the proposal's
(anims.js), played by engine.js with the game's own weapons (art/combat/export/Weapons.glb)."""
import json, re, struct
from pathlib import Path
H = Path(__file__).resolve().parent; R = H.parents[2]
# ---- the weapons
d = (R/"art/combat/export/Weapons.glb").read_bytes(); n = struct.unpack("<I", d[12:16])[0]
g = json.loads(d[20:20+n]); b = d[28+n:]
def acc(i):
    a = g["accessors"][i]; v = g["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    f, k = {5126: ("f", 4), 5123: ("H", 2), 5125: ("I", 4), 5121: ("B", 1)}[a["componentType"]]; c = {"SCALAR": 1, "VEC3": 3}[a["type"]]
    st = v.get("byteStride", k*c); return [struct.unpack_from("<%d%s" % (c, f), b, o + st*j) for j in range(a["count"])]
out = {}
for x in g["nodes"]:
    if "__" not in x["name"]: continue
    p, m = x["name"].split("__"); t = x.get("translation", [0, 0, 0]); tri = []
    for q in g["meshes"][x["mesh"]]["primitives"]:
        v = acc(q["attributes"]["POSITION"])
        for (i,) in acc(q["indices"]): tri += [round(-(v[i][0]+t[0]), 3), round(v[i][1]+t[1], 3), round(-(v[i][2]+t[2]), 3)]
    out.setdefault(p, []).append([m, tri])
out["ArcoSolto"] = [e for e in out["Arco"] if e[0] != "Dark"]; out.pop("Faca", None)
# ---- today's motions: Luau tables into JS
s = (R/"src/campaign/client/CombatAnims.luau").read_text(encoding="utf-8").replace("\r\n", "\n")
s = re.sub(r"--[^\n]*", "", s)
def js(x):
    x = x.replace("Vector3.new(", "V(").replace("math.pi", "Math.PI")
    x = re.sub(r"\(function\(\).*?end\)\(\)", "JUMP", x, flags=re.S); r = []; st = []; i = 0
    while i < len(x):
        c = x[i]
        if c == "{":
            obj = bool(re.match(r"\{\s*(\w+\s*=|\})", x[i:])); st.append(obj); r.append("{" if obj else "[")
        elif c == "}": r.append("}" if st.pop() else "]")
        elif c == "=" and st and st[-1]: r.append(":")
        else: r.append(c)
        i += 1
    x = "".join(r); x = re.sub(r"^local (\w+)(?:\s*:[^=\n]*)?\s*=", r"const \1 =", x, flags=re.M); return x
ga = s[s.index("local GUARD:"):s.index("local BY_KIND")]
ga = "const GUARD = " + ga[ga.index("= {")+2:]
a1 = s[s.index("local OVERHEAD_TWO"):s.index("local function kneel")]
a2 = s[s.index("local ACTIONS:"):s.index("function CombatAnims.Pick")]; a2 = "local ACTIONS = " + a2[a2.index("= {")+2:]
old = ("const {OLD, OLDG} = (() => { const V = (...a) => a, S = 1.85;\n" + js(ga) + js(a1)
       + "const kneel = p => ({...p, pos: [0, -.65, 0], rh: [1.45, .05], lh: [-.35, .05]}), JUMP = {...OVERHEAD_TWO, pos: [0, 1.1, -.3], rh: [.6, .1], lh: [.3, .1]};\n" + js(a2)
       + "const G2 = {}; for (const k in GUARD) G2[k] = GUARD[k].pose; return {OLD: ACTIONS, OLDG: G2}; })();")
CSS = """*{box-sizing:border-box}body{margin:0;height:100vh;display:grid;grid-template-columns:230px 1fr;background:#17110d;color:#eadfca;font:15px Georgia,serif}
nav{overflow:auto;padding:10px 12px 30px;scrollbar-color:#5a4630 #17110d}h2{color:#f0c86e;font-weight:400;font-size:21px;margin:14px 0 0}h3{font-weight:400;font-size:13px;color:#a8906a;margin:12px 0 4px}
button{font:inherit;color:inherit;background:#241b14;border:1px solid #4a3826;border-radius:5px;padding:5px 10px;cursor:pointer;transition:.12s}nav button{display:block;width:100%;text-align:left;margin:3px 0}button:hover{background:#3a2b1e;border-color:#c39a4a;transform:translateX(2px)}button.on{background:#5a421f;border-color:#f0c86e;color:#ffe9b0}
main{display:grid;grid-template-rows:1fr auto;min-width:0;min-height:0}#stage{position:relative;min-height:0;overflow:hidden;background:#0d0906}#stage canvas{position:absolute;inset:0;width:100%;height:100%;cursor:grab;touch-action:none}
.tag{position:absolute;z-index:2;pointer-events:none;color:#fff;font-size:20px;text-shadow:0 1px 4px #000,0 0 2px #000}#miss{left:20%;top:26%;transform:translateX(-50%);font-size:34px;color:#e8e2d2}
footer{display:flex;gap:10px;align-items:center;padding:10px 16px;flex-wrap:wrap}#title{color:#f0c86e;font-size:22px}#of{color:#a8906a;font-size:14px}#bar{flex:1;min-width:160px;accent-color:#f0c86e}"""
html = f"""<!doctype html><html lang=pt-BR><meta charset=utf-8><meta name=viewport content="width=device-width"><title>Animações de combate</title><style>{CSS}</style>
<nav></nav><main><div id=stage><div class=tag style="left:14px;top:10px">Hoje</div><div class=tag id=new>Proposta</div><div class=tag id=miss></div></div>
<footer><span id=title></span><span id=of></span><input id=bar type=range min=0 max=3 step=.01><button id=play>❚❚</button><button data-s=1 class=on>1×</button><button data-s=.5>½×</button><button data-s=.2>⅕×</button></footer></main>
<script>const MESHES={json.dumps(out, separators=(",", ":"))};\n{old}\n{(H/'anims.js').read_text(encoding='utf-8')}\n{(H/'engine.js').read_text(encoding='utf-8')}\n{(H/'page.js').read_text(encoding='utf-8')}</script>"""
(H/"animacoes.html").write_text(html, encoding="utf-8"); print(len(html)//1024, "KB")
