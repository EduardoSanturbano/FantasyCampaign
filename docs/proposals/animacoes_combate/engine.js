// A small stage for the motions: two R6 bodies, the game's own weapons (art/combat), a few cubes of
// light and dust. WebGL, no libraries. The joints turn exactly as in client/CombatAnims.
const M = {
  id: () => [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1],
  mul(a, b) { const o = new Array(16); for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) o[c * 4 + r] = a[r] * b[c * 4] + a[4 + r] * b[c * 4 + 1] + a[8 + r] * b[c * 4 + 2] + a[12 + r] * b[c * 4 + 3]; return o; },
  t: (x, y, z) => [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, x, y, z, 1],
  s: (x, y, z) => [x, 0, 0, 0, 0, y, 0, 0, 0, 0, z, 0, 0, 0, 0, 1],
  rx(a) { const c = Math.cos(a), s = Math.sin(a); return [1, 0, 0, 0, 0, c, s, 0, 0, -s, c, 0, 0, 0, 0, 1]; },
  ry(a) { const c = Math.cos(a), s = Math.sin(a); return [c, 0, -s, 0, 0, 1, 0, 0, s, 0, c, 0, 0, 0, 0, 1]; },
  rz(a) { const c = Math.cos(a), s = Math.sin(a); return [c, s, 0, 0, -s, c, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]; },
  pt: (m, p) => [0, 1, 2].map(i => m[i] * p[0] + m[4 + i] * p[1] + m[8 + i] * p[2] + m[12 + i]),
};
const X = (...ms) => ms.reduce(M.mul);
const ang = (a, b, c) => X(M.rx(a), M.ry(b), M.rz(c));
const inv = m => { const o = M.id(); for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) o[i * 4 + j] = m[j * 4 + i]; const p = [m[12], m[13], m[14]]; for (let i = 0; i < 3; i++) o[12 + i] = -(o[i] * p[0] + o[4 + i] * p[1] + o[8 + i] * p[2]); return o; };
const lerp = (a, b, k) => a + (b - a) * k, clamp = (x, a, b) => Math.max(a, Math.min(b, x));
const H = PI / 2, Rr = M.ry(H), Rl = M.ry(-H), Rn = X(M.rx(-H), M.rz(PI));
const J = { // C0 and the inverse of C1, as in a plain R6
  rs: [X(M.t(1, .5, 0), Rr), inv(X(M.t(-.5, .5, 0), Rr))], ls: [X(M.t(-1, .5, 0), Rl), inv(X(M.t(.5, .5, 0), Rl))],
  rh: [X(M.t(1, -1, 0), Rr), inv(X(M.t(.5, 1, 0), Rr))], lh: [X(M.t(-1, -1, 0), Rl), inv(X(M.t(-.5, 1, 0), Rl))],
  neck: [X(M.t(0, 1, 0), Rn), inv(X(M.t(0, -.5, 0), Rn))], root: [Rn, inv(Rn)],
};
const turn = (j, v) => j == "rs" ? ang(0, -v[1], v[0]) : j == "ls" ? ang(0, v[1], -v[0]) : j == "rh" ? ang(-v[1], 0, v[0]) : j == "lh" ? ang(v[1], 0, -v[0]) : ang(v[0], v[1], v[2]);
const SIZE = { torso: [2, 2, 1], head: [1.2, 1.2, 1.2], ra: [1, 2, 1], la: [1, 2, 1], rl: [1, 2, 1], ll: [1, 2, 1] };
const HEAD_UP = .1;

