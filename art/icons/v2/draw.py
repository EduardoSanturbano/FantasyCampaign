"""The battle actions' icons, second version: 2D, drawn in code (SVG, 512 x 512), one per action
of shared/CombatRules. PROPOSAL (docs/proposals/icones_batalha): not in the game yet.

    python draw.py            writes svg/<id>.svg and sheet.html

One language for all: a tile lit from behind whose colour says what the action does (steel red =
a blow, ember = fire, violet/blue = magic, green = life, gold = light, ...), one big motif in dark
ink outline, lit from the upper left, and the movement or the effect in light around it.
"""
import math, random
from pathlib import Path

HERE = Path(__file__).resolve().parent
INK = "#140c0a"

# ------------------------------------------------------------------ the tile's light, by family
BG = {
    "blow": ("#a8432c", "#4a1712", "#160807"), "fire": ("#d8641c", "#5c1c0a", "#170705"),
    "stone": ("#8d7a60", "#40352a", "#130f0b"), "shadow": ("#6a4a9a", "#2a1a48", "#0b0714"),
    "hunt": ("#6f8a3a", "#2c3c18", "#0c1207"), "arcane": ("#3f74c8", "#182f66", "#070d20"),
    "fey": ("#a052c4", "#431c60", "#12071c"), "life": ("#3fa06a", "#154a32", "#06160f"),
    "holy": ("#d6a544", "#6a4414", "#1c1006"), "blood": ("#b02430", "#4c0c16", "#160408"),
}

DEFS = """
<linearGradient id="steelL" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset=".5" stop-color="#cfd8e2"/><stop offset="1" stop-color="#93a0b0"/></linearGradient>
<linearGradient id="steelD" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#8f9cad"/><stop offset="1" stop-color="#4a5464"/></linearGradient>
<linearGradient id="iron" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#8a8f98"/><stop offset=".5" stop-color="#565b66"/><stop offset="1" stop-color="#2c3038"/></linearGradient>
<linearGradient id="gold" x1="0" y1="0" x2="0.6" y2="1"><stop offset="0" stop-color="#ffeaa0"/><stop offset=".45" stop-color="#e3a93a"/><stop offset="1" stop-color="#84501a"/></linearGradient>
<linearGradient id="wood" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#b8804a"/><stop offset=".5" stop-color="#84542c"/><stop offset="1" stop-color="#4a2c16"/></linearGradient>
<linearGradient id="leather" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#8a4a34"/><stop offset="1" stop-color="#3c1c14"/></linearGradient>
<linearGradient id="stoneG" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#d6cbb8"/><stop offset=".5" stop-color="#958a7a"/><stop offset="1" stop-color="#4c443a"/></linearGradient>
<linearGradient id="fire1" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ff9a2a"/><stop offset=".6" stop-color="#ee4a16"/><stop offset="1" stop-color="#a81c10"/></linearGradient>
<linearGradient id="fire2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffd84a"/><stop offset="1" stop-color="#ff8a1e"/></linearGradient>
<linearGradient id="fire3" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#ffe884"/></linearGradient>
<linearGradient id="redG" x1="0" y1="0" x2=".6" y2="1"><stop offset="0" stop-color="#ff8a78"/><stop offset=".4" stop-color="#de2c34"/><stop offset="1" stop-color="#7c0c20"/></linearGradient>
<linearGradient id="leaf" x1="0" y1="0" x2=".7" y2="1"><stop offset="0" stop-color="#d8ffb0"/><stop offset=".5" stop-color="#5cc870"/><stop offset="1" stop-color="#1c6a48"/></linearGradient>
<linearGradient id="blueG" x1="0" y1="0" x2=".6" y2="1"><stop offset="0" stop-color="#e8fbff"/><stop offset=".45" stop-color="#5ab4ff"/><stop offset="1" stop-color="#1c48b8"/></linearGradient>
<linearGradient id="feyG" x1="0" y1="0" x2=".6" y2="1"><stop offset="0" stop-color="#fff0ff"/><stop offset=".45" stop-color="#e08aff"/><stop offset="1" stop-color="#7a2cc0"/></linearGradient>
<linearGradient id="cloth" x1="0" y1="0" x2=".7" y2="1"><stop offset="0" stop-color="#7a62a8"/><stop offset=".5" stop-color="#3c2a60"/><stop offset="1" stop-color="#160c28"/></linearGradient>
<linearGradient id="bone" x1="0" y1="0" x2=".5" y2="1"><stop offset="0" stop-color="#fffbe8"/><stop offset=".55" stop-color="#ddcfae"/><stop offset="1" stop-color="#8a7654"/></linearGradient>
<radialGradient id="flare"><stop offset="0" stop-color="#fff" stop-opacity="1"/><stop offset=".3" stop-color="#fff" stop-opacity=".55"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
<filter id="blur6" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="6"/></filter>
<filter id="blur16" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="16"/></filter>
<filter id="drop" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="7" dy="12" stdDeviation="8" flood-color="#000" flood-opacity=".6"/></filter>
<filter id="paint" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".012 .02" numOctaves="4" seed="7"/><feColorMatrix values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  1.6 0 0 0 -.62"/></filter>
"""


# ------------------------------------------------------------------ strokes of the pen
def P(d, fill="none", ink=INK, w=8, more=""):
    return f'<path d="{d}" fill="{fill}" stroke="{ink}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" {more}/>'


def F(d, fill, op=1.0, more=""):  # a flat of light or shade, no ink
    return f'<path d="{d}" fill="{fill}" opacity="{op}" {more}/>'


def L(d, color, w, op=1.0):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" opacity="{op}"/>'


def poly(pts):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + "Z"


def circ(x, y, r, fill, ink=INK, w=8, op=1.0):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}" stroke="{ink}" stroke-width="{w}" opacity="{op}"/>'


def at(s, x=256, y=256, rot=0, k=1.0, kx=None, more=""):
    return f'<g transform="translate({x} {y}) rotate({rot}) scale({kx if kx is not None else k} {k})" {more}>{s}</g>'


def drop(s):
    return f'<g filter="url(#drop)">{s}</g>'


def glow(s, op=.9, f="blur16"):
    return f'<g filter="url(#{f})" opacity="{op}">{s}</g>'


