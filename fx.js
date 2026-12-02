// Effets visuels de l'ouverture des boosters : éclair, particules, rayons, secousse, carte holographique.
// Tout est facultatif : si ce fichier ne charge pas, la page des boosters marche comme avant (voir index.html).
// Les animations sont réduites au minimum quand l'appareil demande « moins d'animations ».
const WMFX = (() => {
  const reduced = () => window.matchMedia && matchMedia("(prefers-reduced-motion: reduce)").matches;
  const h = (tag, cls) => { const e = document.createElement(tag); if (cls) e.className = cls; return e; };
  const rnd = (a, b) => a + Math.random() * (b - a);

  const css = `
html,body{overflow-x:clip}
.fx-flash{position:fixed;inset:0;z-index:60;pointer-events:none;opacity:0;animation:fxflash .8s ease-out forwards}
@keyframes fxflash{0%{opacity:0}12%{opacity:1}100%{opacity:0}}
.fx-dim{position:fixed;inset:0;z-index:40;pointer-events:none;background:radial-gradient(circle at 50% 45%,rgba(0,0,0,.35),rgba(0,0,0,.88));opacity:0;transition:opacity .6s}
.fx-dim.on{opacity:1}
.fx-canvas{position:fixed;inset:0;width:100%;height:100%;z-index:70;pointer-events:none}
.fx-rays{position:absolute;left:50%;top:50%;width:min(160vmax,1800px);aspect-ratio:1;margin:calc(min(160vmax,1800px) / -2) 0 0 calc(min(160vmax,1800px) / -2);z-index:-1;pointer-events:none;opacity:0;transition:opacity .9s;
  background:repeating-conic-gradient(from 0deg,rgba(255,214,102,.0) 0deg 9deg,rgba(255,214,102,.34) 12deg,rgba(255,214,102,.0) 15deg);
  -webkit-mask:radial-gradient(circle,#000 0,transparent 60%);mask:radial-gradient(circle,#000 0,transparent 60%);animation:fxspin 40s linear infinite}
.fx-rays.on{opacity:1}
@keyframes fxspin{to{transform:rotate(360deg)}}
.fx-banner{position:fixed;left:0;right:0;top:15vh;z-index:80;text-align:center;pointer-events:none;font:800 clamp(1.8rem,7vw,3.6rem)/1 var(--font,system-ui);letter-spacing:.14em;color:#ffe08a;
  text-shadow:0 0 12px rgba(255,200,60,.9),0 0 40px rgba(255,160,0,.7),0 2px 0 #7a5200;opacity:0;animation:fxbanner 2.6s ease-out forwards}
@keyframes fxbanner{0%{opacity:0;transform:scale(1.6);letter-spacing:.5em}18%{opacity:1;transform:scale(1);letter-spacing:.14em}80%{opacity:1}100%{opacity:0;transform:translateY(-10px)}}
.fx-quake{animation:fxquake .5s}
@keyframes fxquake{10%{transform:translate(-7px,4px)}25%{transform:translate(6px,-5px)}40%{transform:translate(-5px,-4px)}55%{transform:translate(5px,3px)}70%{transform:translate(-3px,2px)}85%{transform:translate(2px,-2px)}100%{transform:none}}
/* Le paquet : charge, puis éclate */
.pack.charging{animation:fxcharge .28s linear infinite,fxglow 1.4s ease-in forwards;border-color:#ffe08a}
@keyframes fxcharge{0%,100%{transform:translate(0,0) rotate(0)}25%{transform:translate(-3px,1px) rotate(-2deg)}50%{transform:translate(3px,-1px) rotate(2deg)}75%{transform:translate(-2px,-2px) rotate(-1deg)}}
@keyframes fxglow{from{box-shadow:0 0 0 rgba(255,200,60,0)}to{box-shadow:0 0 70px 14px var(--glow,#f0b429),inset 0 0 40px var(--glow,#f0b429)}}
.pack.tear{animation:fxtear .55s cubic-bezier(.2,.8,.2,1) forwards}
@keyframes fxtear{0%{transform:scale(1);filter:brightness(1)}40%{transform:scale(1.25);filter:brightness(3)}100%{transform:scale(1.9);opacity:0;filter:brightness(5)}}
/* La carte retournée : entrée, suspense, éclat */
.slot .flip{animation:fxrise .55s cubic-bezier(.2,.9,.3,1.2) both}
@keyframes fxrise{from{opacity:0;transform:translateY(40px) scale(.85)}to{opacity:1;transform:none}}
.flip.charge .back{animation:fxcharge .16s linear infinite;box-shadow:0 0 36px var(--rc,#f0b429),inset 0 0 24px var(--rc,#f0b429)}
.flip.on.pop{animation:fxpop .5s cubic-bezier(.2,.9,.3,1.3)}
@keyframes fxpop{0%{transform:scale(.9)}55%{transform:scale(1.09)}100%{transform:scale(1)}}
.flip.on .wc{box-shadow:0 0 28px var(--rc)}
.flip.on.epic .wc{animation:fxring 1.6s ease-out 1}
@keyframes fxring{0%{box-shadow:0 0 0 0 var(--rc),0 0 28px var(--rc)}100%{box-shadow:0 0 0 38px rgba(155,89,208,0),0 0 28px var(--rc)}}
/* Carte légendaire : reflet doré + effet holographique qui suit le doigt ou la souris */
.wc.legend{overflow:hidden}
.wc.legend::after{content:"";position:absolute;inset:0;background:linear-gradient(115deg,transparent 35%,rgba(255,236,160,.38) 50%,transparent 65%);background-size:250% 100%;animation:fxsheen 3.2s linear infinite;pointer-events:none}
@keyframes fxsheen{from{background-position:200% 0}to{background-position:-100% 0}}
.wc.holo{transform:perspective(700px) rotateX(var(--rx,0deg)) rotateY(var(--ry,0deg));transition:transform .12s ease-out;will-change:transform;touch-action:none}
.wc.holo.idle{animation:fxsway 4.2s ease-in-out infinite}
@keyframes fxsway{0%,100%{transform:perspective(700px) rotateX(3deg) rotateY(-7deg)}50%{transform:perspective(700px) rotateX(-3deg) rotateY(7deg)}}
.wc.holo::before{content:"";position:absolute;inset:0;z-index:2;pointer-events:none;mix-blend-mode:overlay;opacity:.5;
  background:radial-gradient(circle at var(--mx,50%) var(--my,30%),rgba(255,255,255,.95),transparent 42%),
  linear-gradient(115deg,#ff5e5e,#ffd35e,#5eff9a,#5ec8ff,#c35eff,#ff5e5e);background-size:100% 100%,300% 300%;background-position:0 0,var(--mx,50%) var(--my,50%)}
@media (prefers-reduced-motion:reduce){
  .fx-rays{animation:none}.fx-banner{animation:fxfade 2.6s forwards}.fx-quake,.flip.on.pop,.flip.charge .back,.pack.charging,.pack.tear,.slot .flip,.flip.on.epic .wc,.wc.legend::after,.wc.holo.idle{animation:none}
  .wc.holo{transition:none}}
@keyframes fxfade{0%,80%{opacity:1}100%{opacity:0}}`;
  document.head.append(Object.assign(h("style"), { textContent: css }));

  // ---------- Particules (un seul canvas, créé à la demande) ----------
  let cv = null, ctx = null, parts = [], raf = 0, last = 0;
  function ensureCanvas() {
    if (cv) return;
    cv = h("canvas", "fx-canvas"); cv.setAttribute("aria-hidden", "true"); document.body.append(cv);
    ctx = cv.getContext("2d");
    const fit = () => { const d = Math.min(window.devicePixelRatio || 1, 2); cv.width = innerWidth * d; cv.height = innerHeight * d; ctx.setTransform(d, 0, 0, d, 0, 0); };
    fit(); addEventListener("resize", fit);
  }
  function frame(t) {
    const dt = Math.min(0.05, (t - last) / 1000 || 0.016); last = t;
    ctx.clearRect(0, 0, innerWidth, innerHeight);
    ctx.globalCompositeOperation = "lighter";
    parts = parts.filter((p) => (p.age += dt) < p.life);
    for (const p of parts) {
      p.vy += p.g * dt; p.vx *= 1 - p.drag * dt; p.vy *= 1 - p.drag * dt;
      p.x += p.vx * dt; p.y += p.vy * dt; p.rot += p.spin * dt;
      const k = 1 - p.age / p.life;
      ctx.globalAlpha = Math.max(0, Math.min(1, k * 1.6));
      ctx.fillStyle = p.color;
      ctx.save(); ctx.translate(p.x, p.y); ctx.rotate(p.rot);
      if (p.star) { const s = p.size * (0.5 + k); ctx.beginPath(); for (let i = 0; i < 8; i++) { const r = i % 2 ? s * 0.35 : s; ctx.lineTo(Math.cos(i * Math.PI / 4) * r, Math.sin(i * Math.PI / 4) * r); } ctx.closePath(); ctx.fill(); }
      else { ctx.beginPath(); ctx.arc(0, 0, p.size * (0.4 + k * 0.6), 0, 7); ctx.fill(); }
      ctx.restore();
    }
    ctx.globalAlpha = 1;
    raf = parts.length ? requestAnimationFrame(frame) : 0;
    if (!raf) ctx.clearRect(0, 0, innerWidth, innerHeight);
  }
  function add(list) {
    if (reduced()) return;
    ensureCanvas();
    parts = parts.concat(list).slice(-500);
    if (!raf) { last = performance.now(); raf = requestAnimationFrame(frame); }
  }
  const palette = (c) => [c, "#fff6d0", c];
  // Gerbe de particules partant d'un point
  function burst(x, y, color, count = 40, speed = 360) {
    const cols = palette(color), list = [];
    for (let i = 0; i < count; i++) {
      const a = rnd(0, Math.PI * 2), v = rnd(speed * 0.3, speed);
      list.push({ x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v - speed * 0.15, g: 260, drag: 1.4, life: rnd(0.8, 1.7), age: 0, size: rnd(2, 6), color: cols[i % 3], star: Math.random() < 0.45, rot: rnd(0, 6), spin: rnd(-6, 6) });
    }
    add(list);
  }
  // Braises dorées qui montent doucement (légendaire)
  function embers(el, color, ms = 3200) {
    if (reduced()) return;
    const t0 = performance.now(), id = setInterval(() => {
      if (!el.isConnected || performance.now() - t0 > ms) return clearInterval(id);
      const r = el.getBoundingClientRect(), list = [];
      for (let i = 0; i < 4; i++) list.push({ x: rnd(r.left, r.right), y: rnd(r.top + r.height * 0.4, r.bottom), vx: rnd(-20, 20), vy: rnd(-130, -50), g: -20, drag: 0.4, life: rnd(1.2, 2.4), age: 0, size: rnd(1.5, 4), color: Math.random() < 0.5 ? color : "#fff6d0", star: Math.random() < 0.5, rot: 0, spin: rnd(-3, 3) });
      add(list);
    }, 90);
  }

  const center = (el) => { const r = el.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2]; };
  const vibrate = (p) => { try { navigator.vibrate && navigator.vibrate(p); } catch {} };

  function flash(color) {
    if (reduced()) return;
    const f = h("div", "fx-flash"); f.style.background = "radial-gradient(circle at 50% 45%,#fff 0,#fff 8%," + color + " 35%,transparent 75%)";
    document.body.append(f); setTimeout(() => f.remove(), 900);
  }
  function quake() {
    const m = document.querySelector("main"); if (!m || reduced()) return;
    m.classList.remove("fx-quake"); void m.offsetWidth; m.classList.add("fx-quake");
    setTimeout(() => m.classList.remove("fx-quake"), 600);
  }
  function banner(text) {
    const b = h("div", "fx-banner"); b.textContent = text; b.setAttribute("aria-hidden", "true");
    document.body.append(b); setTimeout(() => b.remove(), 2700);
  }

  // Obscurcit la page autour de la carte, et fait tourner des rayons derrière elle
  let dim = null, rays = null;
  function stage(slot, on) {
    if (on) {
      if (!dim) { dim = h("div", "fx-dim"); document.body.append(dim); }
      requestAnimationFrame(() => dim && dim.classList.add("on"));
      if (!rays) { rays = h("div", "fx-rays"); slot.style.position = "relative"; slot.style.zIndex = "50"; slot.prepend(rays); }
    } else if (dim) { dim.classList.remove("on"); }
  }
  function rayson() { if (rays) requestAnimationFrame(() => rays && rays.classList.add("on")); }

  // Inclinaison holographique : suit la souris ou le doigt, se balance seule sinon
  function holo(card) {
    card.classList.add("holo", "idle");
    const set = (e) => {
      const r = card.getBoundingClientRect(), x = (e.clientX - r.left) / r.width, y = (e.clientY - r.top) / r.height;
      card.classList.remove("idle");
      card.style.setProperty("--ry", ((x - 0.5) * 26).toFixed(1) + "deg");
      card.style.setProperty("--rx", ((0.5 - y) * 26).toFixed(1) + "deg");
      card.style.setProperty("--mx", (x * 100).toFixed(0) + "%");
      card.style.setProperty("--my", (y * 100).toFixed(0) + "%");
    };
    const rest = () => { card.style.removeProperty("--rx"); card.style.removeProperty("--ry"); card.classList.add("idle"); };
    card.addEventListener("pointermove", set);
    card.addEventListener("pointerleave", rest);
    card.addEventListener("pointerup", (e) => { if (e.pointerType === "touch") rest(); });
  }

  // ---------- Appels utilisés par la page ----------
  // Le paquet se charge (secousses, lueur), puis éclate : la couleur de la lueur annonce la meilleure carte
  function packCharge(pack, color) { pack.style.setProperty("--glow", color); pack.classList.add("charging"); vibrate(30); }
  function packTear(pack, color, strong) {
    pack.classList.remove("charging"); pack.classList.add("tear");
    const [x, y] = center(pack);
    flash(color); burst(x, y, color, strong ? 90 : 45, strong ? 520 : 380);
    if (strong) { quake(); vibrate([40, 30, 90]); }
  }
  function packReset(pack) { pack.classList.remove("charging", "tear"); pack.style.removeProperty("--glow"); }

  // Avant le retournement d'une carte rare ou mieux : la carte tremble et brille
  function suspense(flip, rarity) {
    if (!["rare", "epique", "legendaire", "secrete"].includes(rarity)) return;
    flip.classList.add("charge");
    if (rarity === "legendaire" || rarity === "secrete") stage(flip.parentElement, true);
  }
  // Au retournement
  function reveal(flip, rarity, color) {
    flip.classList.remove("charge");
    const [x, y] = center(flip), card = flip.querySelector(".wc");
    if (rarity === "peu_commune") { burst(x, y, color, 14, 220); }
    else if (rarity === "rare") { flip.classList.add("pop"); burst(x, y, color, 36, 340); vibrate(20); }
    else if (rarity === "epique") { flip.classList.add("pop", "epic"); flash(color); burst(x, y, color, 70, 440); vibrate([30, 20, 50]); }
    else if (rarity === "legendaire" || rarity === "secrete") {
      flip.classList.add("pop");
      flash("#ffc83c"); quake(); rayson();
      burst(x, y, "#ffc83c", 130, 620); setTimeout(() => burst(x, y, "#ffe9a8", 70, 380), 180);
      banner(rarity === "secrete" ? "CARTE SECRÈTE" : "LÉGENDAIRE");
      embers(flip, "#ffc83c");
      vibrate([60, 40, 140, 40, 60]);
      if (card) holo(card);
    }
  }
  // Quand on passe à la carte suivante ou qu'on ferme
  function clear() {
    if (dim) { const d = dim; dim = null; d.classList.remove("on"); setTimeout(() => d.remove(), 700); }
    if (rays) { rays.remove(); rays = null; }
    const s = document.getElementById("slot"); if (s) { s.style.position = ""; s.style.zIndex = ""; }
  }

  return { packCharge, packTear, packReset, suspense, reveal, clear, burst, reduced };
})();