// ------------------------------------------------------------------ reading the keys
const CH = { rs: 2, ls: 2, rh: 2, lh: 2, neck: 3, root: 3, p: 3, w: 3, fall: 1, shake: 1 };
const full = p => { const o = {}; for (const c in CH) { const v = p[c]; o[c] = CH[c] == 1 ? [v || 0] : [...(v || [0, 0, 0])]; while (o[c].length < 3) o[c].push(0); } return o; };
const EASE = { io: k => k * k * (3 - 2 * k), in: k => k * k, out: k => 1 - (1 - k) ** 2, snap: k => 1 - (1 - k) ** 3, lin: k => k, over: k => 1 + 2.7 * (k - 1) ** 3 + 1.7 * (k - 1) ** 2 };
function compile(keys, guard) {
  let cur = full(guard); const out = [];
  for (const [t, pose, e] of keys) { cur = pose === null ? full(guard) : (() => { const f = {}; for (const c in CH) f[c] = c in pose ? full(pose)[c] : c == "shake" ? [0, 0, 0] : cur[c]; return f; })(); out.push([t, cur, e || "io"]); }
  return out;
}
function sample(ks, t) {
  if (t <= ks[0][0]) return ks[0][1];
  for (let i = 0; i < ks.length - 1; i++) if (t < ks[i + 1][0]) {
    const [a, pa] = ks[i], [b, pb, e] = ks[i + 1], k = EASE[e]((t - a) / (b - a)), o = {};
    for (const c in CH) o[c] = pa[c].map((v, n) => lerp(v, pb[c][n], k));
    return o;
  }
  return ks[ks.length - 1][1];
}
const live = (p, t, seed) => { // breath, and a held effort trembling
  const o = { ...p }, b = Math.sin(t * 2 + seed) * .035, s = p.shake[0];
  const j = (n) => s ? Math.sin(t * (47 + n * 6) + n) * s : 0;
  o.rs = [p.rs[0] + b + j(0), p.rs[1] + j(1), 0]; o.ls = [p.ls[0] + b * .8 + j(2), p.ls[1], 0]; o.root = [p.root[0] + b * .3 + j(3) * .5, p.root[1], p.root[2] + j(4) * .5]; o.neck = [p.neck[0] - b * .5, p.neck[1], p.neck[2]];
  return o;
};
// the body's parts for a pose: { part: matrix }
function body(p, at, legacy) {
  const j = (parent, k, v) => X(parent, J[k][0], turn(k, v), J[k][1]);
  const solve = y => {
    const torso = j(X(at, M.t(p.p[0], 3 + y, p.p[2])), "root", p.root), o = { torso };
    o.head = X(j(torso, "neck", p.neck), M.t(0, HEAD_UP, 0));
    o.ra = j(torso, "rs", p.rs); o.la = j(torso, "ls", p.ls);
    const hold = legacy ? 0 : p.root[0] * (1 - p.fall[0]), c = Math.cos(p.root[2]); // the legs stay under a leaning body
    const side = legacy ? 0 : p.root[1] * (1 - p.fall[0]);
    o.rl = j(torso, "rh", [p.rh[0] + hold * c, p.rh[1] - side * c - hold * Math.sin(p.root[2]) * .5, 0]); o.ll = j(torso, "lh", [p.lh[0] + hold * c, p.lh[1] + side * c + hold * Math.sin(p.root[2]) * .5, 0]);
    return o;
  };
  if (legacy) return solve(p.p[1]);
  const o = solve(0); let low = 1e9; // the lowest corner of the body rests on the ground
  for (const k in o) { const s = SIZE[k]; for (let c = 0; c < 8; c++) low = Math.min(low, M.pt(o[k], [(c & 1 ? .5 : -.5) * s[0], (c & 2 ? .5 : -.5) * s[1], (c & 4 ? .5 : -.5) * s[2]])[1]); }
  const up = p.p[1] - low; for (const k in o) o[k] = X(M.t(0, up, 0), o[k]);
  return o;
}
const FIST = M.t(0, -1, 0), FISTI = M.t(0, 1, 0);
const held = (arm, w) => X(arm, FIST, ang(...w), FISTI);
const TIP = { Espada: 2.88, Runica: 3.28, Adaga: 1.53, Machado: 2.5, Maca: 1.9, Martelo: 1.9, Cajado: 3.75, FacaVoo: .8 };
const WEAPON = { espada: "Espada", runica: "Runica", adaga: "Adaga", machado: "Machado", maca: "Maca", cajado: "Cajado", arco: "Arco", nada: "", tomado: "" };