def flare(x, y, r, color="#fff", op=1.0):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}" opacity="{op*.5}" filter="url(#blur16)"/><circle cx="{x}" cy="{y}" r="{r*.8}" fill="url(#flare)" opacity="{op}"/>'


def star(x, y, r, color="#fff", pinch=.16, n=4, rot=0, op=1.0):
    pts = []
    for i in range(n * 2):
        a = math.radians(rot - 90) + i * math.pi / n
        q = r if i % 2 == 0 else r * pinch
        pts.append((x + math.cos(a) * q, y + math.sin(a) * q))
    return F(poly(pts), color, op)


def swoosh(cx, cy, r, a0, a1, w, color, op=1.0, squash=1.0, rot=0, lead=.72):
    """the light a blade leaves: thin where it began, widest near its end"""
    out, inn, N = [], [], 44
    for i in range(N + 1):
        t = i / N
        a = math.radians(a0 + (a1 - a0) * t)
        ww = w * (math.sin(math.pi * min(1, t / lead) / 2) if t < lead else math.cos(math.pi / 2 * (t - lead) / (1 - lead)))
        out.append((math.cos(a) * r, math.sin(a) * r * squash))
        inn.append((math.cos(a) * (r - ww), math.sin(a) * (r - ww) * squash))
    return f'<g transform="translate({cx} {cy}) rotate({rot})">' + F(poly(out + inn[::-1]), color, op) + "</g>"


def slash(cx, cy, r, a0, a1, w, color, hot="#fff", squash=1.0, rot=0):
    g = dict(squash=squash, rot=rot)
    return (glow(swoosh(cx, cy, r + 6, a0, a1, w * 1.2, color, 1, **g), .8) + swoosh(cx, cy, r, a0, a1, w, color, .95, **g)
            + swoosh(cx, cy, r - w * .08, a0 + (a1 - a0) * .12, a1, w * .5, hot, .95, **g))


def streak(x0, y0, x1, y1, w, color="#fff", op=.9):
    """a line of speed: a needle fading at its tail (x0, y0)"""
    dx, dy = x1 - x0, y1 - y0
    d = math.hypot(dx, dy)
    nx, ny = -dy / d * w / 2, dx / d * w / 2
    q = .8
    return F(poly([(x0, y0), (x0 + dx * q + nx, y0 + dy * q + ny), (x1, y1), (x0 + dx * q - nx, y0 + dy * q - ny)]), color, op)


def burst(x, y, r, color, hot="#fff", n=11, seed=1, inner=.42):
    rnd = random.Random(seed)
    def ring(k):
        pts = []
        for i in range(n * 2):
            a = i * math.pi / n + .2
            q = r * k * (rnd.uniform(.72, 1.08) if i % 2 == 0 else inner)
            pts.append((x + math.cos(a) * q, y + math.sin(a) * q))
        return poly(pts)
    a = ring(1)
    return glow(F(a, color), .9) + P(a, color, INK, 7) + F(ring(.62), hot, .95)


def drops(pts, fill="url(#redG)"):
    out = ""
    for x, y, r, rot in pts:
        out += at(P(f"M0 {-r*1.9} C{r*.5} {-r*.9} {r} {-r*.2} {r} {r*.25} A{r} {r} 0 0 1 {-r} {r*.25} C{-r} {-r*.2} {-r*.5} {-r*.9} 0 {-r*1.9}Z", fill, INK, 6)
                  + f'<ellipse cx="{-r*.35}" cy="{r*.1}" rx="{r*.2}" ry="{r*.36}" fill="#fff" opacity=".7"/>', x, y, rot)
    return out


# ------------------------------------------------------------------ the arms (point up, the fist at 0,0)
def grip(top, bottom, w=26):
    s = P(f"M{-w/2} {top}H{w/2}V{bottom}H{-w/2}Z", "url(#leather)")
    y = top + 14
    while y < bottom - 4:
        s += L(f"M{-w/2+3} {y+7}L{w/2-3} {y-5}", "#c98a62", 3.5, .8)
        y += 15
    return s


def sword(length=300, w=56, rune=None, guard="url(#gold)"):
    h = w / 2
    t = -44 - length
    s = grip(-30, 62)
    s += circ(0, 78, 21, guard) + f'<circle cx="-6" cy="71" r="6" fill="#fff" opacity=".75"/>'
    s += P(f"M{-h} -44L{-h*.86} {t+58}L0 {t}L{h*.86} {t+58}L{h} -44Z", "url(#steelL)", INK, 9)
    s += F(f"M0 -44V{t+6}L{h*.82} {t+59}L{h*.92} -46Z", "url(#steelD)")
    s += L(f"M{-h+7} -56L{-h*.86+7} {t+62}L-4 {t+20}", "#ffffff", 4, .95)
    if rune:
        s += L(f"M0 -60V{t+80}", "#5a2410", 13, .75)
        marks = "".join(f"M-9 {y}L9 {y-13}M-9 {y-26}L9 {y-13}" + (f"M0 {y-26}V{y-44}" if i % 2 else f"M-8 {y-40}H8") for i, y in enumerate(range(-74, int(t) + 110, -56)))
        s += glow(L(marks, rune, 13), 1, "blur6") + L(marks, "#fff1b8", 5.5)
    else:
        s += L(f"M0 -60V{t+96}", "#6d7a8c", 7, .8) + L(f"M4 -60V{t+96}", "#fff", 2.5, .6)
    s += P("M-74 -52C-60 -40 -34 -38 0 -38S60 -40 74 -52C84 -38 78 -22 62 -22C38 -22 24 -16 0 -16S-38 -22 -62 -22C-78 -22 -84 -38 -74 -52Z", guard, INK, 8)
    s += L("M-66 -38C-44 -31 -22 -30 0 -30", "#fff6cc", 4, .85)
    s += circ(0, -28, 11, rune or "url(#redG)", INK, 5)
    return s


def dagger(length=190, w=62):
    h, t = w / 2, -34 - length
    s = grip(-22, 58, 28) + P("M-20 56H20L13 84H-13Z", "url(#iron)")
    s += P(f"M{-h} -34C{-h*1.12} {t*.55} {-h*.7} {t*.8} 0 {t}C{h*.7} {t*.8} {h*1.12} {t*.55} {h} -34Z", "url(#steelL)", INK, 9)
    s += F(f"M0 -34V{t+5}C{h*.6} {t*.8} {h*.98} {t*.55} {h*.86} -36Z", "url(#steelD)")
    s += L(f"M{-h+8} -46C{-h*1.0+7} {t*.55} {-h*.6+6} {t*.78} -4 {t+22}", "#fff", 4, .95)
    s += P("M-54 -44Q0 -26 54 -44L50 -18Q0 -6 -50 -18Z", "url(#iron)") + L("M-46 -34Q-22 -26 0 -25", "#d8dde6", 4, .8)
    return s


def haft(top, bottom, w=26, fill="url(#wood)"):
    s = P(f"M{-w/2} {top}H{w/2}V{bottom}Q0 {bottom+14} {-w/2} {bottom}Z", fill)
    s += L(f"M{-w/2+7} {top+12}V{bottom-8}", "#e8b880", 3.5, .55)
    return s


def axe():
    s = haft(-250, 110)
    for y in (34, 50, 66, 82):
        s += L(f"M-12 {y+5}L12 {y-5}", "#3a1c12", 8)
    # one broad blade with a beard, a spike behind
    s += P("M-10 -222L-62 -206L-10 -184Z", "url(#iron)")
    s += P("M10 -236C44 -240 70 -262 92 -290C142 -238 146 -148 104 -86C86 -122 54 -150 10 -160Z", "url(#iron)", INK, 9)
    s += F("M70 -268L92 -290C142 -238 146 -148 104 -86L86 -112C114 -160 110 -222 70 -268Z", "url(#steelL)")
    s += L("M94 -278C136 -230 138 -154 106 -100", "#fff", 5, .9) + L("M22 -226C46 -230 62 -244 72 -256", "#c8d0dc", 4, .7)
    s += P("M-20 -246H20V-152H-20Z", "url(#gold)") + L("M-9 -238V-162", "#fff3c0", 4, .8)
    return s


def mace():
    s = haft(-150, 112) + "".join(L(f"M-12 {y+5}L12 {y-5}", "#3a1c12", 8) for y in (40, 56, 72, 88))
    for x, sg in ((-1, "url(#steelL)"), (1, "url(#steelD)")):
        s += P(f"M{x*8} -262L{x*66} -232L{x*78} -196L{x*66} -160L{x*8} -132Z", sg, INK, 9)
    s += P("M-20 -270L0 -300L20 -270L26 -196L20 -124H-20L-26 -196Z", "url(#iron)", INK, 8) + L("M-9 -262L-14 -196L-9 -134", "#e0e6ee", 5, .8)
    s += P("M-26 -130H26V-108H-26Z", "url(#gold)", INK, 7)
    return s


def hammer(rune=None):
    s = haft(-170, 122, 30) + "".join(L(f"M-13 {y+5}L13 {y-5}", "#3a1c12", 8) for y in (44, 60, 76, 92))
    s += P("M-104 -262H104L116 -246V-160L104 -144H-104L-116 -160V-246Z", "url(#iron)", INK, 10)
    s += F("M-112 -246L-102 -258H102L112 -246L100 -232H-100Z", "#c6ccd6", .8)
    for x in (-1, 1):
        s += P(f"M{x*74} -270H{x*116}L{x*126} -250V-156L{x*116} -136H{x*74}Z", "url(#steelL)" if x < 0 else "url(#steelD)", INK, 9)
    s += P("M-34 -268H34V-138H-34Z", "url(#gold)", INK, 8)
    m = "M0 -248V-160M0 -240L18 -222M0 -204L18 -222M0 -204L-18 -186"
    c = rune or "#7a4a14"
    s += (glow(L(m, c, 14), 1, "blur6") if rune else "") + L(m, "#fff0b0" if rune else c, 8)
    return s


def staff():
    s = haft(-196, 180, 22) + P("M-15 30H15V84H-15Z", "url(#leather)")
    s += P("M-9 -178C-60 -204 -66 -262 -26 -296C-40 -258 -30 -224 0 -208C30 -224 40 -258 26 -296C66 -262 60 -204 9 -178Z", "url(#wood)")
    return s


def crystal(k=1.0, fill="url(#blueG)"):
    return at(P("M0 -52L30 -12L18 44L-18 44L-30 -12Z", fill, INK, 7) + F("M0 -50L-28 -12L-6 -4Z", "#fff", .75) + F("M0 -50L28 -12L-6 -4L-2 42L18 42L28 -12Z", "#000", .12), 0, 0, 0, k)


def arrow(length=300, head="url(#steelL)", fletch="url(#redG)"):
    h = length / 2
    s = P(f"M-5 {-h+30}H5V{h-10}H-5Z", "url(#wood)", INK, 7)
    for x in (-1, 1):
        s += P(f"M{x*4} {h-76}L{x*28} {h-54}V{h+8}L{x*4} {h-14}Z", fletch, INK, 7) + L(f"M{x*8} {h-50}L{x*22} {h-36}M{x*8} {h-32}L{x*22} {h-18}", INK, 3, .5)
    s += P(f"M0 {-h-26}L26 {-h+34}L0 {-h+20}L-26 {-h+34}Z", head, INK, 8) + F(f"M0 {-h-20}L21 {-h+29}L0 {-h+18}Z", "#3c4658", .55)
    return s


def shield(face="url(#redG)", boss=True):
    s = P("M0 -160C44 -132 90 -124 130 -126C136 -10 106 94 0 166C-106 94 -136 -10 -130 -126C-90 -124 -44 -132 0 -160Z", "url(#steelL)", INK, 10)
    s += P("M0 -128C36 -108 70 -100 102 -100C104 -8 80 72 0 130C-80 72 -104 -8 -102 -100C-70 -100 -36 -108 0 -128Z", face, INK, 6)
    s += F("M0 -125C36 -105 70 -97 99 -97C101 -8 78 70 0 126Z", "#000", .25)
    if boss:
        s += P("M-16 -112H16V116L0 128L-16 116Z", "url(#gold)", INK, 6) + P("M-98 -46H98V-14H-98Z", "url(#gold)", INK, 6) + circ(0, -30, 28, "url(#gold)", INK, 7) + '<circle cx="-8" cy="-39" r="8" fill="#fff" opacity=".8"/>'
    s += L("M-118 -112C-122 -20 -96 60 -30 118", "#fff", 5, .8)
    return s


FL1 = "M0 190C-94 190 -140 124 -128 48C-120 2 -84 -26 -80 -74C-52 -54 -40 -26 -42 2C-10 -40 -22 -120 24 -190C22 -128 62 -96 76 -52C88 -66 92 -86 88 -108C132 -58 150 12 136 72C122 142 84 190 0 190Z"
FL2 = "M2 186C-58 186 -92 146 -84 92C-78 54 -48 38 -46 4C-22 18 -14 36 -14 56C10 28 6 -26 32 -72C34 -26 62 -6 72 34C80 26 82 16 82 4C104 40 108 82 96 116C82 160 50 186 2 186Z"
FL3 = "M4 182C-30 182 -52 158 -46 122C-42 96 -20 88 -14 62C0 76 6 90 4 104C20 86 22 56 34 34C38 66 62 84 62 120C62 158 40 182 4 182Z"


def flame(k=1.0, x=256, y=256, rot=0, kx=None):
    s = P(FL1, "url(#fire1)", INK, 9) + F(FL2, "url(#fire2)") + F(FL3, "url(#fire3)")
    return at(glow(F(FL1, "#ff7a1e"), .8) + s, x, y, rot, k, kx)


HEART = "M0 142C-30 104 -146 40 -146 -48C-146 -106 -104 -136 -66 -136C-34 -136 -10 -116 0 -90C10 -116 34 -136 66 -136C104 -136 146 -106 146 -48C146 40 30 104 0 142Z"


def heart():
    s = P(HEART, "url(#redG)", INK, 10) + F("M0 136C30 98 140 38 140 -48C140 -84 124 -110 100 -122C126 -40 76 50 0 136Z", "#4c0414", .45)
    return s + L("M-116 -54C-116 -84 -96 -106 -70 -108", "#fff", 14, .85) + circ(-118, -26, 7, "#fff", "none", 0, .8)


def boulder(pts, seed=0, base="url(#stoneG)"):
    """a faceted stone from an outline round 0,0"""
    s = P(poly(pts), base, INK, 9)
    cx = sum(p[0] for p in pts) / len(pts) - 10
    cy = sum(p[1] for p in pts) / len(pts) - 12
    for i, a in enumerate(pts):
        b = pts[(i + 1) % len(pts)]
        nx, ny = b[1] - a[1], a[0] - b[0]
        d = (nx * -.6 + ny * -.8) / (math.hypot(nx, ny) or 1)
        s += F(poly([a, b, (cx, cy)]), "#fff" if d > 0 else "#1c140c", abs(d) * .38)
    return s + P(poly(pts), "none", INK, 9)


def helm():
    helm = P("M-112 150V-16C-112 -104 -62 -150 0 -150S112 -104 112 -16V150C74 178 40 186 0 200C-40 186 -74 178 -112 150Z", "url(#steelL)", INK, 10)
    helm += F("M0 -146C60 -146 108 -102 108 -16V148C72 174 40 182 0 196Z", "url(#steelD)", .8)
    helm += P("M-15 -150H15V192L0 198L-15 192Z", "url(#gold)", INK, 7) + P("M-112 -26C-60 -44 60 -44 112 -26V8C60 -8 -60 -8 -112 8Z", "url(#gold)", INK, 7)
    eyes = "M-92 22L-24 30L-26 52C-52 58 -78 50 -92 22ZM92 22L24 30L26 52C52 58 78 50 92 22Z"
    helm += P(eyes, "#1c0508", INK, 7) + glow(F("M-78 32L-32 38L-34 48C-52 52 -68 46 -78 32ZM78 32L32 38L34 48C52 52 68 46 78 32Z", "#ff3a20"), 1, "blur6") + F("M-76 33L-34 39L-36 46C-52 49 -66 44 -76 33ZM76 33L34 39L36 46C52 49 66 44 76 33Z", "#ffd070")
    helm += "".join(L(f"M{x} {y}V{y+34}", INK, 9) for x in (-78, -54, 54, 78) for y in (90,)) + L("M-94 -20C-92 -84 -62 -124 -26 -134", "#fff", 7, .9)
    plume = P("M0 -146C-16 -190 24 -232 92 -224C70 -212 72 -196 92 -186C62 -190 34 -178 16 -146Z", "url(#redG)", INK, 8)
    return plume + helm


ICONS = {}


def icon(id, bg, seed=3):
    def wrap(fn):
        body = fn()
        a, b, c = BG[bg]
        rnd = random.Random(id)
        motes = "".join(f'<circle cx="{rnd.randint(30,482)}" cy="{rnd.randint(30,482)}" r="{rnd.uniform(1.5,4.5):.1f}" fill="#fff" opacity="{rnd.uniform(.12,.4):.2f}"/>' for _ in range(14))
        ICONS[id] = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512"><defs>{DEFS}'
                     f'<radialGradient id="bg" cx=".5" cy=".46" r=".72"><stop offset="0" stop-color="{a}"/><stop offset=".55" stop-color="{b}"/><stop offset="1" stop-color="{c}"/></radialGradient></defs>'
                     f'<rect width="512" height="512" fill="url(#bg)"/><rect width="512" height="512" filter="url(#paint)" fill="{a}" opacity=".16"/>{motes}{body}'
                     f'<rect width="512" height="512" fill="none" stroke="#000" stroke-opacity=".45" stroke-width="22" filter="url(#blur6)"/></svg>')
    return wrap


