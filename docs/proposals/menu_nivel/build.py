"""Builds the clickable mockup of the new level-up screen (a proposal, not in the game):
    python build.py  ->  menu_nivel.html (everything embedded). #antes / #depois open a fixed state.
The example: an Elf with a bow reaching level 4 (values from shared/Progression and CombatRules)."""
import base64, glob
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]


def b64(p, kind):
    return f"data:{kind};base64," + base64.b64encode(Path(p).read_bytes()).decode()


font = b64(sorted(glob.glob(str(Path.home() / "AppData/Local/Roblox/Versions/*/content/fonts/Fondamento-Regular.ttf")))[0], "font/ttf")
icon = {k: b64(ROOT / f"art/icons/out/{k}.png", "image/png") for k in ("faisca", "vinculo", "chuva_flechas", "tiro_certeiro", "flecha_presa")}
race = b64(ROOT / "art/races/export/symbols/Race_Elf.png", "image/png")

html = r"""<!DOCTYPE html><html lang="pt-BR"><head><meta charset="utf-8"><title>Menu de nível</title><style>
@font-face{font-family:F;src:url(%FONT%)}
*{box-sizing:border-box;margin:0;user-select:none}
html,body{height:100%;background:#0c0a09;overflow:hidden;font-family:F,serif;color:#e2d6c0}
#s{position:absolute;left:50%;top:50%;width:1280px;height:720px;transform-origin:0 0;
 background:radial-gradient(520px 430px at 50% 42%,#5a3f20 0,#2b1d11 55%,#120d0a 100%)}
.rays{position:absolute;left:50%;top:300px;width:1100px;height:1100px;margin:-550px;opacity:.13;
 background:repeating-conic-gradient(#e8bc64 0 6deg,transparent 6deg 20deg);
 -webkit-mask:radial-gradient(circle,#000 12%,transparent 58%);animation:sp 90s linear infinite}
@keyframes sp{to{transform:rotate(360deg)}}
.race{position:absolute;left:50%;top:300px;width:430px;margin:-215px;opacity:.2;filter:sepia(1)}
.hero{position:absolute;left:50%;top:150px;margin-left:-105px;width:210px}
.lvl{position:absolute;left:0;right:0;top:18px;text-align:center;font-size:30px;color:#e8bc64}
.lvl b{display:block;font-size:104px;line-height:84px;font-weight:400;color:#ffe3a0;text-shadow:0 0 34px #e8a83c}
.at{position:absolute;width:410px;height:112px;cursor:pointer;transition:transform .16s cubic-bezier(.3,1.7,.5,1)}
.at:hover{transform:scale(1.05)} .at:active{transform:scale(.97)}
.L{left:50px}.R{right:50px}
.at .bg{position:absolute;inset:14px 0;background:linear-gradient(90deg,#1a120cf0,#1a120c00);border-top:1px solid #8a6a3c66;border-bottom:1px solid #8a6a3c66}
.R .bg{transform:scaleX(-1)} .at:hover .bg{background:linear-gradient(90deg,#5c3f1cf0,#5c3f1c00)}
.med{position:absolute;top:8px;width:96px;height:96px} .L .med{left:0}.R .med{right:0}
.med svg{position:absolute;inset:0} .num{position:absolute;inset:0;line-height:94px;text-align:center;font-size:52px;color:#fff3d6}
.nm{position:absolute;top:36px;font-size:32px} .L .nm{left:112px}.R .nm{right:112px}
.up{color:#8fe07a;font-size:26px;margin:0 8px}
.ic{position:absolute;top:22px;width:68px;height:68px;background:#241b17;border:2px solid #5a4630;border-radius:8px;transition:.3s} .L .ic{right:8px}.R .ic{left:8px}
.ic img{width:100%;opacity:.35;filter:grayscale(1);transition:.3s}
.ic i{position:absolute;right:-12px;bottom:-12px;width:34px;height:34px;line-height:32px;text-align:center;border-radius:50%;background:#1a120c;border:2px solid #b98a45;font-style:normal;font-size:22px;color:#e8bc64}
.ic.on{border-color:#ffd983;box-shadow:0 0 24px #e8a83c;transform:scale(1.12)} .ic.on img{opacity:1;filter:none} .ic.on i{display:none}
.at.sp path{stroke:#ffe3a0;fill:#7d4f17} .at.sp .med{filter:drop-shadow(0 0 14px #e8a83c)}
.aff{position:absolute;top:0;width:30px;height:30px} .L .aff{left:80px}.R .aff{right:80px}
.gem{position:absolute;left:50%;top:492px;width:46px;height:46px;margin-left:-23px;transform:rotate(45deg);background:linear-gradient(135deg,#fff2c4,#e8a83c 55%,#9a5c14);border:2px solid #fff0c0;box-shadow:0 0 30px #ffc04c;transition:.45s cubic-bezier(.5,0,.3,1);animation:p 1.4s infinite alternate;pointer-events:none}
@keyframes p{to{box-shadow:0 0 50px #ffd070}}
.gem.gone{animation:none;opacity:0}
.ok{position:absolute;left:50%;top:484px;width:230px;height:60px;margin-left:-115px;border-radius:8px;border:2px solid #e8bc64;background:#6b4420;color:#ffe9b8;font:30px F;cursor:pointer;opacity:0;pointer-events:none;transform:scale(.7);transition:.3s cubic-bezier(.3,1.7,.5,1)}
.ok.on{opacity:1;pointer-events:auto;transform:none}.ok.on:hover{transform:scale(1.07);background:#8a5a28}
.road{position:absolute;left:190px;right:190px;top:632px;height:4px;background:#5a4630} .road u{position:absolute;left:0;top:0;height:4px;width:33.33%;background:#e8bc64;box-shadow:0 0 10px #e8a83c}
.n{position:absolute;top:2px;width:26px;height:26px;margin:-13px;border-radius:50%;background:#1c1410;border:2px solid #5a4630;text-align:center;font-size:20px;line-height:74px;color:#96897a}
.n.d{background:#e8bc64;border-color:#ffe3a0;color:#e8bc64}
.n.k{width:62px;height:62px;margin:-31px;border-radius:10px;background:#2a1f18;border-color:#e8bc64;line-height:96px;padding:0} .n.k img{position:absolute;inset:2px;width:54px}
.n.k span{position:absolute;left:0;right:0;top:26px}
.n.new{transform:scale(1.35);box-shadow:0 0 36px #7fe8c0;border-color:#b9ffe2;z-index:2}
.n.new span{display:none}
.newn{position:absolute;left:50%;margin-left:-260px;top:556px;width:220px;text-align:center;font-size:28px;color:#c4ffe6;text-shadow:0 0 14px #2b8a68}
.hp{position:absolute;left:50%;top:444px;margin-left:-80px;width:160px;text-align:center;font-size:28px;color:#ff9a8a}
</style></head><body><div id="s"><div class="rays"></div><img class="race" src="%RACE%">
<svg class="hero" viewBox="0 -12 210 290"><g stroke="#1c120a" stroke-width="2">
<rect x="73" y="0" width="64" height="60" rx="13" fill="#dcb898"/><path d="M68 34V8Q70-8 105-8 140-8 142 8V34L132 18 118 24 104 16 88 24 78 18Z" fill="#c9a55a"/>
<path d="M73 26 58 18 73 40ZM137 26 152 18 137 40Z" fill="#dcb898"/>
<rect x="55" y="62" width="100" height="104" fill="#4c6b3c"/><rect x="4" y="62" width="49" height="60" fill="#5d8049"/><rect x="157" y="62" width="49" height="60" fill="#5d8049"/>
<rect x="4" y="122" width="49" height="44" fill="#dcb898"/><rect x="157" y="122" width="49" height="44" fill="#dcb898"/>
<rect x="55" y="150" width="100" height="16" fill="#6b4420"/><rect x="55" y="168" width="49" height="104" fill="#4a3524"/><rect x="106" y="168" width="49" height="104" fill="#4a3524"/>
<path d="M55 62 72 62 155 146 155 164Z" fill="#6b4420"/></g><g fill="#1c120a"><rect x="88" y="30" width="6" height="11"/><rect x="116" y="30" width="6" height="11"/></g></svg>
<div class="lvl">Nível<b>4</b></div><div class="hp">♥ <span id="hp">24</span></div>
<div id="ats"></div><div class="gem" id="gem"></div><button class="ok" id="ok">Confirmar</button>
<div class="newn">Vínculo</div><div class="road"><u></u><div id="road"></div></div></div>
<script>
const I=%ICONS%,RACE="%RACE%";
// attribute: value, gained at this level by the race, the bow's next action it opens [icon, value]
const A=[["Força",1],["Agilidade",6,1],["Vigor",2],["Intelecto",7,1],["Percepção",3,0,["chuva_flechas",4]],["Carisma",1]];
let spent=-1;const $=x=>document.getElementById(x);
$("ats").innerHTML=A.map((a,i)=>`<div class="at ${i<3?"L":"R"}" data-i="${i}" style="top:${132+i%3*122}px"><div class="bg"></div>
<div class="med"><svg viewBox="0 0 96 96"><path d="M48 3 87 25V71L48 93 9 71V25Z" fill="#33241a" stroke="#b98a45" stroke-width="3"/></svg><div class="num"></div></div>
${a[2]?`<img class="aff" src="${RACE}">`:""}<div class="nm"></div>${a[3]?`<div class="ic"><img src="${I[a[3][0]]}"><i>${a[3][1]}</i></div>`:""}</div>`).join("");
$("road").innerHTML=[...Array(10)].map((_,k)=>{const n=k+1,s={2:"faisca",4:"vinculo"}[n];
return `<div class="n ${s?"k":""} ${n<=4?"d":""} ${n==4?"new":""}" style="left:${k*100/9}%;${s?"background:#2a1f18":""}">${s?`<img src="${I[s]}">`:""}<span>${n}</span></div>`}).join("");
function draw(){document.querySelectorAll(".at").forEach((e,i)=>{const a=A[i],on=spent==i,v=a[1]+(on?1:0),up=(a[2]||0)+(on?1:0);
e.classList.toggle("sp",on);e.querySelector(".num").textContent=v;
const t=up?`<span class="up">+${up}</span>`:"";e.querySelector(".nm").innerHTML=i<3?a[0]+t:t+a[0];
if(a[3])e.querySelector(".ic").classList.toggle("on",v>=a[3][1]);});
$("hp").textContent=24+(spent==2?3:0);$("ok").classList.toggle("on",spent>=0);const g=$("gem");g.classList.toggle("gone",spent>=0);
g.style.left=spent<0?"50%":(spent<3?98:1182)+"px";g.style.top=spent<0?"492px":(165+spent%3*122)+"px";}
document.querySelectorAll(".at").forEach(e=>e.onclick=()=>{const i=+e.dataset.i;spent=spent==i?-1:i;draw()});
$("ok").onclick=()=>{spent=-1;draw()};
if(location.hash=="#depois")spent=4;draw();
function fit(){const k=Math.min(innerWidth/1280,innerHeight/720);$("s").style.transform=`scale(${k}) translate(-50%,-50%)`}onresize=fit;fit();
</script></body></html>"""
import json
html = html.replace("%FONT%", font).replace("%RACE%", race).replace("%ICONS%", json.dumps(icon))
(HERE / "menu_nivel.html").write_text(html, encoding="utf-8")