// ------------------------------------------------------------------ the painter
const cv = document.createElement("canvas"), gl = cv.getContext("webgl", { antialias: true, preserveDrawingBuffer: true });
const sh = (t, s) => { const o = gl.createShader(t); gl.shaderSource(o, s); gl.compileShader(o); if (!gl.getShaderParameter(o, gl.COMPILE_STATUS)) throw gl.getShaderInfoLog(o); return o; };
const pr = gl.createProgram();
gl.attachShader(pr, sh(gl.VERTEX_SHADER, "attribute vec3 a,n;uniform mat4 V,W;varying vec3 N,P;void main(){vec4 w=W*vec4(a,1.);P=w.xyz;N=(W*vec4(n,0.)).xyz;gl_Position=V*w;}"));
gl.attachShader(pr, sh(gl.FRAGMENT_SHADER, "precision mediump float;uniform vec3 C;uniform float G,A;uniform vec3 E;varying vec3 N,P;void main(){vec3 n=normalize(N);float l=max(0.,dot(n,normalize(vec3(.55,.9,.35))));float s=max(0.,n.y)*.18;vec3 c=C*(vec3(.44,.42,.46)+vec3(.78,.7,.56)*l+s);c=mix(c,C,G);float f=clamp((distance(P,E)-26.)/50.,0.,1.);gl_FragColor=vec4(mix(c,vec3(.84,.77,.63),f*(1.-G)),A);}"));
gl.linkProgram(pr); gl.useProgram(pr);
const U = n => gl.getUniformLocation(pr, n), uV = U("V"), uW = U("W"), uC = U("C"), uG = U("G"), uA = U("A"), uE = U("E"), aA = gl.getAttribLocation(pr, "a"), aN = gl.getAttribLocation(pr, "n");
gl.enableVertexAttribArray(aA); gl.enableVertexAttribArray(aN); gl.enable(gl.DEPTH_TEST); gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA);
const mesh = tri => { const d = []; for (let i = 0; i < tri.length; i += 9) { const p = tri.slice(i, i + 9), u = [p[3] - p[0], p[4] - p[1], p[5] - p[2]], v = [p[6] - p[0], p[7] - p[1], p[8] - p[2]]; let n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]; const l = Math.hypot(...n) || 1; n = n.map(x => x / l); for (let k = 0; k < 3; k++) d.push(p[k * 3], p[k * 3 + 1], p[k * 3 + 2], ...n); } const b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(d), gl.DYNAMIC_DRAW); return { b, n: d.length / 6 }; };
const quad = (a, b, c, d) => [...a, ...b, ...c, ...a, ...c, ...d];
const BOX = mesh((() => { const o = []; for (let ax = 0; ax < 3; ax++) for (const s of [-.5, .5]) { const q = [[-.5, -.5], [.5, -.5], [.5, .5], [-.5, .5]].map(([u, v]) => { const p = [0, 0, 0]; p[ax] = s; p[(ax + 1) % 3] = u; p[(ax + 2) % 3] = v; return p; }); if (s < 0) q.reverse(); o.push(...quad(...q)); } return o; })());
const HEX = mesh([...Array(6).keys()].flatMap(i => [0, 0, 0, Math.cos((i + 1) * PI / 3), 0, Math.sin((i + 1) * PI / 3), Math.cos(i * PI / 3), 0, Math.sin(i * PI / 3)]));
const ARMS = {}; for (const w in MESHES) ARMS[w] = MESHES[w].map(([mat, tri]) => ({ mat, m: mesh(tri) }));
const col = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255);
const PAINT = { Steel: "#c4c9d2", Dark: "#3e3d44", Leather: "#6e432c", Brass: "#c39a4a", Rune: "#ff8a2c", Wood: "#8a5c36", Crystal: "#76c0ff", Gold: "#e2b84e" };
let shadow = false; const SH = [1, 0, 0, 0, -.5, 0, -.32, 0, 0, 0, 1, 0, 0, .03, 0, 1];
function draw(m, w, c, g = 0, a = 1) {
  if (shadow && (g || a < 1)) return;
  gl.bindBuffer(gl.ARRAY_BUFFER, m.b); gl.vertexAttribPointer(aA, 3, gl.FLOAT, false, 24, 0); gl.vertexAttribPointer(aN, 3, gl.FLOAT, false, 24, 12);
  gl.uniformMatrix4fv(uW, false, shadow ? X(SH, w) : w); gl.uniform3fv(uC, shadow ? [.36, .36, .2] : typeof c == "string" ? col(c) : c); gl.uniform1f(uG, shadow ? 1 : g); gl.uniform1f(uA, a); gl.drawArrays(gl.TRIANGLES, 0, m.n);
}
const box = (w, s, c, g, a) => draw(BOX, X(w, M.s(...s)), c, g, a);
const arms = (name, w) => { for (const p of ARMS[name] || []) draw(p.m, w, PAINT[p.mat], p.mat == "Rune" || p.mat == "Crystal" ? .75 : 0); };

// the two on stage: blocks with a little clothing
const HERO = { skin: "#e2b48c", shirt: "#3f6f66", dark: "#2c4a48", legs: "#5a4636", boot: "#37291f", hair: "#7a4524", trim: "#c39a4a" }, HOOD = { skin: "#d2a27c", shirt: "#77726c", dark: "#55514e", legs: "#463e3a", boot: "#2b2523", hair: "#5e5a57", trim: "#8a3a30", hood: 1 };
function person(b, k, soot) {
  const sk = soot ? "#4a3c34" : k.skin, B = (part, off, s, c, g) => box(X(b[part], M.t(...off)), s, c, g);
  B("torso", [0, 0, 0], [2, 2, 1], k.shirt); B("torso", [0, -.72, 0], [2.06, .26, 1.08], k.boot); B("torso", [0, -.72, -.55], [.36, .32, .06], k.trim); B("torso", [0, .82, 0], [1.3, .38, 1.06], k.dark); B("torso", [0, -.98, 0], [2.04, .3, 1.06], k.dark);
  for (const [a, s] of [["ra", 1], ["la", -1]]) { B(a, [0, .35, 0], [1.04, 1.32, 1.04], k.shirt); B(a, [0, -.2, 0], [1.08, .16, 1.08], k.trim); B(a, [0, -.64, 0], [.98, .72, .98], k.skin); }
  for (const l of ["rl", "ll"]) { B(l, [0, .3, 0], [1, 1.4, 1], k.legs); B(l, [0, -.62, 0], [1.05, .76, 1.05], k.boot); B(l, [0, -.9, -.1], [1.05, .2, 1.24], k.boot); }
  B("head", [0, 0, 0], [1.2, 1.2, 1.2], sk);
  for (const s of [-1, 1]) { B("head", [s * .27, .02, -.61], [.18, .3, .03], "#1f1a1c", 1); B("head", [s * .24, .09, -.63], [.07, .09, .03], "#ffffff", 1); B("head", [s * .28, .29, -.61], [.28, .07, .04], k.hood ? "#3a3230" : k.hair); }
  B("head", [0, -.3, -.61], [.24, .05, .03], "#8a5444", 1);
  if (k.hood) { B("head", [0, .52, .1], [1.44, .5, 1.36], k.hair); B("head", [0, -.05, .56], [1.44, 1.4, .3], k.hair); for (const s of [-1, 1]) B("head", [s * .65, -.1, .1], [.16, 1.3, 1.24], k.hair); }
  else { B("head", [0, .55, .06], [1.34, .36, 1.3], k.hair); B("head", [0, .12, .58], [1.34, 1.1, .26], k.hair); B("head", [0, .5, -.6], [1.3, .28, .18], k.hair); B("head", [.4, .3, -.62], [.42, .3, .14], k.hair); for (const s of [-1, 1]) B("head", [s * .64, .22, .1], [.14, .74, 1.1], k.hair); }
}

