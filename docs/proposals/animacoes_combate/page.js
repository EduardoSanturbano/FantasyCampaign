const Q = new URLSearchParams(location.search), $ = s => document.querySelector(s);
if (Q.has("sheet")) {
  const ids = Q.get("sheet").split(","), n = +(Q.get("n") || 10), W0 = +(Q.get("w") || 190), H0 = Math.round(W0 * .8); view.yaw = +(Q.get("yaw") || view.yaw);
  document.body.innerHTML = ""; document.body.style.cssText = "margin:0;background:#222;color:#fff;font:12px sans-serif;display:block"; cv.width = W0; cv.height = H0;
  for (const id of ids) {
    const o = prepare(id), end = Q.has("old") ? 3 : Math.max(o.end, o.a.hit + .8), h = o.a.hit; const times = F[id] || Q.has("old") ? [...Array(n).keys()].map(i => i * end / (n - 1)) : [0, h * .45, h * .8, h * .93, h, h + .1, h + .28, h + .5, (h + .5 + end) / 2, end].slice(0, n);
    const c = document.createElement("canvas"); c.width = W0 * times.length; c.height = H0; const x = c.getContext("2d");
    times.forEach((t, i) => { shoot(Q.has("old") ? oldScene(id, t) : scene(id, t), id, t, 0, 0, W0, H0); x.drawImage(cv, i * W0, 0); x.fillStyle = "#000"; x.font = "12px sans-serif"; x.fillText((i ? "" : id + " ") + t.toFixed(2), i * W0 + 5, 14); });
    c.style.display = "block"; document.body.append(c);
  }
} else {
  let id = "golpe", t = 0, last = 0, speed = 1, playing = true; $("#stage").append(cv);
  const nav = $("nav"), add = (title, ids, set) => { const h = document.createElement("h3"); h.textContent = title; nav.append(h); for (const i of ids) { const b = document.createElement("button"); b.textContent = set[i].name; b.id = "b_" + i; b.onclick = () => pick(i); nav.append(b); } };
  const sec = s => { const h = document.createElement("h2"); h.textContent = s; nav.append(h); };
  sec("Ataques"); for (const [g, l] of GROUPS) add(g, l, A);
  sec("Falhas"); add("Por pouco: mérito do outro", Object.keys(F).filter(i => F[i].near), F); add("Imprevistos", Object.keys(F).filter(i => !F[i].near), F);
  const pick = i => { id = i; t = 0; document.querySelectorAll("nav button").forEach(b => b.classList.toggle("on", b.id == "b_" + i)); $("#title").textContent = (A[i] || F[i]).name; $("#of").textContent = F[i] ? F[i].of : ""; location.hash = i; };
  document.querySelectorAll("[data-s]").forEach(b => b.onclick = () => { speed = +b.dataset.s; document.querySelectorAll("[data-s]").forEach(c => c.classList.toggle("on", c == b)); });
  $("#bar").oninput = e => { playing = false; t = +e.target.value; $("#play").textContent = "▶"; }; $("#play").onclick = () => { playing = !playing; $("#play").textContent = playing ? "❚❚" : "▶"; };
  let drag = null; cv.onpointerdown = e => { drag = [e.clientX, e.clientY]; cv.setPointerCapture(e.pointerId); }; cv.onpointermove = e => { if (!drag) return; view.yaw -= (e.clientX - drag[0]) * .008; view.pitch = clamp(view.pitch + (e.clientY - drag[1]) * .006, .02, 1.3); drag = [e.clientX, e.clientY]; }; cv.onpointerup = () => drag = null; cv.onwheel = e => { e.preventDefault(); view.zoom = clamp(view.zoom * (1 + e.deltaY * .001), .45, 1.8); };
  pick((A[location.hash.slice(1)] || F[location.hash.slice(1)]) ? location.hash.slice(1) : "golpe");
  if (Q.has("t")) { playing = false; t = +Q.get("t"); }
  const loop = now => {
    const dt = Math.min(.05, (now - last) / 1000); last = now; const o = prepare(id), len = Math.max(o.len, 3.3); if (playing) t = (t + dt * speed) % len;
    const r = $("#stage").getBoundingClientRect(), d = Math.min(2, devicePixelRatio), w = Math.round(r.width * d), h = Math.round(r.height * d); if (cv.width != w || cv.height != h) { cv.width = w; cv.height = h; }
    const tall = w < h * 1.3, a = oldScene(id, t), b = scene(id, t); // side by side, the proposal wider
    if (tall) { shoot(a, id, t, 0, h - (h * .42 | 0), w, h * .42 | 0); shoot(b, id, t, 0, 0, w, h * .575 | 0); } else { const c = w * .4 | 0; shoot(a, id, t, 0, 0, c - 3, h); shoot(b, id, t, c + 3, 0, w - c - 3, h); }
    $("#new").style.cssText = tall ? "left:14px;top:44%" : "left:calc(40% + 18px);top:10px"; $("#miss").textContent = a.label || ""; $("#bar").max = len; $("#bar").value = t; requestAnimationFrame(loop);
  };
  requestAnimationFrame(loop);
}