# ------------------------------------------------------------------ the sword
@icon("golpe", "blow")
def _():
    return slash(230, 286, 226, -160, 18, 84, "#ffb27a") + drop(at(sword(), 190, 338, 38, .98)) + star(404, 176, 40)


@icon("estocada", "blow")
def _():
    s = "".join(streak(256 + math.cos(a) * 330 - 60, 256 + math.sin(a) * 330 + 60, 372 + math.cos(a) * 74, 140 + math.sin(a) * 74, 13, "#ffd0a8", .75) for a in [math.radians(d) for d in (70, 98, 122, 148, 172, 200)])
    return s + burst(388, 124, 116, "#ff8a3a", "#fff3c4", 10, 5) + drop(at(sword(330, 52), 150, 362, 45, .95)) + star(388, 124, 74, "#fff", .12)


@icon("guarda_alta", "stone")
def _():
    s = "".join(L(f"M{256+x*196} 116Q{256+x*236} 256 {256+x*196} 396", "#ffe2a4", 11, o) for x, o in ((-1, .8), (1, .8))) + "".join(L(f"M{256+x*164} 150Q{256+x*196} 256 {256+x*164} 362", "#fff", 7, .6) for x in (-1, 1))
    return glow(circ(256, 256, 170, "#ffd98a", "none", 0), .5) + s + drop(at(shield(), 256, 262, 0, 1.02)) + drop(at(sword(300, 50), 256, 372, 0, .98))