// ------------------------------------------------------------------ cubes of light and dust
const FX = {
  spark: { c: ["#fff4c0", "#ffd45a", "#ff9a3a"], v: 9, g: 18, s: .2, life: .4, glow: 1 }, blood: { c: ["#c8202c", "#8a101c", "#e04a4a"], v: 6, g: 20, s: .2, life: .55 }, wood: { c: ["#8a5c36", "#b8804a", "#c4c9d2"], v: 7, g: 20, s: .26, life: .8 }, stone: { c: ["#8d8a80", "#6b5a40", "#a89c84"], v: 7, g: 20, s: .28, life: .8, up: 1 },
  dust: { c: ["#cfc0a0", "#b8a682", "#ddd0b4"], v: 3.4, g: -1, s: .34, life: .7, flat: 1 }, smoke: { c: ["#6a6664", "#8a8683", "#4a4746"], v: 1.4, g: -3.5, s: .6, life: 1, up: 1 }, ash: { c: ["#9a9690", "#c0bcb4", "#6e6a66"], v: 4, g: 1, s: .28, life: .8 },
  fire: { c: ["#ffe07a", "#ff9a2a", "#ee4a16"], v: 5, g: -5, s: .34, life: .55, glow: 1 }, arcane: { c: ["#e4fbff", "#58b4ff", "#2c68d8"], v: 7, g: 0, s: .22, life: .5, glow: 1 }, fey: { c: ["#fff0ff", "#e08aff", "#9a4ce0"], v: 6.5, g: 3, s: .22, life: .7, glow: 1 }, holy: { c: ["#fffbe0", "#ffe27a", "#ffc23a"], v: 6, g: -3, s: .24, life: .7, glow: 1 }, rune: { c: ["#ffb04a", "#ff7a1e"], v: 2, g: -2, s: .16, life: .7, glow: 1 }, boom: { c: ["#fff2b0", "#ffb03a", "#ee4a16", "#5a4a44"], v: 13, g: 4, s: .6, life: .75, glow: 1 },
  ring: { ring: 1, c: ["#fff2c8", "#ffdf9a"], s: .24, life: .5, glow: 1 }, stars: { stars: 1, c: ["#ffd84a", "#fff2a8"], s: .26, life: .9, glow: 1 },
};
for (const [n, c] of [["blue", "arcane"], ["fey", "fey"], ["fire", "fire"], ["holy", "holy"], ["ash", "ash"], ["red", "blood"], ["", "holy"]]) FX["gather" + n] = { gather: 1, c: FX[c].c, s: .18, life: .7, glow: n != "ash" };
const rnd = n => { const x = Math.sin(n * 127.1) * 43758.5453; return x - Math.floor(x); };
function particles(e, i, pos, t) {
  const f = FX[e.k], life = e.long || f.life, dt = t - e.t; if (dt < 0 || dt > life + .25) return;
  for (let n = 0; n < e.n; n++) {
    const r = q => rnd(i * 31.7 + n * 7.3 + q), c = f.c[n % f.c.length], a = r(1) * T;
    let p, s = f.s * (.6 + r(2) * .8), k;
    if (f.ring) { k = dt / life; if (k > 1) return; const q = n / e.n * T, R0 = .5 + 3.4 * EASE.out(k); p = [pos[0] + Math.cos(q) * R0, pos[1] + .12, pos[2] + Math.sin(q) * R0]; s = f.s * (1 - k) * 1.5; }
    else if (f.stars) { k = dt / life; if (k > 1) return; const q = n / e.n * T + t * 5; p = [pos[0] + Math.cos(q) * 1.1, pos[1] + 1.05 + Math.sin(q * 2) * .12, pos[2] + Math.sin(q) * 1.1]; s = f.s * Math.min(1, k * 8, (1 - k) * 5); }
    else if (f.gather) { const d = dt - n / e.n * .45; k = d / (life * .8); if (k < 0 || k > 1) continue; const R0 = 2.2 * (1 - k * k), q = a + k * 3; p = [pos[0] + Math.cos(q) * R0, pos[1] + (r(3) - .5) * 2.6 * (1 - k), pos[2] + Math.sin(q) * R0]; s = f.s * (.4 + k); }
    else { const d = dt - (e.long ? n / e.n * (e.long - .6) : 0), L0 = f.life * (.6 + r(4) * .6); k = d / L0; if (k < 0 || k > 1) continue; const el = f.flat ? .18 + r(5) * .3 : f.up ? .9 + r(5) * .6 : (r(5) - .35) * 2.4, v = f.v * (.4 + r(6) * .7), drag = (1 - Math.exp(-3 * d)) / 3; p = [pos[0] + Math.cos(a) * Math.cos(el) * v * drag, Math.max(.1, pos[1] + Math.sin(el) * v * drag - f.g * d * d / 2), pos[2] + Math.sin(a) * Math.cos(el) * v * drag]; s *= k < .2 ? k * 5 : (1 - k) * 1.25; }
    box(X(M.t(...p), ang(a + t * 3, a * 2, t * 2)), [s, s, s], c, f.glow ? 1 : .15);
  }
}
const TRAIL = { "": "#fff6dc", thin: "#ffffff", wide: "#ffe9b8", rune: "#ffb04a", fire: "#ff9a3a", blood: "#ff6a5a", claw: "#ffb8a0" };
const arrowAt = (w, k = 1) => { box(w, [.1 * k, .1 * k, 2.5], "#8a5c36"); box(X(w, M.t(0, 0, -1.32)), [.24 * k, .12 * k, .34], "#c4c9d2"); box(X(w, M.t(0, 0, 1.05)), [.42, .05, .5], "#c23434"); box(X(w, M.t(0, 0, 1.05)), [.05, .42, .5], "#c23434"); };
const look = (a, b) => { const d = [0, 1, 2].map(i => b[i] - a[i]), l = Math.hypot(...d) || 1; return X(M.t(...a), M.ry(Math.atan2(-d[0], -d[2])), M.rx(Math.asin(d[1] / l))); };

