"""Compares today's battle icons with the proposal (art/icons/v2) in the action bar's real size."""
import base64, re
from pathlib import Path
H = Path(__file__).resolve().parent; R = H.parents[2]
rules = (R/"src/shared/CombatRules.luau").read_text(encoding="utf-8")
name = {m[0]: (m[1], m[2]) for m in re.findall(r'id = "(\w+)", name = "([^"]+)".*?die = (\d+)', rules)}
cells = {m[0]: (int(m[1]), int(m[2])) for m in re.findall(r"(\w+) = \{ (\d+), (\d+) \}", (R/"src/shared/ActionIcons.luau").read_text(encoding="utf-8"))}
b64 = lambda p: base64.b64encode(p.read_bytes()).decode()
atlas = "data:image/png;base64," + b64(R/"art/icons/export/ActionIcons.png")
font = b64(next((Path.home()/"AppData/Local/Roblox/Versions").glob("*/content/fonts/Fondamento-Regular.ttf")))
new = lambda i: "data:image/svg+xml;base64," + b64(R/f"art/icons/v2/svg/{i}.svg")
def slot(i, v, off=False):
    n, d = name[i]; x, y = cells[i]
    pic = f'<i style="background:url({atlas}) -{x/2}px -{y/2}px/512px 320px"></i>' if v == 1 else f'<i style="background:url({new(i)}) 0 0/64px"></i>'
    return f'<div class="cell{" off" if off else ""}"><div class="slot v{v}">{pic}<s><u></u><em>d{d}</em></s></div><p>{n}</p></div>'
G = [("Espada", "golpe estocada guarda_alta desafio".split()), ("Machado", "machadada racha_escudo derrubar giro".split()), ("Adaga", "punhalada golpe_baixo corte_fundo sombras".split()),
     ("Arco", "flechada tiro_certeiro flecha_presa chuva_flechas".split()), ("Cajado", "missil chama escudo_arcano bola_fogo".split()), ("Maça", "pancada prece bencao santuario".split()),
     ("Lâmina rúnica", "runa runa_fogo runa_pedra".split()), ("Todos", "faca folego balsamo".split()), ("Raças", "segundo_folego ate_a_morte faisca vinculo martelo_runico pele_de_pedra sopro garras luz raio_de_luz".split())]
bar = "runa estocada runa_pedra runa_fogo faca folego faisca vinculo".split()
row = lambda v: '<div class="bar">' + "".join(slot(i, v, i in ("estocada", "faca")) for i in bar) + "</div>"
big = "".join(f'<section class="n{len(l)}"><h3>{g}</h3><div class="grid">' + "".join(f'<figure><img src="{new(i)}"><figcaption>{name[i][0]}</figcaption></figure>' for i in l) + "</div></section>" for g, l in G)
(H/"icones.html").write_text(f"""<!doctype html><meta charset=utf-8><title>Ícones de batalha</title><style>
@font-face{{font-family:F;src:url(data:font/ttf;base64,{font})}}*{{box-sizing:border-box}}body{{margin:0;padding:30px 36px;background:#17110d;color:#eadfca;font-family:F,serif;max-width:1240px}}
h2{{color:#f0c86e;font-weight:400;font-size:28px;margin:6px 0 12px}}h3{{color:#d9b46a;font-weight:400;font-size:22px;margin:24px 0 8px}}
.scene{{background:linear-gradient(#8d8a5a,#6d6a3c);border-radius:10px;padding:26px 20px 14px;margin-bottom:24px}}.bar{{display:flex;gap:20px;justify-content:center;zoom:1.35}}
.cell{{width:64px;position:relative}}.cell p{{margin:9px -13px 0;text-align:center;font-size:17px;line-height:.9;text-shadow:0 0 3px #000,0 1px 3px #000,0 0 2px #000}}
.slot{{width:64px;height:64px;background:#18130f;border:1px solid #8a6a3a;border-radius:4px;position:relative}}.slot i{{position:absolute;inset:0;border-radius:3px;overflow:hidden}}
.off i{{opacity:.4}}.off .v2 i{{filter:grayscale(.85) brightness(.75);opacity:1}}.off p{{color:#a89878}}
.slot s{{position:absolute;right:-10px;bottom:-8px;width:38px;height:38px;text-decoration:none}}.slot u{{position:absolute;inset:14%;transform:rotate(45deg);background:#1e160e;border:1.6px solid #f0c86e}}.slot em{{position:absolute;inset:0;display:grid;place-items:center;font-style:normal;color:#f0c86e;font-size:16px}}
section{{display:inline-block;vertical-align:top;margin-right:18px}}section.n4,section.n3{{width:572px;margin-right:0}}section.n10{{display:block;margin:0}}.grid{{display:flex;flex-wrap:wrap;gap:16px}}figure{{margin:0;width:128px;text-align:center;font-size:19px}}figure img{{width:128px;border-radius:12px;display:block;margin-bottom:4px}}</style>
<h2>Hoje</h2><div class=scene>{row(1)}</div><h2>Proposta</h2><div class=scene>{row(2)}</div><h2>Os 40, de perto</h2>{big}""", encoding="utf-8")