@icon("desafio", "blood")
def _():
    waves = "".join(L(f"M{256+x*r} {170-r*.16}Q{256+x*(r+52)} 250 {256+x*r} {330+r*.16}", "#ffb0a0", 13 - r / 40, 1 - r / 420) for x in (-1, 1) for r in (150, 186, 222))
    return waves + drop(at(helm(), 256, 262, 0, 1.04))


@icon("runa", "fire")
def _():
    return slash(236, 280, 228, -165, 15, 88, "#ff9a2a", "#fff2b0") + drop(at(sword(300, 66, "#ff7a1e"), 186, 340, 38, 1)) + star(406, 160, 42, "#fff2b0") + star(438, 250, 20, "#ffd070")


@icon("runa_fogo", "fire")
def _():
    return flame(1.18, 256, 262) + drop(at(sword(290, 66, "#ff6a14"), 256, 366, 0, 1.04)) + flame(.36, 150, 420) + flame(.42, 366, 414, 0, -.42)


@icon("runa_pedra", "stone")
def _():
    g = glow(circ(256, 396, 130, "#ffb040", "none", 0), .6)
    s = drop(at(sword(300, 66, "#ffb02a"), 256, 118, 180, .98))
    rocks = at(boulder([(-92, 60), (-104, -6), (-60, -70), (6, -54), (30, 60)]), 130, 398) + at(boulder([(92, 60), (108, -12), (58, -62), (-4, -44), (-34, 60)]), 386, 398) + at(boulder([(-86, 46), (-60, -30), (-12, -6), (0, -26), (16, -4), (64, -34), (92, 46)]), 256, 430)
    cr = "M256 428L232 456L246 482M256 428L292 452L286 484M150 366L176 400L160 440M370 362L344 398L362 440"
    return g + s + drop(rocks) + glow(L(cr, "#ffa020", 14), 1, "blur6") + L(cr, "#ffeaa0", 6)


# ------------------------------------------------------------------ the axe
@icon("machadada", "blow")
def _():
    return slash(214, 300, 236, -150, 42, 112, "#ffc04a", "#fff6cc") + drop(at(axe(), 184, 344, 40, 1.02))


@icon("racha_escudo", "blow")
def _():
    half = lambda x: f'<clipPath id="c{x}"><path d="{"M-200 -220H-6L18 -120L-22 -60L20 10L-18 70L10 120L-4 220H-200Z" if x == 0 else "M200 -220H-6L18 -120L-22 -60L20 10L-18 70L10 120L-4 220H200Z"}"/></clipPath>'
    edge = "M-6 -168L18 -120L-22 -60L20 10L-18 70L10 120L-2 164"
    s = half(0) + half(1) + at(f'<g clip-path="url(#c0)">{shield()}</g>' + L(edge, INK, 9), 186, 290, -17, 1.0) + at(f'<g clip-path="url(#c1)">{shield()}</g>' + L(edge, INK, 9), 330, 296, 17, 1.0)
    ch = "".join(at(P("M-13 8L2 -15L15 9Z", "url(#steelL)", INK, 5), x, y, r) for x, y, r in ((140, 82, 20), (92, 160, 70), (424, 150, 130), (392, 74, 10), (258, 456, 60)))
    return drop(s) + burst(250, 318, 104, "#ff9a3a", "#fff3c4", 11, 8) + drop(at(axe(), 352, 36, 206, 1.04)) + ch


@icon("derrubar", "blow")
def _():
    ch = "".join(at(P("M-34 -84L18 0L-34 84L10 84L62 0L10 -84Z", "url(#fire2)", INK, 8), 76 + i * 62, 300 - i * 22, -16, .74 + i * .12) for i in range(2))
    air = "".join(streak(470 - i * 6 - 170, 60 + i * 34 + 60, 470 - i * 8, 60 + i * 34, 13, "#ffd9b0", .6) for i in range(3))
    dust = "".join(circ(x, y, r, "#c89a72", INK, 6) for x, y, r in ((214, 452, 20), (258, 446, 30), (404, 450, 28), (446, 456, 18)))
    return L("M150 474H470", INK, 20, .45) + air + ch + burst(226, 264, 112, "#ff8a3a", "#fff3c4", 12, 4) + drop(at(helm(), 338, 236, 38, .86)) + dust


@icon("giro", "blow")
def _():
    s = slash(256, 256, 226, 20, 200, 66, "#ffb04a", "#fff3c4", .8, -18) + slash(256, 256, 226, 200, 380, 66, "#ff8038", "#ffe0b0", .8, -18)
    return s + drop(at(axe(), 226, 322, 32, .86)) + star(446, 190, 34) + star(70, 322, 28)


# ------------------------------------------------------------------ the dagger
@icon("punhalada", "shadow")
def _():
    return "".join(streak(400 + x, 20 + y, 250 + x * .4, 250 + y * .3, 15, "#e4d0ff", .7) for x, y in ((-70, -40), (-10, -10), (50, 40), (90, 100))) + burst(178, 356, 104, "#e0303c", "#ffc8b8", 10, 2) + drop(at(dagger(200, 66), 318, 188, 218, 1.12)) + drops([(108, 278, 15, -40), (92, 412, 19, 200), (262, 438, 16, 160)])


@icon("golpe_baixo", "shadow")
def _():
    boot = P("M-66 -170H52L46 10C62 38 128 44 150 78C158 92 156 112 150 120H-72C-82 60 -54 0 -66 -170Z", "url(#leather)", INK, 10) + P("M-82 -178H66V-134H-80Z", "url(#wood)", INK, 8) + P("M-78 112H156V138H-78Z", "#2c1610", INK, 8) + L("M-48 -118C-46 -20 -60 30 -58 92", "#d08a68", 9, .7) + P("M-68 4L52 -4V26L-72 34Z", "url(#gold)", INK, 7)
    return drop(at(boot, 268, 206, 0, 1.02)) + slash(246, 296, 206, 186, 12, 78, "#c890ff", "#fff", .56, 0) + drop(at(dagger(190, 58), 398, 404, -84, 1.0)) + star(96, 312, 36)


@icon("corte_fundo", "blood")
def _():
    g = "M110 96C210 150 330 290 402 424C280 368 146 236 110 96Z"
    s = glow(F(g, "#ff3a3a"), .9) + P(g, "#5c0612", INK, 10) + F("M124 118C214 172 316 292 380 400C276 344 164 236 124 118Z", "url(#redG)") + F("M150 152C222 202 296 286 346 358C264 310 186 236 150 152Z", "#ffd0b8", .9)
    return s + drops([(216, 372, 22, 0), (150, 322, 14, 0), (290, 446, 17, 0)]) + drop(at(dagger(200, 60), 318, 196, 42, .98))