// ------------------------------------------------------------------ one motion, at the time t
const cache = new Map();
function prepare(id) {
  if (cache.has(id)) return cache.get(id);
  const a = A[id] || F[id], g = a.guard, W = "weapon" in a ? a.weapon : WEAPON[g];
  const o = { a, W, ks: compile(a.keys, GUARDS[g]), foe: compile(R[a.foe], GUARDS.espada), D: 5.54 * [0, 1, 1.7, 2.1, 2.4][a.dist || 1] };
  o.end = o.ks[o.ks.length - 1][0]; o.len = Math.max(o.end, a.hit + o.foe[o.foe.length - 1][0], ...(a.fx || []).map(e => e.t + (e.long || .7))) + .35;
  cache.set(id, o); return o;
}
const AT = M.id();
function hero(o, t) { const p = live(sample(o.ks, t), t, 0), b = body(p, AT); return { p, b, w: held(o.W == "Arco" ? b.la : b.ra, p.w) }; }
const knifeIn = w => X(w, FIST, M.t(0, 0, -.35));
const tipOf = (o, h, side) => o.a.claws ? M.pt(h.b[side || "ra"], [0, -1.25, -.2]) : !o.W || o.W == "Arco" ? M.pt(h.b.ra, [0, -1.2, 0]) : M.pt(h.w, [0, -1, -TIP[o.W]]);
function scene(id, t) {
  const o = prepare(id), a = o.a, h = hero(o, t), D = o.D;
  const ft = t - a.hit, foeAt = X(M.t(0, 0, -D), M.ry(PI)), fp = live(sample(o.foe, ft), t, 2), fb = body(fp, foeAt), gone = false;
  const places = { feet: () => { const q = h.p.p; return [q[0], .1, q[2]]; }, back: () => [h.p.p[0], .1, h.p.p[2] + 1], front: () => { const q = M.pt(h.b.head, [0, 0, 0]); return [q[0], .1, q[2] - .6]; }, head: () => M.pt(h.b.head, [0, 0, 0]), mouth: () => M.pt(h.b.head, [0, -.3, -.8]), tip: () => tipOf(o, h), above: () => { const q = M.pt(h.b.head, [0, 0, 0]); return [q[0], q[1] + 2.4, q[2]]; }, lhand: () => M.pt(h.b.la, [0, -1.3, 0]), bow: () => M.pt(h.b.la, [0, -1.2, 0]), foe: () => [0, 3.3, -D + .75], foehead: () => M.pt(fb.head, [0, 0, 0]), foefeet: () => { const q = fp.p; return [0, .1, -D - q[2]]; }, mid: () => [0, .1, -D / 2], clash: () => [.1, 4.1, -D + 1.7], stuck: () => { const q = tipOf(o, hero(o, a.freeze[0] - .01)); return [q[0], .1, q[2]]; } };
  const place = e => { if (Array.isArray(e.at)) return e.at; const live = e.k == "stars" || e.long || (FX[e.k].gather); const keep = h; return live ? places[e.at]() : (() => { const s = hero(o, e.t); const old = { p: h.p, b: h.b, w: h.w }; Object.assign(h, s); const r = places[e.at](); Object.assign(h, old); return r; })(); };
  // the weapon: in the hand, stuck where it fell, or flying on its own
  let wm = h.w, shown = !!o.W;
  if (a.freeze && t >= a.freeze[0] && t < a.freeze[1]) wm = hero(o, a.freeze[0]).w;
  let loose = null;
  if (a.free && t >= a.free.from && t < a.free.to) {
    const q = hero(o, a.free.from), k0 = [a.free.from, M.pt(q.w, [0, -1, -TIP[o.W] / 2]), [q.p.rs[0] + q.p.w[0], 0, 0]], ks = [k0, ...a.free.keys]; let i = 0; while (i < ks.length - 2 && t > ks[i + 1][0]) i++;
    const [A0, B0] = [ks[i], ks[i + 1]], k = clamp((t - A0[0]) / (B0[0] - A0[0]), 0, 1), up = B0[1][1] > A0[1][1], ky = up ? EASE.out(k) : EASE.in(k);
    loose = X(M.t(lerp(A0[1][0], B0[1][0], k), lerp(A0[1][1], B0[1][1], ky), lerp(A0[1][2], B0[1][2], k)), ang(...A0[2].map((v, n) => lerp(v, B0[2][n], k))));
  }
  if (a.hide && t >= a.hide[0] && t < a.hide[1]) shown = false;
  const string = o.W == "Arco", hand = M.pt(h.b.ra, [0, -1.05, -.2]), bowHand = M.pt(h.b.la, [0, -1.0, 0]);
  const nocked = a.nock && t >= a.nock[0] && t < a.nock[1], drawn = a.draw && t >= a.draw[0] && t < a.draw[1];
  const solids = () => {
    person(h.b, HERO, a.soot && t > a.soot && t < o.end + 1); person(fb, HOOD);
    arms("Espada", held(fb.ra, fp.w));
    if (loose) o.W == "FacaVoo" ? arms("FacaVoo", X(loose, M.s(1.5, 1.5, 1.5))) : arms(o.W, X(loose, M.t(0, 1, TIP[o.W] / 2)));
    else if (shown) o.W == "FacaVoo" ? arms("FacaVoo", X(knifeIn(wm), M.s(1.5, 1.5, 1.5))) : arms(string && ARMS.ArcoSolto ? "ArcoSolto" : o.W, wm);
    if (string && !(id == "corda" && t > a.nock[1] && t < 2.9)) { const tips = [2.1, -2.1].map(y => M.pt(wm, [0, -1 + y, .13])), mid = drawn ? hand : M.pt(wm, [0, -1, .13]); for (const q of tips) { const L0 = Math.hypot(...[0, 1, 2].map(i => mid[i] - q[i])); box(X(look(q, mid), M.t(0, 0, -L0 / 2)), [.05, .05, L0], "#e8dcc0"); } }
    if (nocked) { const n = drawn ? hand : t < a.draw?.[0] ? hand : hand, dir = drawn || t > a.draw[0] - .12 ? [0, 1, 2].map(i => bowHand[i] + (i == 1 ? .15 : 0)) : M.pt(h.b.ra, [0, -3, -1]); const w = look(n, dir); arrowAt(X(w, M.t(0, 0, -1.25))); }
    if (a.freeArrow && t >= a.freeArrow[0][0]) { const ks = a.freeArrow; let i = 0; while (i < ks.length - 2 && t > ks[i + 1][0]) i++; const [p, q] = [ks[i], ks[i + 1]], k = clamp((t - p[0]) / (q[0] - p[0]), 0, 1); arrowAt(X(M.t(...p[1].map((v, n) => lerp(v, q[1][n], n == 1 && q[1][1] < p[1][1] && ks.length < 6 ? k * k : k))), ang(...p[2].map((v, n) => lerp(v, q[2][n], k))))); }
    for (const s of a.shots || []) {
      const from = () => { const q = hero(o, s.t0); return s.from == "mouth" ? M.pt(q.b.head, [0, -.3, -.9]) : string ? M.pt(q.b.la, [0, -1.2, 0]) : s.k == "bigfire" ? (() => { const z = M.pt(q.b.head, [0, 0, 0]); return [z[0], z[1] + 1.2, z[2] - 1.5]; })() : s.k == "fey" || s.k == "ash" ? M.pt(q.b.la, [0, -1.2, 0]) : tipOf(o, q); };
      const to = [(s.dx || 0), s.dz !== undefined ? .75 : s.low ? .9 : 3.3, -D + (s.dz || 0) + (s.stay ? 0 : .6)], pos = k => { const f = from(); return [lerp(f[0], to[0], k) + (s.side || 0) * Math.sin(PI * k), lerp(f[1], to[1], k) + (s.arc || 0) * Math.sin(PI * k), lerp(f[2], to[2], k)]; };
      if (t < s.t0 || t > s.t1 + (s.stay ? 1.4 : s.k == "arrow" ? .9 : 0)) continue;
      const k = clamp((t - s.t0) / (s.t1 - s.t0), 0, 1), q = pos(k), n = pos(Math.min(1, k + .02)), dir = k < .98 ? look(q, n) : look(pos(.97), q);
      if (s.k == "arrow") { const w = k < 1 ? dir : s.stay ? X(M.t(...q), look([0, 0, 0], [0, 1, 2].map(i => q[i] - pos(.97)[i]))) : X(fb.torso, M.t(-.1, .3, -1.35), M.ry(PI)); arrowAt(w); if (s.glow && k < 1) box(X(dir, M.t(0, 0, 1.6)), [.3, .3, 3], "#fff0b0", 1); }
      else if (s.k == "knife") arms("FacaVoo", X(dir, M.rx(-t * 26), M.s(1.5, 1.5, 1.5)));
      else { const C = { fire: ["#ffe07a", "#ff8a2a"], bigfire: ["#fff0a0", "#ff7a1e"], arcane: ["#e4fbff", "#4aa8ff"], fey: ["#ffffff", "#d87aff"], ash: ["#b8b4ac", "#7a766f"] }[s.k], z = { fire: .4 + k * .6, bigfire: 1.5, arcane: .55, fey: .6, ash: .5 + k * .5 }[s.k]; box(X(M.t(...q), ang(t * 9, t * 7, 0)), [z, z, z], C[1], .9); box(X(M.t(...q), ang(t * 5, 1, t * 8)), [z * .62, z * .62, z * 1.05], C[0], 1); for (let m = 1; m < 5; m++) { const b0 = pos(Math.max(0, k - m * .07)), z2 = z * (1 - m * .18); box(X(M.t(...b0), ang(t * 7 + m, m, 0)), [z2, z2, z2].map(v => v * .7), C[m % 2], 1); } }
    }
    if (a.orb && t >= a.orb[0] && t < a.orb[1]) { const k = (t - a.orb[0]) / (a.orb[1] - a.orb[0]), q = places.above(), z = .3 + k * 1.4; box(X(M.t(...q), ang(t * 8, t * 6, 0)), [z, z, z], "#ff7a1e", 1); box(X(M.t(...q), ang(t * 5, 1, t * 7)), [z * .75, z * .75, z * .75].map((v, i) => v * (i ? 1 : 1.3)), "#fff0a0", 1); }
    if (a.beam && t >= a.beam[0] && t < a.beam[1]) { const k = (t - a.beam[0]) / (a.beam[1] - a.beam[0]), w = .9 * Math.min(1, k * 8, (1 - k) * 4), q = M.pt(h.b.la, [0, -1.2, 0]), z = [0, 3.4, -D]; const l = Math.hypot(...[0, 1, 2].map(i => z[i] - q[i])), m = look(q, z); box(X(m, M.t(0, 0, -l / 2), M.rz(t * 6)), [w * .55, w * .55, l], "#ffffff", 1); box(X(m, M.t(0, 0, -l / 2), M.rz(-t * 4)), [w, w, l * .99], "#ffe27a", 1, .5); }
  };
  return { o, solids, D, fx: () => (a.fx || []).forEach((e, i) => { const f = FX[e.k]; if (t >= e.t && t < e.t + (e.long || f.life) * 1.3) particles(e, i + 1, place(e), t); }),
    trail: () => { const tr = a.trail; if (!tr || t < tr[0] || t > tr[1] + .12) return; for (const side of a.claws ? ["ra", "la"] : ["ra"]) { const tri = [], N = 14, pts = []; for (let i = 0; i <= N; i++) { const q = clamp(t - .13 * (1 - i / N), tr[0], tr[1]), s = hero(o, q), tp = tipOf(o, s, side), base = a.claws ? M.pt(s.b[side], [0, -.7, 0]) : M.pt(s.w, [0, -1, -TIP[o.W] * (tr[2] == "thin" ? .82 : .35)]), k = i / N; pts.push([tp, tp.map((v, n) => lerp(v, base[n], k))]); } for (let i = 0; i < N; i++) tri.push(...quad(pts[i][0], pts[i + 1][0], pts[i + 1][1], pts[i][1])); const m = mesh(tri); draw(m, M.id(), TRAIL[tr[2] || ""], 1, .62); gl.deleteBuffer(m.b); } } };
}
// today's: the strike at 1.85 s, joints at once, the weapon stiff in the arm
const OLD_OF = { rodopio: "machadada", arma_presa: "machadada", no_pe: "pancada", quatro_apoios: "garras", corda: "flechada", flecha_perdida: "tiro_certeiro", faca_escorrega: "faca", culatra: "bola_fogo", fumaca: "missil", luz_apaga: "raio_de_luz", engasgo: "sopro" };
function oldScene(id, t) {
  const o = prepare(id), old = A[id] ? id : OLD_OF[id] || "golpe", keys = OLD[old], g = OLDG[o.a.guard] || OLDG.nada, S = 1.85, miss = !A[id];
  const conv = p => { const q = full(p && Object.keys(p).length ? p : g); if (p && p.pos) q.p = [...p.pos]; return q; };
  const at = (ks, x) => { if (x >= ks[ks.length - 1][0]) return conv(null); for (let i = 0; i < ks.length - 1; i++) if (x >= ks[i][0] && x < ks[i + 1][0]) { const d = ks[i + 1][0] - ks[i][0]; let k = (x - ks[i][0]) / d; k = d <= .2 ? 1 - (1 - k) ** 2 : k * k * (3 - 2 * k); const a = conv(ks[i][1]), b = conv(ks[i + 1][1]), r = {}; for (const c in CH) r[c] = a[c].map((v, n) => lerp(v, b[c][n], k)); r.shake = [(ks[i][2] || 0) * (1 - k) + (ks[i + 1][2] || 0) * k]; return r; } return conv(null); };
  const p = live(at(keys, t), t, 0), b = body(p, AT, 1), D = o.D, foeAt = X(M.t(0, 0, -D), M.ry(PI)), G0 = full(OLDG.espada); if (OLDG.espada.pos) G0.p = OLDG.espada.pos;
  let fp = G0; if (!miss && t > S) { const x = t - S, ks = OLD.hit; if (x < .85) { const sv = g; fp = at(ks.map(k => Object.keys(k[1]).length ? k : [k[0], OLDG.espada]), x); } }
  const fb = body(live(fp, t, 2), foeAt, 1), w = o.W;
  return { solids: () => { person(b, HERO); person(fb, HOOD); arms("Espada", fb.ra); if (w == "FacaVoo") arms("Espada", b.ra); else if (w) arms(w, w == "Arco" ? held(b.la, [BOW, 0, 0]) : b.ra) /* the bow already stands in the hand (Enemies.GRIP_TURN) */;
      for (const s of (o.a.shots || o.a.freeArrow && [{ k: "arrow" }] || []).slice(0, 1)) { const t0 = 1.5, k = (t - t0) / .35; if (k > 0 && k < 1) { const q = [0, lerp(4.2, 3.6, k) + Math.sin(PI * k) * .8, lerp(-1, -D + .5, k)]; s.k == "arrow" ? box(M.t(...q), [.12, .12, 2.6], "#785430") : s.k == "knife" ? arms("FacaVoo", X(M.t(...q), M.rx(-t * 14), M.s(1.4, 1.4, 1.4))) : box(M.t(...q), [1, 1, 1], s.k == "ash" ? "#96928c" : s.k.includes("fire") ? "#ff7828" : "#fff4c8", 1); } } }, fx() { }, trail() { }, label: t > S && t < S + 1.2 ? (miss ? "falhou" : "") : "" };
}