@icon("sombras", "shadow")
def _():
    sm = "".join(circ(x, y, r, c, "none", 0, .75) for x, y, r, c in ((96, 420, 80, "#4a3078"), (200, 456, 96, "#2c1a50"), (330, 456, 100, "#3c2668"), (430, 414, 80, "#543a88"), (70, 320, 44, "#4a3078"), (450, 310, 48, "#3c2668")))
    hood = P("M0 -190C-96 -166 -136 -70 -128 22C-160 70 -190 130 -196 220H196C190 130 160 70 128 22C136 -70 96 -166 0 -190Z", "url(#cloth)", INK, 10)
    hood += F("M0 -186C92 -162 130 -70 122 24C154 72 184 132 190 216H96C120 120 96 -60 0 -186Z", "#07030f", .5)
    hood += P("M0 -128C-62 -96 -86 -20 -70 44C-46 92 -22 108 0 116C22 108 46 92 70 44C86 -20 62 -96 0 -128Z", "#07040e", INK, 8) + L("M-104 -10C-106 -88 -68 -146 -14 -168", "#c4a8f0", 9, .8)
    eye = "M-52 -2L-12 14L-20 26C-36 26 -48 16 -52 -2ZM52 -2L12 14L20 26C36 26 48 16 52 -2Z"
    hood += glow(F(eye, "#c070ff"), 1, "blur16") + F(eye, "#f6e4ff")
    return f'<g filter="url(#blur16)">{sm}</g>' + drop(at(hood, 256, 262)) + f'<g filter="url(#blur16)" opacity=".8">{circ(120, 470, 70, "#6a4aa8", "none", 0)}{circ(390, 474, 74, "#6a4aa8", "none", 0)}{circ(256, 500, 60, "#8a68c8", "none", 0)}</g>'


# ------------------------------------------------------------------ the bow
def bow(pull=70):
    limb = "M0 -196C10 -176 22 -160 40 -140C92 -84 96 -36 92 0C96 36 92 84 40 140C22 160 10 176 0 196C-4 176 0 150 14 128C52 72 58 36 56 0C58 -36 52 -72 14 -128C0 -150 -4 -176 0 -196Z"
    s = L(f"M4 -186L{-pull} 0L4 186", INK, 9) + L(f"M4 -186L{-pull} 0L4 186", "#f6ead0", 4)
    s += P(limb, "url(#wood)", INK, 9) + L("M22 -146C70 -88 80 -40 78 -6", "#f0c890", 6, .7) + P("M52 -44H98V44H52Z", "url(#leather)", INK, 7) + "".join(L(f"M56 {y+5}L94 {y-5}", "#c98a62", 4, .8) for y in (-26, -8, 10, 28))
    return s + "".join(P(f"M4 {y}L34 {y-y/abs(y)*36}L20 {y-y/abs(y)*50}L-6 {y-y/abs(y)*16}Z", "url(#gold)", INK, 6) for y in (-192, 192))


@icon("flechada", "hunt")
def _():
    s = "".join(streak(60 + i * 40, 330 + i * 40, 330 + i * 30, 60 + i * 40 + 20, 10, "#e8ffb8", .5) for i in range(3))
    return s + drop(at(bow(96) + at(arrow(340), 56, 0, 90), 232, 280, -45, 1.08)) + star(424, 92, 44)


@icon("tiro_certeiro", "hunt")
def _():
    t = circ(0, 0, 166, "url(#redG)", INK, 10) + circ(0, 0, 124, "url(#bone)", INK, 5) + circ(0, 0, 82, "url(#redG)", INK, 5) + circ(0, 0, 40, "url(#gold)", INK, 5) + F("M0 -161A161 161 0 0 1 114 114L0 0Z", "#000", .16) + L("M-142 -36A146 146 0 0 1 -30 -143", "#fff", 9, .7)
    r = "".join(L(f"M{x*150} {y*150}L{x*212} {y*212}", "#fff4c0", 14) for x, y in ((0, -1), (0, 1), (-1, 0), (1, 0)))
    return drop(at(t, 240, 272)) + at(r, 240, 272) + burst(240, 272, 60, "#ffd45a", "#fff", 9, 3) + drop(at(arrow(330), 356, 156, 225, 1.05))


@icon("flecha_presa", "hunt")
def _():
    link = lambda x, y, r: at(L("M-22 -13H22A13 13 0 0 1 22 13H-22A13 13 0 0 1 -22 -13Z", INK, 26) + L("M-22 -13H22A13 13 0 0 1 22 13H-22A13 13 0 0 1 -22 -13Z", "#aab4c2", 12) + L("M-20 -16H18", "#fff", 4, .9), x, y, r, 1.12)
    back = "".join(link(*p) for p in ((74, 226, -28), (140, 194, -24), (372, 330, -28), (438, 298, -24)))
    front = "".join(link(*p) for p in ((206, 178, 6), (272, 206, 34), (310, 262, 66), (252, 322, 168), (190, 292, 214), (318, 338, 4)))
    ground = at(boulder([(-150, 44), (-120, -18), (-50, -36), (40, -30), (120, -20), (156, 44)]), 256, 442)
    return drop(ground) + drop(back) + drop(at(arrow(350), 262, 240, 188, 1.12)) + drop(front) + star(256, 404, 30, "#fff4c0")


@icon("chuva_flechas", "hunt")
def _():
    s = ""
    for x, y, k in ((96, 130, .72), (408, 104, .72), (250, 126, .9), (150, 296, .98), (372, 284, 1.02)):
        s += streak(x + 74 * k, y - 250 * k, x + 26 * k, y - 60 * k, 20 * k, "#f0ffc8", .6) + drop(at(arrow(200), x, y, 197, k))
    return s + "".join(L(f"M{x-34} 452Q{x} 436 {x+34} 452", "#f0ffc8", 7, .7) for x in (110, 330, 420)) + L("M190 478Q230 458 270 478", "#f0ffc8", 7, .7)


# ------------------------------------------------------------------ the staff
def bolt(x, y, rot, k):
    t = "M0 -70C34 -40 40 -8 30 24C22 70 10 130 0 210C-10 130 -22 70 -30 24C-40 -8 -34 -40 0 -70Z"
    return at(glow(F(t, "#4aa8ff"), 1) + F(t, "#58b4ff", .85) + F("M0 -58C22 -36 26 -8 18 18C12 50 6 80 0 130C-6 80 -12 50 -18 18C-26 -8 -22 -36 0 -58Z", "#e4fbff") + crystal(.82), x, y, rot, k)


@icon("missil", "arcane")
def _():
    return L("M40 470C120 420 150 330 210 260", "#8cd0ff", 6, .5) + L("M90 490C220 470 300 400 350 330", "#8cd0ff", 6, .5) + bolt(156, 156, 38, .92) + bolt(384, 256, 58, .92) + bolt(290, 116, 48, 1.18) + star(420, 78, 34) + star(214, 392, 20) + star(76, 260, 22)


@icon("chama", "fire")
def _():
    return drop(at(staff(), 256, 452, 0, 1.0)) + flame(.98, 256, 176) + "".join(circ(x, y, r, "#ffc84a", "none", 0, .95) for x, y, r in ((116, 150, 8), (150, 70, 6), (392, 116, 9), (420, 210, 6), (98, 260, 6)))


@icon("escudo_arcano", "arcane")
def _():
    hexa = lambda r: poly([(math.cos(math.radians(60 * i - 90)) * r, math.sin(math.radians(60 * i - 90)) * r) for i in range(6)])
    s = glow(F(hexa(200), "#4aa0ff"), .8) + P(hexa(196), "#2c68d8", INK, 10, 'fill-opacity=".75"') + P(hexa(196), "none", "#bfe8ff", 9) + F(hexa(160), "url(#blueG)", .55) + L(hexa(150), "#e8fbff", 5, .9)
    s += F("M0 -190L-165 -95V20C-90 -10 -20 -80 0 -190Z", "#fff", .32)
    r = "M0 -96L72 0L0 96L-72 0ZM0 -96V96M-72 0H72M0 -48L36 0L0 48L-36 0Z"
    s += glow(L(r, "#8adcff", 16), 1, "blur6") + L(r, "#fff", 7)
    return at(s, 256, 256) + star(408, 110, 48) + star(108, 402, 30) + star(94, 128, 22)


@icon("bola_fogo", "fire")
def _():
    tail = "M6 -118C70 -170 150 -190 250 -262C218 -190 214 -160 180 -120C222 -130 246 -140 280 -160C240 -90 190 -40 126 22C60 70 -60 60 -104 -10C-110 -60 -60 -110 6 -118Z"
    t2 = "M10 -84C64 -118 118 -140 190 -190C160 -130 130 -84 92 -20C50 30 -50 24 -74 -14C-74 -50 -30 -80 10 -84Z"
    s = glow(F(tail, "#ff6a14"), 1) + P(tail, "url(#fire1)", INK, 9) + F(t2, "url(#fire2)")
    ball = circ(-14, 14, 106, "url(#fire1)", INK, 9) + circ(-20, 20, 80, "url(#fire2)", "none", 0) + circ(-28, 28, 50, "url(#fire3)", "none", 0) + L("M-104 40A96 96 0 0 0 -10 108", "#fff2b0", 8, .9)
    return drop(at(s + ball, 196, 306, 0, 1.02)) + "".join(circ(x, y, r, "#ffd45a", INK, 4) for x, y, r in ((90, 170, 11), (60, 236, 7), (330, 420, 10), (386, 356, 7), (150, 106, 7)))


# ------------------------------------------------------------------ the mace
@icon("pancada", "holy")
def _():
    st = "".join(at(star(0, 0, 42, "url(#gold)", .45, 5), x, y, r) + at(P(poly([(math.cos(math.radians(36 * i - 90)) * (42 if i % 2 == 0 else 19), math.sin(math.radians(36 * i - 90)) * (42 if i % 2 == 0 else 19)) for i in range(10)]), "url(#gold)", INK, 6), x, y, r) for x, y, r in ((74, 322, -15), (300, 78, 10), (398, 130, -8)))
    return burst(132, 178, 118, "#ffb03a", "#fff8d8", 12, 6) + drop(at(mace(), 366, 398, -45, 1.12)) + st


@icon("prece", "life")
def _():
    s = glow(circ(256, 180, 130, "#d8ffb8", "none", 0), .75) + "".join(streak(256 + math.cos(a) * 118, 170 + math.sin(a) * 118, 256 + math.cos(a) * 222, 170 + math.sin(a) * 222, 15, "#f2ffd0", .85) for a in [math.radians(-90 + i * 30) for i in (-4, -3, -2, -1, 0, 1, 2, 3, 4)])
    hand = "M-4 -196C-30 -196 -36 -168 -40 -130L-58 -20C-84 6 -92 46 -88 90L-96 176L-4 200Z"
    h = P(hand, "url(#bone)", INK, 10) + L("M-16 -168C-22 -100 -30 -40 -30 10", "#8a6a4a", 5, .8) + P("M-54 -8C-34 -26 -16 -18 -14 6C-16 40 -34 60 -56 66", "url(#bone)", INK, 7) + L("M-44 -120L-62 -16", "#fff", 7, .8)
    cuff = P("M-108 130L-2 156V236L-124 204Z", "url(#leaf)", INK, 9) + L("M-106 148L-6 172", "#f4ffd8", 6, .8)
    return s + drop(at(h + cuff + at(h + F(hand, "#4a2c18", .28) + cuff, 0, 0, 0, 1, -1), 256, 256, 0, .98)) + star(112, 330, 26, "#f2ffd0") + star(410, 316, 32, "#f2ffd0")


@icon("bencao", "holy")
def _():
    wing = ""
    for i, (r, ln) in enumerate(((-62, 214), (-44, 210), (-24, 190), (-4, 160), (18, 124))):
        wing += at(P(f"M0 -17C{ln*.4} -40 {ln*.86} -28 {ln} 6C{ln*.8} 24 {ln*.4} 28 0 19Z", "url(#bone)", INK, 7) + L(f"M14 0C{ln*.4} -8 {ln*.7} -4 {ln*.86} 4", "#b89a62", 4, .7), 26, -6 + i * 10, r)
    s = glow(circ(256, 236, 150, "#fff2b8", "none", 0), .8) + drop(at(wing, 256, 292, 0, 1) + at(wing, 256, 292, 0, 1, -1))
    halo = '<ellipse cx="256" cy="106" rx="80" ry="25" fill="none" stroke="#140c0a" stroke-width="26"/><ellipse cx="256" cy="106" rx="80" ry="25" fill="none" stroke="url(#gold)" stroke-width="13"/><path d="M186 98Q220 82 262 82" stroke="#fff" stroke-width="5" fill="none" stroke-linecap="round"/>'
    st = [(math.cos(math.radians(45 * i - 90)) * (92 if i % 4 == 0 else 62 if i % 2 == 0 else 26), math.sin(math.radians(45 * i - 90)) * (104 if i % 4 == 0 else 62 if i % 2 == 0 else 26)) for i in range(8)]
    return s + halo + drop(at(P(poly(st), "url(#gold)", INK, 9) + star(0, 0, 60, "#fff", .2), 256, 288)) + star(420, 420, 24) + star(96, 424, 20)


@icon("santuario", "holy")
def _():
    s = glow(F("M256 40L420 470H92Z", "#fff0b0"), .8) + '<ellipse cx="256" cy="424" rx="196" ry="46" fill="none" stroke="#ffe9a0" stroke-width="9" opacity=".95"/><ellipse cx="256" cy="424" rx="158" ry="34" fill="#ffe08a" opacity=".35"/>'
    a = P("M-124 176V-36C-124 -110 -62 -156 0 -200C62 -156 124 -110 124 -36V176H78V-24C78 -76 40 -112 0 -140C-40 -112 -78 -76 -78 -24V176Z", "url(#stoneG)", INK, 10)
    a = F("M-80 172V-24C-80 -76 -40 -112 0 -140C40 -112 80 -76 80 -24V172Z", "#fff6d0", .95) + a + L("M-110 168V-36C-110 -94 -60 -140 -8 -178", "#fff", 7, .7) + "".join(L(f"M{x*122} {y}H{x*82}", INK, 6, .7) for x in (-1, 1) for y in (-20, 40, 100))
    a += P("M-150 170H-66V204H-150ZM150 170H66V204H150Z", "url(#stoneG)", INK, 9) + P("M-10 -66H10V-30H40V-8H10V66H-10V-8H-40V-30H-10Z", "url(#gold)", INK, 7)
    return s + drop(at(a, 256, 236)) + star(408, 118, 34) + star(100, 150, 26)


# ------------------------------------------------------------------ everyone's
@icon("faca", "blow")
def _():
    kn = P("M-12 24H12V104H-12Z", "url(#leather)", INK, 8) + circ(0, 118, 17, "none", INK, 17) + circ(0, 118, 17, "none", "#c4ccd8", 8) + P("M-32 24C-34 -50 -20 -96 0 -146C20 -96 34 -50 32 24Z", "url(#steelL)", INK, 9) + F("M0 20V-138C18 -92 30 -50 28 20Z", "url(#steelD)") + P("M-38 14H38V34H-38Z", "url(#iron)", INK, 7)
    s = ""
    for x, y, k in ((236, 178, 1.08), (356, 320, 1.0)):
        s += "".join(streak(x - 330 * k + d, y + 330 * k + d, x - 60 * k + d, y + 60 * k + d, 17, "#ffd9b8", .75) for d in (-34, 0, 34)) + drop(at(kn, x, y, 45, k))
    return s + star(352, 62, 38) + star(464, 212, 26)