// ------------------------------------------------------------------ the shot
const view = { yaw: 1.28, pitch: .2, zoom: 1 };
function shoot(sc, id, t, x, y, w, h) {
  const o = prepare(id), D = o.D, near = D < 6, a = o.a, asp = w / h, fov = .62;
  const tgt = [0, 2.75, -D * (near ? .42 : .47)], dist = (near ? 14.5 : 9.5 + D * .82) * view.zoom * Math.max(1, 1.35 / asp), cy = Math.cos(view.yaw), sy = Math.sin(view.yaw), cp = Math.cos(view.pitch), sp = Math.sin(view.pitch);
  const st = a.shakeAt ?? a.hit, q = sc.fx.length === 0 && a.shake && t > st && t < st + .35 ? a.shake * (1 - (t - st) / .35) : 0;
  const eye = [tgt[0] + dist * sy * cp + Math.sin(t * 90) * q, tgt[1] + dist * sp + Math.cos(t * 77) * q, tgt[2] + dist * cy * cp];
  const cam = look(eye, tgt), f = 1 / Math.tan(fov / 2), n = .5, r = 220, P0 = [f / asp, 0, 0, 0, 0, f, 0, 0, 0, 0, (r + n) / (n - r), -1, 0, 0, 2 * r * n / (n - r), 0];
  gl.viewport(x, y, w, h); gl.scissor(x, y, w, h); gl.enable(gl.SCISSOR_TEST); gl.clearColor(.84, .77, .63, 1); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
  gl.uniformMatrix4fv(uV, false, X(P0, inv(cam))); gl.uniform3fv(uE, eye); gl.disable(gl.BLEND);
  shadow = false; box(M.t(0, -.55, 0), [300, 1, 300], "#7d8a4a");
  const cells = near ? [-1, 0, 1, 2] : [-1, 0, 1, 2, 3];
  for (const c of cells) for (const s of [-1, 0, 1]) { const hx = X(M.t(s * 4.8, -.035, -c * 5.54 + (s ? 2.77 : 0)), M.ry(0)); draw(HEX, X(hx, M.s(3.2, 1, 3.2)), "#6d7a3e", .2); draw(HEX, X(hx, M.t(0, .012, 0), M.s(3.08, 1, 3.08)), "#8c9a56", .2); }
  gl.enable(gl.POLYGON_OFFSET_FILL); gl.polygonOffset(-1, -1); shadow = true; sc.solids(); shadow = false; gl.disable(gl.POLYGON_OFFSET_FILL);
  sc.solids(); sc.fx(); gl.enable(gl.BLEND); gl.depthMask(false); sc.trail(); gl.depthMask(true); gl.disable(gl.BLEND);
}