@icon("folego", "life")
def _():
    w = ["M46 176H300C364 176 372 92 312 86C276 84 258 118 282 136", "M80 256H396C468 256 476 352 404 356C364 356 350 318 378 300", "M46 336H262C318 336 322 414 270 416C240 416 230 388 248 374"]
    s = "".join(glow(L(d, "#8affc0", 32), .7) + L(d, INK, 40) for d in w) + "".join(L(d, "#5cd89a", 25) + L(d, "#f0fff4", 10) for d in w)
    return s + drop(at(heart(), 164, 256, -8, .72))


@icon("balsamo", "life")
def _():
    b = P("M-34 -150H34V-62C96 -42 128 8 128 62C128 134 74 174 0 174S-128 134 -128 62C-128 8 -96 -42 -34 -62Z", "#cfeede", INK, 10, 'fill-opacity=".55"')
    b += F("M-116 40C-70 18 -30 60 20 40C60 24 96 32 118 44C124 126 70 166 0 166S-126 126 -116 40Z", "url(#leaf)") + F("M30 164C80 156 120 118 117 46C108 40 98 38 90 38C96 96 72 140 30 164Z", "#0a3a28", .4)
    b += "".join(circ(x, y, r, "#e8ffd0", "none", 0, .85) for x, y, r in ((-40, 104, 13), (20, 82, 9), (46, 122, 15), (-10, 138, 8), (-74, 76, 8)))
    b += L("M-104 42C-100 10 -80 -16 -54 -30", "#fff", 14, .95) + P("M-46 -166H46V-140H-46Z", "#dff5ea", INK, 8) + P("M-30 -212H30L26 -160H-26Z", "url(#wood)", INK, 8) + P("M-42 -100H42V-78H-42Z", "url(#gold)", INK, 7)
    lf = lambda x, y, r: at(P("M0 0C16 -30 56 -34 82 -16C62 14 26 20 0 0Z", "url(#leaf)", INK, 6) + L("M6 0L66 -13", "#0f5a3a", 4), x, y, r)
    return glow(circ(256, 300, 150, "#9affb0", "none", 0), .6) + drop(at(b, 256, 282)) + lf(300, 194, -14) + lf(212, 194, 194) + star(398, 200, 34) + star(108, 164, 24)


# ------------------------------------------------------------------ the races'
@icon("segundo_folego", "holy")
def _():
    s = "".join(streak(256 + math.cos(a) * 130, 262 + math.sin(a) * 130, 256 + math.cos(a) * 244, 262 + math.sin(a) * 244, 26, "#ffe9a0", .9) for a in [math.radians(i * 30 + 15) for i in range(12)])
    cr = "M-6 -84L22 -40L-20 4L18 48L-4 128"
    return glow(circ(256, 256, 170, "#ffd070", "none", 0), .8) + s + drop(at(heart() + glow(L(cr, "#ffb020", 18), 1, "blur6") + L(cr, "#fff2b0", 10), 256, 270, 0, 1.02))


@icon("ate_a_morte", "blood")
def _():
    sk = P("M0 -130C-84 -130 -120 -76 -118 -16C-116 20 -98 42 -76 54L-70 112H70L76 54C98 42 116 20 118 -16C120 -76 84 -130 0 -130Z", "url(#bone)", INK, 10)
    sk += F("M20 -126C90 -118 116 -70 114 -16C112 18 94 40 72 52L66 108H34C70 40 90 -50 20 -126Z", "#6a5030", .4)
    sk += P("M-82 -20C-80 -46 -30 -44 -24 -14C-26 20 -72 26 -82 -20ZM82 -20C80 -46 30 -44 24 -14C26 20 72 26 82 -20Z", "#22060a", INK, 6) + glow(circ(-50, -10, 12, "#ff3a20", "none", 0) + circ(50, -10, 12, "#ff3a20", "none", 0), 1, "blur6") + circ(-50, -10, 8, "#ffc870", "none", 0) + circ(50, -10, 8, "#ffc870", "none", 0)
    sk += P("M0 14L-15 46H15Z", "#22060a", INK, 4) + "".join(L(f"M{x} 72V108", INK, 7) for x in (-42, -14, 14, 42)) + L("M-96 -46C-88 -86 -56 -108 -22 -112", "#fff", 9, .9)
    return drop(at(sword(430, 50), 436, 446, -45, 1.06) + at(sword(430, 50), 76, 446, 45, 1.06)) + glow(circ(256, 290, 110, "#ff4030", "none", 0), .5) + drop(at(sk, 256, 312, 0, 1.06))


@icon("faisca", "fey")
def _():
    petals = "".join(at(P("M0 0C-34 -40 -30 -104 0 -196C30 -104 34 -40 0 0Z", "url(#feyG)", INK, 8) + F("M0 -10C22 -44 20 -104 0 -186Z", "#5a1c98", .35), 0, 0, r) for r in (0, 90, 180, 270))
    small = "".join(at(P("M0 0C-22 -30 -18 -66 0 -120C18 -66 22 -30 0 0Z", "#fbe2ff", INK, 7), 0, 0, r) for r in (45, 135, 225, 315))
    sp = "M420 60L392 112L424 118L380 178M72 336L112 356L98 390L146 412"
    return glow(circ(256, 256, 170, "#e07aff", "none", 0), .9) + drop(at(small + petals, 250, 262, 12, 1.08)) + flare(250, 262, 66) + glow(L(sp, "#ff9aff", 14), 1, "blur6") + L(sp, "#fff", 6) + star(420, 390, 38) + star(96, 112, 30)


@icon("vinculo", "life")
def _():
    lf = P("M0 160C-150 110 -196 -10 -164 -150C-40 -146 22 -46 0 160Z", "url(#leaf)", INK, 10) + F("M0 154C16 -40 -40 -140 -158 -146C-90 -70 -30 30 0 154Z", "#0c5a3c", .4) + L("M-140 -124C-92 -50 -36 40 -4 142M-104 -70L-112 -14M-104 -70L-52 -72M-66 -8L-80 52M-66 -8L-20 -14", "#eaffd0", 7, .85)
    kn = "M-52 92C-10 60 40 124 56 88C66 54 20 54 0 88C-20 122 -66 124 -56 88"
    return glow(circ(256, 250, 170, "#a0ffb8", "none", 0), .7) + drop(at(lf, 250, 282, 0, 1.02) + at(lf, 262, 282, 0, 1.02, -1.02)) + star(256, 118, 62) + L("M150 414C200 372 310 456 362 410", INK, 24) + L("M150 414C200 372 310 456 362 410", "#ffe08a", 11) + L("M150 402C210 452 300 374 362 424", INK, 24) + L("M150 402C210 452 300 374 362 424", "#fff2c0", 11) + star(98, 176, 26) + star(420, 188, 30)


@icon("martelo_runico", "fire")
def _():
    an = P("M-150 -34H118C150 -34 176 -48 190 -60C186 -14 140 18 74 22C62 50 72 74 104 92V122H-104V92C-72 74 -62 50 -74 22C-116 16 -146 -4 -150 -34Z", "url(#iron)", INK, 10) + F("M-144 -30H118C146 -30 164 -40 176 -48C166 -30 144 -16 116 -14H-134Z", "#d4dae4", .8)
    s = "".join(streak(218 + math.cos(a) * 70, 330 + math.sin(a) * 40, 218 + math.cos(a) * q, 330 + math.sin(a) * q, 13, "#ffd45a", .95) for a, q in [(math.radians(d), 150 + (d % 40) * 2) for d in (-172, -156, -138, -44, -26, -8)])
    return drop(at(an, 250, 384, 0, .98)) + burst(196, 320, 88, "#ff8a1e", "#fff6c8", 11, 3) + s + drop(at(hammer("#ff8a1e"), 384, 250, -52, .92)) + star(92, 214, 26, "#ffe08a")


@icon("pele_de_pedra", "stone")
def _():
    f = ""
    for i, (x, y, h) in enumerate(((-112, -74, 118), (-50, -96, 132), (14, -92, 130), (76, -70, 114))):
        f += at(boulder([(-32, h / 2), (-34, -h / 2 + 18), (-20, -h / 2), (20, -h / 2 - 2), (32, -h / 2 + 16), (31, h / 2)]), x + 18, y + 14)
    palm = at(boulder([(-128, -40), (120, -46), (130, 40), (92, 104), (-84, 108), (-126, 52)]), 0, 66)
    th = at(boulder([(-96, -26), (62, -44), (92, -14), (70, 30), (-70, 38), (-104, 8)]), -8, 28, 8)
    wr = at(boulder([(-86, -30), (84, -30), (98, 60), (-98, 60)]), 0, 190)
    cr = "M-70 118L-34 96L-10 124L30 104M-90 -78L-72 -50L-88 -28M66 -44L84 -64L72 -92"
    return glow(circ(256, 250, 160, "#ffd9a0", "none", 0), .45) + drop(at(wr + palm + f + th + glow(L(cr, "#ffa83a", 12), 1, "blur6") + L(cr, "#ffe6a0", 5), 256, 240, 0, 1.02)) + "".join(at(boulder([(-14, 10), (-10, -12), (10, -12), (15, 9)]), x, y, r, k) for x, y, r, k in ((72, 130, 20, 1.3), (440, 116, 50, 1.5), (450, 366, 10, 1.1), (64, 372, 70, 1.2)))


@icon("sopro", "fire")
def _():
    f1 = "M214 290C290 238 330 214 400 150C392 196 412 204 470 170C440 214 470 236 530 232C486 262 490 292 540 316C480 316 468 336 500 392C442 356 412 366 420 424C360 370 288 346 214 318Z"
    f2 = "M224 296C300 258 340 246 392 208C392 236 414 244 452 230C430 256 444 274 484 282C444 294 436 314 456 346C416 326 388 336 390 368C340 340 280 326 224 314Z"
    f3 = "M232 300C300 276 340 272 372 254C376 270 392 276 414 276C396 288 398 304 408 318C376 308 360 314 356 330C316 316 280 314 232 310Z"
    fire = glow(F(f1, "#ff7a1e"), 1) + P(f1, "url(#fire1)", INK, 9) + F(f2, "url(#fire2)") + F(f3, "url(#fire3)")
    neck = P("M88 262C36 330 -10 400 -20 530H180C162 470 156 420 176 376L200 300Z", "url(#redG)", INK, 10) + F("M150 380C130 430 140 480 160 530H180C162 470 156 420 176 376Z", "#ffd0a0", .5)
    neck += "".join(P(f"M{x} {y}L{x-44} {y-6}L{x-16} {y+34}Z", "url(#bone)", INK, 7) for x, y in ((56, 312), (28, 366), (6, 428)))
    horns = P("M120 200C80 170 40 130 28 62C74 104 124 122 176 150Z", "url(#bone)", INK, 9) + P("M104 246C62 240 20 218 -8 176C44 190 90 190 128 204Z", "url(#bone)", INK, 9) + L("M44 92C70 130 104 152 140 168", "#fff", 5, .8)
    low = P("M96 334L196 290C212 312 236 324 266 330L330 342C340 364 322 384 296 386C220 394 150 388 108 374Z", "url(#redG)", INK, 9) + "".join(P(f"M{x-11} {y}L{x+2} {y-30}L{x+13} {y+3}Z", "url(#bone)", INK, 6) for x, y in ((258, 328), (292, 335), (318, 340)))
    up = P("M86 268C88 196 136 150 198 146L232 108L250 152C294 158 324 170 352 166C378 172 388 206 376 232L356 246L250 254C222 260 204 280 194 304L98 344Z", "url(#redG)", INK, 10)
    up += "".join(P(f"M{x-12} {y}L{x} {y+34}L{x+12} {y-2}Z", "url(#bone)", INK, 6) for x, y in ((264, 252), (302, 250), (340, 248)))
    up += L("M112 236C122 190 158 168 200 164M256 168C290 176 320 186 346 182", "#ffc0a8", 7, .8) + F("M346 192C358 188 368 196 366 206C356 206 348 202 346 192Z", INK)
    eye = "M176 208C196 190 226 190 242 206C222 220 196 222 176 208Z"
    up += P(eye, "#ffe060", INK, 7) + F("M208 194L214 207L208 219L202 207Z", INK) + L("M164 192L240 186", INK, 12) + "".join(L(f"M{x} {y}q12 8 4 22", "#6c0a16", 6, .8) for x, y in ((130, 262), (152, 286), (126, 300), (160, 248)))
    return drop(neck + horns) + fire + drop(low + up) + "".join(circ(x, y, r, "#ffd45a", INK, 4) for x, y, r in ((420, 96, 9), (350, 440, 9), (466, 446, 7)))


@icon("garras", "blood")
def _():
    s = ""
    for i, (x, k) in enumerate(((-104, .9), (0, 1.08), (104, .94))):
        d = "M96 -206C78 -90 10 90 -104 206C-66 60 0 -100 96 -206Z"
        s += at(glow(F(d, "#ff4a3a"), .9) + P(d, "url(#redG)", INK, 9) + F("M84 -178C64 -84 4 66 -84 172C-46 50 8 -84 84 -178Z", "#ffe0c8"), 256 + x, 256 + abs(x) * .1, 0, k)
    return s + drops([(118, 446, 12, 20), (420, 420, 13, 200)]) + star(420, 74, 28)


@icon("luz", "holy")
def _():
    s = "".join(at(P("M-15 -118L0 -218L15 -118Z", "url(#gold)", INK, 7) if i % 2 == 0 else P("M-11 -116L0 -172L11 -116Z", "#fff2b8", INK, 6), 0, 0, i * 22.5) for i in range(16))
    hd = P("M-190 60C-160 40 -120 60 -92 96C-60 124 -20 132 0 132V196C-90 200 -150 170 -176 130Z", "url(#bone)", INK, 9) + L("M-176 72C-146 66 -118 84 -98 110", "#fff", 7, .8)
    sun = circ(0, 0, 96, "url(#gold)", INK, 10) + circ(-6, -6, 72, "#ffe894", "none", 0) + circ(-14, -14, 42, "#fffbe0", "none", 0)
    return glow(circ(256, 214, 180, "#ffe08a", "none", 0), .8) + at(s + sun, 256, 214, 0, .92) + drop(at(hd, 256, 280, 0, 1.06) + at(hd, 256, 280, 0, 1.06, -1.06))


@icon("raio_de_luz", "holy")
def _():
    b = "M396 -20L540 -20L540 60L196 424L108 348Z"
    s = glow(F(b, "#fff0a0"), 1) + F(b, "#ffd45a", .9) + F("M430 -20L540 -20L188 410L122 354Z", "#fff2b0") + F("M470 -20L530 -20L170 396L140 370Z", "#fff")
    return s + burst(150, 370, 150, "#ffb82e", "#fffbe0", 13, 9) + star(150, 370, 150, "#fff", .1) + star(150, 370, 80, "#fff", .14, 4, 45) + "".join(L(f"M{x0} {y0}L{x1} {y1}", "#fff6cc", 7, .8) for x0, y0, x1, y1 in ((270, 60, 214, 122), (470, 190, 402, 262), (330, 330, 376, 284)))


if __name__ == "__main__":
    (HERE / "svg").mkdir(exist_ok=True)
    for id, s in ICONS.items():
        (HERE / "svg" / f"{id}.svg").write_text(s, encoding="utf-8")
    cells = "".join(f'<div><img src="svg/{i}.svg"><b>{i}</b></div>' for i in ICONS)
    (HERE / "sheet.html").write_text(f'<style>body{{margin:14px;background:#17120e;display:grid;grid-template-columns:repeat(8,150px);gap:14px;font:13px sans-serif;color:#cbb}}img{{width:150px;border-radius:12px;display:block}}b{{font-weight:400}}</style>{cells}', encoding="utf-8")
    print(len(ICONS))
