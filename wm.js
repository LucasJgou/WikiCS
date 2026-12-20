// Outils partagés par toutes les pages Wikimaster : comptes, cartes, booster, style.
const WM = (() => {
  const ok = typeof SUPABASE_URL === "string" && typeof SUPABASE_KEY === "string" && !SUPABASE_URL.includes("VOTRE-PROJET");
  const root = ok ? SUPABASE_URL.replace(/\/$/, "") : "";
  const tt = (fr, v) => window.t(fr, v);
  const lab = (fr, color) => { const a = [null, color]; Object.defineProperty(a, 0, { get: () => tt(fr) }); return a; };   // [nom traduit, couleur]
  const RAR = { commune: lab("Commune", "#8aa0a8"), peu_commune: lab("Peu commune", "#2f9e6b"), rare: lab("Rare", "#3b82d6"), epique: lab("Épique", "#9b59d0"), legendaire: lab("Légendaire", "#f0b429"), secrete: lab("Secrète", "#d4af37") };
  const ORDER = ["secrete", "legendaire", "epique", "rare", "peu_commune", "commune"];
  const CATS = {}; Object.entries({ lieu: "Lieu", salle: "Salle", asso: "Asso", evenement: "Événement", tradition: "Tradition", cours: "Cours", personne: "Personne", autre: "Autre" })
    .forEach(([k, fr]) => Object.defineProperty(CATS, k, { get: () => tt(fr), enumerable: true }));
  const COST = 15;
  const CAT_EMO = { lieu: "📍", salle: "🚪", asso: "🤝", evenement: "🎉", tradition: "🎭", cours: "📘", personne: "🧑‍🎓", autre: "✨" };

  // ---------- Petits outils ----------
  const h = (tag, cls, text) => { const e = document.createElement(tag); if (cls) e.className = cls; if (text !== undefined) e.textContent = text; return e; };

  const css = `
:root{--ink:#10252d;--paper:#f5f6f2;--line:#c9d0cb;--signal:#f0b429;--good:#2f9e6b;--bad:#d2493f;--font:"Bricolage Grotesque",system-ui,-apple-system,"Segoe UI",sans-serif}
*{box-sizing:border-box}
html{-webkit-text-size-adjust:100%;scroll-behavior:smooth}
body{margin:0;font-family:var(--font);line-height:1.45;background:var(--ink);color:var(--paper);min-height:100vh;-webkit-tap-highlight-color:transparent}
main{max-width:980px;margin:0 auto;padding:max(16px,env(safe-area-inset-top)) max(16px,env(safe-area-inset-right)) 40px max(16px,env(safe-area-inset-left))}
main:focus{outline:none}
a{color:var(--signal)}
h1{font-size:1.9rem;font-weight:800;margin:.8rem 0 .25rem}
.lead{color:#c3cec9;max-width:60ch;margin:0 0 1.25rem}
.skip{position:absolute;left:12px;top:-80px;z-index:50;background:var(--signal);color:var(--ink);padding:.8rem 1rem;border-radius:12px;font-weight:800;text-decoration:none}
.skip:focus{top:12px}
.top{display:flex;flex-wrap:wrap;align-items:center;gap:.6rem 1rem;justify-content:space-between;margin-bottom:.5rem}
.top nav{display:flex;flex-wrap:wrap;gap:.4rem}
.top nav a,.top nav .linkbtn{display:inline-flex;align-items:center;min-height:44px;padding:0 .9rem;border-radius:999px;background:rgba(255,255,255,.08);color:var(--paper);font-weight:700;text-decoration:none}
.top nav a:hover,.top nav .linkbtn:hover{background:rgba(255,255,255,.18)}
.top nav a[aria-current=page]{background:var(--signal);color:var(--ink)}
.top nav a.play{background:linear-gradient(135deg,#34b27b,#1d8a5a);color:#fff;font-weight:800;box-shadow:0 0 0 2px rgba(255,255,255,.85),0 4px 16px rgba(52,178,123,.55);margin-left:.3rem}
.top nav a.play:hover{background:linear-gradient(135deg,#3fc88a,#23a06b);transform:translateY(-1px)}
.top nav a.play:focus-visible{outline:3px solid var(--signal);outline-offset:3px}
.top nav a.play::before{content:"📍";margin-right:.4rem}
.top nav .alert-dot[hidden]{display:none}
.top nav .alert-dot{display:inline-flex;align-items:center;justify-content:center;min-width:1.25rem;height:1.25rem;margin-left:.4rem;padding:0 .3rem;border-radius:999px;background:#e5484d;color:#fff;font-size:.75rem;font-weight:800}
.top nav a.play::after{content:"→";margin-left:.4rem}
.acct{position:relative}
.acct-btn{cursor:pointer;color:var(--paper);gap:.5rem;font:inherit;font-weight:700}
.acct-btn:hover{background:rgba(255,255,255,.14)}
.acct-btn .caret{font-size:.8em;opacity:.8}
.acct-menu{position:absolute;right:0;top:calc(100% + .4rem);z-index:200;min-width:230px;display:flex;flex-direction:column;gap:.15rem;padding:.4rem;background:var(--ink);border:1px solid rgba(245,246,242,.25);border-radius:14px;box-shadow:0 12px 32px rgba(0,0,0,.45)}
.acct-menu[hidden]{display:none}
.acct-menu button{display:block;width:100%;min-height:44px;text-align:left;background:none;border:0;border-radius:10px;padding:.5rem .8rem;color:var(--paper);font:inherit;font-weight:700;cursor:pointer}
.acct-menu button:hover,.acct-menu button:focus-visible{background:rgba(255,255,255,.12)}
.acct-menu button.danger{color:#ff9a92;border-top:1px solid rgba(245,246,242,.15);border-radius:0 0 10px 10px;margin-top:.2rem}
@media (max-width:560px){.acct-menu{left:0;right:auto;min-width:min(260px,calc(100vw - 32px))}}
.acct-lang{display:flex;align-items:center;justify-content:space-between;gap:.8rem;padding:.4rem .8rem;color:#9fb0aa;font-weight:700}
.top .who{display:flex;flex-wrap:wrap;align-items:center;gap:.5rem}
.top .who button{min-height:44px;padding:.5rem 1rem}
.pill{display:inline-flex;align-items:center;min-height:44px;background:rgba(16,37,45,.85);border:1px solid rgba(245,246,242,.35);border-radius:999px;padding:0 1rem;font-weight:700}
.note{background:rgba(240,180,41,.15);border-left:4px solid var(--signal);padding:.6rem .8rem;border-radius:6px;margin:1rem 0;font-size:.95rem}
.box{background:rgba(255,255,255,.06);border-radius:14px;padding:1rem;max-width:420px;display:grid;gap:.7rem}
.box h2{margin:0;font-size:1.1rem}
label{display:grid;gap:.3rem;font-weight:600}
input,select,textarea{width:100%;min-height:48px;padding:.75rem;border-radius:12px;border:2px solid var(--line);font:600 1rem var(--font);background:#fff;color:var(--ink)}
[hidden]{display:none!important}
button{display:inline-flex;align-items:center;justify-content:center;gap:.4rem;min-height:48px;font:800 1rem var(--font);border:0;border-radius:12px;padding:.7rem 1.2rem;cursor:pointer;background:var(--signal);color:var(--ink);touch-action:manipulation;transition:transform .12s,filter .12s}
button:hover:not(:disabled){filter:brightness(1.08)}
button:active:not(:disabled){transform:scale(.97)}
button.ghost{background:rgba(255,255,255,.12);color:var(--paper);box-shadow:inset 0 0 0 1px rgba(245,246,242,.35)}
button.good{background:#1f7a50;color:#fff}
button.bad{background:#b3352c;color:#fff}
button:disabled{opacity:.55;cursor:not-allowed}
:focus-visible{outline:3px solid var(--signal);outline-offset:3px}
button.good:focus-visible,button.bad:focus-visible{outline-color:#fff}
.msg{min-height:1.4em;margin:.3rem 0;font-weight:600}
.acts{display:flex;flex-wrap:wrap;gap:.5rem;margin-top:.5rem}
.grid{display:grid;gap:1rem;grid-template-columns:repeat(auto-fill,minmax(min(100%,190px),1fr))}
.wc{position:relative;background:var(--paper);color:var(--ink);border-radius:16px;padding:.6rem .6rem .9rem;border:4px solid var(--rc,var(--line));display:flex;flex-direction:column;gap:.35rem;height:100%;text-align:left}
.wc .art{aspect-ratio:4/3;border-radius:10px;overflow:hidden;background:linear-gradient(135deg,var(--ink),var(--rc,#456));display:grid;place-items:center}
.wc .art img{width:100%;height:100%;object-fit:cover;display:block}
.emo{font-size:3rem}
.wc h3{margin:.2rem 0 0;font-size:1.1rem;font-weight:800}
.wc p{margin:0;font-size:.9rem;color:#3b4c47}
.wc .meta{display:flex;justify-content:space-between;gap:.5rem;font-size:.82rem;font-weight:700}
.wc .rar::before{content:"";display:inline-block;width:.65em;height:.65em;border-radius:50%;background:var(--rc);margin-right:.35em}
.wc .qty{position:absolute;top:.8rem;right:.8rem;background:var(--ink);color:var(--signal);border-radius:99px;padding:.1rem .55rem;font-size:.8rem}
.wc.lock{opacity:.55;filter:grayscale(1);justify-content:center;align-items:center;min-height:240px}
.pack{display:grid;place-content:center;gap:.4rem;margin:1.5rem auto;width:200px;height:280px;border-radius:18px;background:linear-gradient(160deg,#1d4552,var(--ink));border:4px solid var(--signal);color:var(--paper);font:800 1.5rem var(--font);text-align:center}
.pack small{font:600 .9rem var(--font);color:var(--signal)}
.pack:hover:not(:disabled){transform:translateY(-4px) rotate(-1.5deg);filter:none}
.pack:disabled{opacity:.6}
.shake{animation:sh .9s}
@keyframes sh{0%,100%{transform:rotate(0)}15%{transform:rotate(-6deg)}30%{transform:rotate(6deg)}45%{transform:rotate(-8deg)}60%{transform:rotate(8deg)}80%{transform:rotate(-3deg)}}
.hand{display:grid;gap:1rem;grid-template-columns:repeat(auto-fit,minmax(180px,1fr));margin-top:1rem}
.flip{position:relative;display:block;width:100%;min-height:310px;padding:0;background:none;border-radius:16px;perspective:900px;color:inherit}
.flip .back,.flip .front{position:absolute;inset:0;backface-visibility:hidden;transition:transform .5s}
.flip .back{display:grid;place-items:center;font-size:3rem;background:linear-gradient(160deg,#1d4552,#0a1a20);border:4px solid var(--signal);border-radius:16px;color:var(--signal)}
.flip .front{transform:rotateY(180deg)}
.flip.on .back{transform:rotateY(-180deg)}
.flip.on .front{transform:rotateY(0)}
.flip.on .wc{box-shadow:0 0 28px var(--rc)}
.new{position:absolute;top:-8px;left:-8px;z-index:2;background:var(--good);color:#fff;font-style:normal;font-weight:800;font-size:.75rem;padding:.2rem .6rem;border-radius:99px}
.wc.secret{background:linear-gradient(160deg,#0b0b0b,#1c1608);color:#f3e2a1;border-color:#d4af37;box-shadow:0 0 0 2px #0b0b0b,0 0 18px rgba(212,175,55,.45);overflow:hidden}
.wc.secret h3{color:#f6dc7a}
.wc.secret p{color:#d9c88a}
.wc.secret .art{background:linear-gradient(135deg,#050505,#3a2d0a)}
.wc.secret .qty{background:#d4af37;color:#0b0b0b}
.wc.secret::after{content:"";position:absolute;inset:0;background:linear-gradient(115deg,transparent 35%,rgba(255,236,160,.32) 50%,transparent 65%);background-size:250% 100%;animation:sheen 3s linear infinite;pointer-events:none}
@keyframes sheen{from{background-position:200% 0}to{background-position:-100% 0}}
body{display:flex;flex-direction:column;min-height:100dvh}
main{flex:1 0 auto;width:100%}
.foot{width:100%;max-width:980px;margin:0 auto;padding:.9rem 16px max(.9rem,env(safe-area-inset-bottom));border-top:1px solid rgba(245,246,242,.12);text-align:center;font-size:.78rem;line-height:1.5;color:#9fb0aa}
.linkbtn{display:inline;min-height:0;background:none;border:0;padding:0;border-radius:4px;color:var(--signal);font:inherit;text-decoration:underline;cursor:pointer}
.foot .linkbtn{font-size:inherit;padding:.6rem .4rem}
dialog.credits{background:var(--ink);color:var(--paper);border:1px solid var(--line);border-radius:14px;padding:0;width:min(520px,calc(100vw - 24px));max-height:calc(100dvh - 24px);overflow:auto}
dialog.credits::backdrop{background:rgba(0,0,0,.65)}
.credits .bar{position:sticky;top:0;z-index:1;display:flex;justify-content:space-between;align-items:center;gap:1rem;padding:1rem 1.2rem .6rem;background:var(--ink)}
.credits .bar h2{margin:0;font-size:1.4rem;font-weight:800}
.credits .bar small{display:block;font-weight:600;font-size:.8rem;color:#9fb0aa}
.credits .body{padding:0 1.2rem 1.2rem}
.credits h3{margin:1.1rem 0 .5rem;font-size:1rem;color:var(--signal)}
.credits p{margin:.4rem 0;color:#c3cec9;font-size:.92rem}
.credits .row{display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:.5rem .8rem;background:rgba(255,255,255,.06);border-radius:12px;padding:.7rem .9rem;margin-bottom:.45rem}
.credits .row small{display:block;color:#9fb0aa}
.credits .row a{color:var(--signal)}
.credits .row a.pill2{background:var(--paper);color:var(--ink);font-weight:800;text-decoration:none;border-radius:10px;padding:.45rem .8rem}
@media (prefers-reduced-motion:reduce){.wc.secret::after{animation:none}.shake{animation:none}.flip .back,.flip .front{transition:none}button{transition:none}.pack:hover:not(:disabled){transform:none}html{scroll-behavior:auto}}
@media (max-width:560px){
h1{font-size:1.6rem}
.grid{grid-template-columns:repeat(2,1fr);gap:.7rem}
.wc{padding:.45rem .45rem .7rem;border-width:3px}
.wc h3{font-size:1rem}
.wc p{font-size:.85rem}
.emo{font-size:2.4rem}
.box{max-width:none}
.top nav a,.top nav .linkbtn{padding:0 .75rem}
.acts>button{flex:1 1 140px}
}`;
  document.head.append(Object.assign(h("style"), { textContent: css }));
  document.head.append(Object.assign(h("link"), { rel: "stylesheet", href: "https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:opsz,wght@12..96,400;12..96,600;12..96,800&display=swap" }));

  // ---------- Compte ----------
  let S = null; try { S = JSON.parse(localStorage.getItem("wm_s")); } catch {}
  const save = (s) => { S = s; try { s ? localStorage.setItem("wm_s", JSON.stringify(s)) : localStorage.removeItem("wm_s"); } catch {} };
  const mail = (id) => id.includes("@") ? id.trim() : id.trim().toLowerCase() + "@users.wikimaster.app";
  const keep = (j) => { try { sessionStorage.removeItem("wm_susp"); } catch {} cards = null; save({ token: j.access_token, refresh: j.refresh_token, exp: Date.now() + (j.expires_in || 3600) * 1000 - 60000, id: j.user.id, email: j.user.email }); };

  async function auth(path, body) {
    const r = await fetch(root + "/auth/v1/" + path, { method: "POST", headers: { apikey: SUPABASE_KEY, "Content-Type": "application/json" }, body: JSON.stringify(body) });
    const j = await r.json();
    if (!r.ok) throw new Error(/banned/i.test(JSON.stringify(j)) ? tt("Ce compte est suspendu.") : (j.error_description || j.msg || j.message || "HTTP " + r.status));
    return j;
  }
  const PSEUDO_WHY = { format: "Pseudo : 3 à 16 lettres, chiffres ou _.", interdit: "Ce pseudo n’est pas autorisé.", pris: "Ce pseudo est déjà pris." };
  const FMT = "Pseudo : 3 à 16 lettres, chiffres ou _.";
  const login = async (id, pw) => keep(await auth("token?grant_type=password", { email: mail(id), password: pw }));
  async function signup(pseudo, pw) {
    if (!/^[A-Za-z0-9_]{3,16}$/.test(pseudo)) throw new Error(tt(FMT));
    const bad = await fetch(root + "/rest/v1/rpc/pseudo_check", { method: "POST", headers: { apikey: SUPABASE_KEY, "Content-Type": "application/json" }, body: JSON.stringify({ p: pseudo }) })
      .then((r) => (r.ok ? r.json() : null)).catch(() => null);
    if (bad) throw new Error(tt(PSEUDO_WHY[bad] || "Pseudo refusé."));
    const j = await auth("signup", { email: mail(pseudo), password: pw, data: { pseudo } });
    if (!j.access_token) throw new Error(tt("Désactive « Confirm email » dans Supabase (Authentication → Providers → Email)."));
    keep(j);
  }
  async function token() {
    if (!S) return null;
    if (Date.now() > S.exp) { try { keep(await auth("token?grant_type=refresh_token", { refresh_token: S.refresh })); } catch { save(null); return null; } }
    return S.token;
  }
  async function api(path, o = {}) {
    const t = await token();
    return fetch(root + path, { ...o, headers: { apikey: SUPABASE_KEY, ...(t ? { Authorization: "Bearer " + t } : {}), ...(o.headers || {}) } });
  }
  async function json(path, o) {
    const r = await api(path, o);
    if (!r.ok) {
      let t = ""; try { t = (await r.text()).slice(0, 160); } catch {}
      if (S && /compte suspendu/.test(t)) {   // le compte a été banni pendant la session : déconnexion, et message sur l'écran de connexion
        try { sessionStorage.setItem("wm_susp", String(Date.now())); } catch {}
        save(null); location.reload();
      }
      throw new Error("HTTP " + r.status + " " + t);
    }
    return r.status === 204 ? null : r.json();
  }

  // L'API renvoie au plus 1000 lignes par requête : on lit par pages pour ne perdre aucune carte
  async function jsonAll(path) {
    const all = [];
    for (let from = 0; ; from += 1000) {
      const page = await json(path, { headers: { Range: from + "-" + (from + 999), "Range-Unit": "items" } });
      all.push(...page);
      if (page.length < 1000) return all;
    }
  }

  function authBox(done, admin) {
    const f = h("form", "box"), id = h("input"), pw = h("input"), msg = h("p", "msg");
    try { if (Date.now() - Number(sessionStorage.getItem("wm_susp") || 0) < 60000) msg.textContent = tt("Ce compte est suspendu."); } catch {}   // le drapeau reste quelques secondes : la page peut se recharger juste après
    id.placeholder = id.ariaLabel = tt(admin ? "E-mail admin" : "Pseudo"); id.required = true; id.autocomplete = "username";
    pw.type = "password"; pw.placeholder = pw.ariaLabel = tt("Mot de passe"); pw.required = true; pw.minLength = 6; pw.autocomplete = "current-password";
    const b1 = h("button", "", tt("Se connecter")); b1.type = "submit";
    f.append(h("h2", "", tt(admin ? "Connexion admin" : "Connecte-toi pour jouer")), id, pw, b1);
    const run = async (fn) => { msg.textContent = "…"; try { await fn(); done(); } catch (e) { msg.textContent = e.message; } };
    f.onsubmit = (e) => { e.preventDefault(); run(() => login(id.value, pw.value)); };
    if (!admin) {
      const b2 = h("button", "ghost", tt("Créer le compte")); b2.type = "button";
      b2.onclick = () => run(() => signup(id.value.trim(), pw.value));
      f.append(b2);
    }
    f.append(msg);
    return f;
  }

  // ---------- Son ----------
  // Tout est synthétisé avec WebAudio : aucun fichier audio, donc aucun droit d'auteur et rien à charger.
  // Le navigateur n'autorise le son qu'après une action du joueur : unlock() est appelé dans un clic.
  const sound = (() => {
    const KEY = "wm_sound";
    let ctx = null, bus = null;
    const enabled = () => { try { return localStorage.getItem(KEY) !== "0"; } catch { return true; } };
    function unlock() {
      try {
        const AC = window.AudioContext || window.webkitAudioContext;
        if (!AC) return false;
        if (!ctx) ctx = new AC();
        if (ctx.state === "suspended") ctx.resume();
        return true;
      } catch { ctx = null; return false; }
    }
    function note(freq, start, dur, type, vol) {
      const o = ctx.createOscillator(), g = ctx.createGain(), t0 = ctx.currentTime + start;
      o.type = type; o.frequency.setValueAtTime(freq, t0);
      g.gain.setValueAtTime(0.0001, t0);
      g.gain.exponentialRampToValueAtTime(vol, t0 + 0.02);
      g.gain.exponentialRampToValueAtTime(0.0001, t0 + dur);
      o.connect(g); g.connect(bus);
      o.start(t0); o.stop(t0 + dur + 0.05);
    }
    function stop() {
      if (!ctx || !bus) return;
      const b = bus; bus = null;
      try { b.gain.setTargetAtTime(0.0001, ctx.currentTime, 0.05); setTimeout(() => { try { b.disconnect(); } catch {} }, 600); } catch {}
    }
    function open() { stop(); bus = ctx.createGain(); bus.gain.value = 1; bus.connect(ctx.destination); }
    // Montée en tension pendant l'attente, puis accord et scintillement à l'instant où la carte se retourne
    function play(rarity, revealMs) {
      if (!enabled() || (rarity !== "legendaire" && rarity !== "secrete") || !unlock()) return;
      open();
      const r = (revealMs || 1300) / 1000;
      [261.63, 329.63, 392, 523.25, 659.25, 783.99].forEach((f, i) => note(f, r * i / 7, 0.4, "triangle", 0.1));
      [523.25, 659.25, 783.99, 1046.5].forEach((f) => note(f, r, 1.8, "sawtooth", 0.045));
      [1318.5, 1567.98, 2093].forEach((f, i) => note(f, r + 0.05 + i * 0.13, 1.3, "sine", 0.06));
      if (rarity === "secrete") note(130.81, 0, r + 1.8, "sine", 0.09);   // note grave en plus pour la carte secrète
    }
    function toggle() {
      const on = !enabled();
      try { localStorage.setItem(KEY, on ? "1" : "0"); } catch {}
      if (on && unlock()) { open(); note(659.25, 0, 0.25, "triangle", 0.1); note(987.77, 0.12, 0.3, "triangle", 0.1); } else stop();
      return on;
    }
    return { enabled, unlock, play, stop, toggle };
  })();

  // ---------- Cartes ----------
  let cards = null;
  async function loadCards() {
    if (cards) return cards;
    try { if (!ok) throw 0; cards = await jsonAll("/rest/v1/cards?select=*&approved=eq.true&order=name,id"); }
    catch { cards = []; }
    return cards;
  }

  function cardEl(c, qty) {
    const d = h("div", "wc" + (c.rarity === "secrete" ? " secret" : c.rarity === "legendaire" ? " legend" : "")); d.style.setProperty("--rc", RAR[c.rarity][1]);
    const art = h("div", "art");
    if (c.path || c.url) { const i = h("img"); i.src = c.url || root + "/storage/v1/object/public/cards/" + c.path; i.alt = ""; i.loading = "lazy"; art.append(i); }
    else art.append(h("span", "emo", c.emoji || CAT_EMO[c.category] || "❔"));
    const meta = h("div", "meta"); meta.append(h("span", "", CATS[c.category] || ""), h("span", "rar", RAR[c.rarity][0]));
    d.append(art, h("h3", "", c.name), meta, h("p", "", c.description));
    if (qty > 1) d.append(h("b", "qty", "×" + qty));
    return d;
  }

  // ---------- Jetons, collection, booster (tout est calculé côté serveur) ----------
  async function me() {
    if (!S) return null;
    return (await json("/rest/v1/profiles?select=pseudo,tokens&id=eq." + S.id))[0] || null;
  }
  async function owned() {
    if (!S) return {};
    const m = {}; (await jsonAll("/rest/v1/collection?select=card_id,qty&order=card_id")).forEach((r) => (m[r.card_id] = r.qty));
    return m;
  }
  const open = () => json("/rest/v1/rpc/open_booster", { method: "POST", headers: { "Content-Type": "application/json" }, body: "{}" });

  const openFree = () => json("/rest/v1/rpc/open_free_booster", { method: "POST", headers: { "Content-Type": "application/json" }, body: "{}" });

  // Réduit une photo à 1200 px max et la ré-encode en JPEG (retire aussi les données EXIF)
  async function compress(file) {
    const bmp = await createImageBitmap(file, { imageOrientation: "from-image" });
    let k = Math.min(1, 1200 / Math.max(bmp.width, bmp.height)), q = 0.82;
    for (let i = 0; ; i++) {
      const c = document.createElement("canvas");
      c.width = Math.round(bmp.width * k); c.height = Math.round(bmp.height * k);
      c.getContext("2d").drawImage(bmp, 0, 0, c.width, c.height);
      const b = await new Promise((r) => c.toBlob(r, "image/jpeg", q));
      if (b.size <= 1400000 || i >= 4) return b;
      q = Math.max(0.5, q - 0.1); k *= 0.85;
    }
  }

  // ---------- Titre affiché à côté du pseudo (gagné avec les défis Hardcore de CSguessr) ----------
  const HC_TITLES = [["d1", "Forçat du Brasier"], ["d3", "Oracle Sans Zoom"], ["d4", "Œil du Chaos"], ["d5", "Rétine d’Éclair"], ["d6", "Veilleur du Sablier"], ["d7", "Voyant du Brouillard"]];
  const COSMIC_TITLE = "Obédient Créateur de la Matière Cosmique et de CSguessr";
  function titleDialog() {
    const dlg = h("dialog", "credits"); dlg.setAttribute("aria-labelledby", "td-title");
    const f = h("div", "body"), t = h("h2", "", tt("Mon titre")), sel = h("select"), msg = h("p", "msg"), no = h("button", "ghost", tt("Fermer"));
    t.id = "td-title"; sel.ariaLabel = tt("Mon titre"); no.type = "button"; no.onclick = () => dlg.close();
    f.append(t, h("p", "", tt("Le titre s’affiche à côté de ton pseudo dans les classements de CSguessr. Tu en gagnes un en réussissant un défi Hardcore.")), sel, msg, no);
    dlg.append(f); dlg.addEventListener("close", () => dlg.remove());
    document.body.append(dlg); dlg.showModal();
    const rpc = (name, body) => json("/rest/v1/rpc/" + name, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body || {}) });
    (async () => {
      let won = [], eq = null;
      try { won = (await rpc("my_hardcore")) || []; eq = await rpc("my_title"); } catch { msg.textContent = tt("Impossible de charger tes titres pour le moment."); return; }
      if (!won.length) { sel.hidden = true; msg.textContent = tt("Tu n’as encore aucun titre : réussis un défi Hardcore sur CSguessr."); return; }
      const opts = [["auto", tt("Automatique (le plus rare)")], ["none", tt("Aucun titre")]];
      HC_TITLES.filter(([id]) => won.includes(id)).forEach(([id, n]) => opts.push([id, tt(n)]));
      if (HC_TITLES.every(([id]) => won.includes(id))) opts.push(["cosmic", tt(COSMIC_TITLE)]);
      opts.forEach(([v, l]) => { const o = h("option", "", l); o.value = v; sel.append(o); });
      sel.value = eq === null ? "auto" : eq; if (sel.value !== (eq === null ? "auto" : eq)) sel.value = "auto";
      sel.onchange = async () => {
        msg.textContent = "…";
        try { await rpc("equip_title", { p_title: sel.value === "auto" ? null : sel.value }); msg.textContent = tt("C’est enregistré."); }
        catch (e) { msg.textContent = tt("Refusé :") + " " + ((/"message":"([^"]+)/.exec(e.message) || [])[1] || e.message); }
      };
    })();
  }

  // ---------- Pastille d'alertes sur « Marché » : surenchère, enchère gagnée, carte vendue ----------
  // my_market_alerts() liste les événements ; on retient dans ce navigateur ceux que le joueur a déjà vus (en ouvrant le marché).
  const SEEN_KEY = "wm_alerts_seen";
  async function marketAlerts(link, onMarket) {
    const badge = h("span", "alert-dot"); badge.hidden = true; link.append(badge);
    const read = () => { try { return JSON.parse(localStorage.getItem(SEEN_KEY)) || []; } catch { return []; } };
    const refresh = async () => {
      let a; try { a = await json("/rest/v1/rpc/my_market_alerts", { method: "POST", headers: { "Content-Type": "application/json" }, body: "{}" }); } catch { return; }
      if (!a) return;
      const ev = [];
      (a.outbid || []).forEach((x) => ev.push(["outbid:" + x.id + ":" + x.bid, tt("Tu as été surenchéri"), x]));
      (a.won || []).forEach((x) => ev.push(["won:" + x.id, tt("Enchère gagnée"), x]));
      (a.sold || []).forEach((x) => ev.push(["sold:" + x.id, tt("Carte vendue"), x]));
      const keys = ev.map((e) => e[0]);
      if (onMarket) { try { localStorage.setItem(SEEN_KEY, JSON.stringify(keys)); } catch {} badge.hidden = true; return; }
      const seen = read(), fresh = ev.filter((e) => !seen.includes(e[0]));
      badge.hidden = !fresh.length; badge.textContent = fresh.length;
      const names = [...new Set(fresh.map((e) => e[1]))];
      link.title = names.join(" · "); link.setAttribute("aria-label", tt("Marché") + (names.length ? " : " + names.join(", ") : ""));
    };
    refresh();
    if (!onMarket) setInterval(() => { if (!document.hidden) refresh(); }, 60000);
  }

  // ---------- Infos du projet, pied de page et fenêtre « Crédits » ----------
  // Pour modifier un texte, un rôle ou un lien : change la ligne correspondante ci-dessous.
  const INFO = { name: "WikiCS", version: "v1.24", year: 2026 };
  const TEAM = [
    ["Lucas Jégou", "Cofondateur", "https://www.linkedin.com/in/lucas-j%C3%A9gou-27ba2831a/"],
    ["Roman Joly", "Cofondateur", "https://www.linkedin.com/in/roman-joly-0a357444b/"],
    ["Maxime Maygnan", "Cofondateur", "https://www.linkedin.com/in/maxime-maygnan-412047436/"],
    ["Nathanael Delagrange", "Contributeur", "https://www.linkedin.com/in/nathanael-delagrange?utm_source=share_via&utm_content=profile&utm_medium=member_ios"]
  ];
  const TOOLS = [
    ["Claude (Anthropic)", "Écriture du code du jeu", "https://claude.ai"],
    ["Leonardo.Ai", "Graphismes et visuels", "https://leonardo.ai"],
    ["Supabase", "Comptes, base de données et stockage des images", "https://supabase.com"],
    ["GitHub Pages", "Hébergement du site", "https://pages.github.com"],
    ["Google Fonts", "Police Bricolage Grotesque (licence SIL Open Font License)", "https://fonts.google.com/specimen/Bricolage+Grotesque"]
  ];
  const COPYRIGHT = () => tt("© {y} {n} - Créé par Lucas Jégou, Roman Joly et Maxime Maygnan", { y: INFO.year, n: INFO.name });

  const ext = (text, url, cls) => { const a = h("a", cls || "", text); a.href = url; a.target = "_blank"; a.rel = "noopener noreferrer"; return a; };
  let creditsDlg = null;

  function buildCredits() {
    const dlg = h("dialog", "credits"); dlg.setAttribute("aria-labelledby", "credits-title");
    const bar = h("div", "bar"), t = h("div"), title = h("h2", "", tt("Crédits")); title.id = "credits-title";
    t.append(title, h("small", "", INFO.name + " · " + INFO.version + " · " + INFO.year));
    const x = h("button", "ghost", tt("Fermer")); x.type = "button"; x.onclick = () => dlg.close();
    bar.append(t, x);

    const body = h("div", "body");
    body.append(h("p", "", tt("{n} est un jeu de cartes à collectionner sur la vie du campus de CentraleSupélec : salles, assos, cours, lieux… Les jetons se gagnent en jouant à CSguessr.", { n: INFO.name })));

    body.append(h("h3", "", tt("Les fondateurs")));
    TEAM.forEach(([name, role, url]) => {
      const row = h("div", "row"), who = h("div");
      who.append(h("strong", "", name), h("small", "", tt(role)));
      row.append(who, ext("LinkedIn", url, "pill2")); body.append(row);
    });
    body.append(h("p", "", tt("Une question, une idée, une carte à signaler ? Écris-nous sur LinkedIn.")));

    body.append(h("h3", "", tt("Outils et ressources")));
    TOOLS.forEach(([name, what, url]) => {
      const row = h("div", "row"), who = h("div"), strong = h("strong"); strong.append(ext(name, url));
      who.append(strong, h("small", "", tt(what))); row.append(who); body.append(row);
    });

    body.append(h("h3", "", tt("Contenus et données")));
    body.append(h("p", "", tt("Les cartes sont proposées par les joueurs et vérifiées avant d’apparaître dans le jeu. Seuls ton pseudo, tes jetons et ta collection sont enregistrés.")));
    body.append(h("p", "", tt("Les noms, logos et marques cités appartiennent à leurs propriétaires respectifs.")));
    const j = h("p", "", tt("Jeu associé : ")); j.append(ext("CSguessr", "https://lucasjgou.github.io/CSguessr/"));
    body.append(j, h("p", "", tt("Projet réalisé dans le cadre du cours d’anglais GameLab à CentraleSupélec.")), h("p", "", COPYRIGHT()));

    const close = h("button", "", tt("Fermer")); close.type = "button"; close.style.marginTop = ".8rem"; close.onclick = () => dlg.close();
    body.append(close);
    dlg.append(bar, body);
    dlg.addEventListener("click", (e) => { if (e.target === dlg) dlg.close(); });   // clic en dehors = fermer
    return dlg;
  }
  function openCredits() {
    if (!creditsDlg) { creditsDlg = buildCredits(); document.body.append(creditsDlg); }
    creditsDlg.showModal();
  }

  function addFooter() {
    if (document.querySelector(".foot")) return;
    const f = h("footer", "foot"), b = h("button", "linkbtn", tt("Crédits")); b.type = "button"; b.onclick = openCredits;
    f.append(COPYRIGHT() + " · " + INFO.version + " · ", b);
    document.body.append(f);
  }
  // Lien « Aller au contenu » pour la navigation au clavier
  function addSkip() {
    const m = document.querySelector("main");
    if (!m || document.querySelector(".skip")) return;
    m.id = m.id || "main"; m.tabIndex = -1;
    const a = h("a", "skip", tt("Aller au contenu")); a.href = "#" + m.id;
    document.body.prepend(a);
  }
  const chrome = () => { addSkip(); addFooter(); };
  // Changement de langue : le pied de page, le lien d'accès rapide et la fenêtre « Crédits » sont reconstruits
  window.onLang(() => {
    document.querySelectorAll(".foot,.skip").forEach((e) => e.remove());
    if (creditsDlg) { const open = creditsDlg.open; creditsDlg.remove(); creditsDlg = null; if (open) openCredits(); }
    chrome();
  });
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", chrome); else chrome();

  // ---------- Changer de pseudo ----------
  function pseudoDialog(current, done) {
    const dlg = h("dialog", "credits"); dlg.setAttribute("aria-labelledby", "pd-title");
    const f = h("form", "body"), t = h("h2", "", tt("Changer de pseudo")), inp = h("input"), msg = h("p", "msg"), ok = h("button", "", tt("Valider")), no = h("button", "ghost", tt("Annuler"));
    t.id = "pd-title"; inp.value = current; inp.required = true; inp.minLength = 3; inp.maxLength = 16; inp.pattern = "[A-Za-z0-9_]{3,16}"; inp.autocomplete = "off"; inp.ariaLabel = tt("Nouveau pseudo");
    ok.type = "submit"; no.type = "button"; no.onclick = () => dlg.close();
    f.append(t, h("p", "", tt("3 à 16 lettres, chiffres ou _. Ton pseudo est unique et c’est aussi ton identifiant de connexion : un seul changement tous les 30 jours.")), inp, msg, ok, no);
    f.onsubmit = async (e) => {
      e.preventDefault(); ok.disabled = true; msg.textContent = "…";
      try {
        await json("/rest/v1/rpc/change_pseudo", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ p_new: inp.value.trim() }) });
        const j = await auth("token?grant_type=refresh_token", { refresh_token: S.refresh }); keep(j);
        dlg.close(); done();
      } catch (er) { const m = /"message":"([^"]+)/.exec(er.message); msg.textContent = m ? m[1] : er.message; }
      ok.disabled = false;
    };
    dlg.append(f); dlg.addEventListener("close", () => dlg.remove());
    document.body.append(dlg); dlg.showModal(); inp.select();
  }

  // ---------- Barre du haut ----------
  async function header(el) {
    await loadCards();
    el.className = "top"; el.textContent = "";
    const nav = h("nav"); nav.setAttribute("aria-label", tt("Navigation principale"));
    const here = location.pathname.split("/").pop() || "index.html";
    let marketLink = null;
    // Navigation principale : seulement les pages de jeu. Le reste (pseudo, titre, proposer une carte, langue, crédits, quitter) est dans le menu du compte.
    [["index.html", "Booster"], ["collection.html", "Collection"], ["marche.html", "Marché"], ["quetes.html", "Quêtes"], ["https://lucasjgou.github.io/CSguessr/", "CSguessr"]]
      .forEach(([u, t]) => { const a = h("a", t === "CSguessr" ? "play" : "", tt(t)); a.href = u; if (u === here) a.setAttribute("aria-current", "page"); if (u === "marche.html") marketLink = a; nav.append(a); });
    el.append(nav);
    const p = await me().catch(() => null);
    if (p && marketLink) marketAlerts(marketLink, here === "marche.html");
    const who = h("div", "who");
    if (!(S && p)) {   // visiteur : langue + état de connexion
      who.append(window.langSwitch(), h("span", "pill", tt("Non connecté")));
      if (S) { const b = h("button", "ghost", tt("Quitter")); b.type = "button"; b.onclick = () => { save(null); location.reload(); }; who.append(b); }
      el.append(who); return p;
    }
    // Joueur connecté : un seul bouton « pseudo · jetons » qui ouvre le menu du compte
    const wrap = h("div", "acct"), trig = h("button", "pill acct-btn"), menu = h("div", "acct-menu");
    trig.type = "button"; trig.setAttribute("aria-haspopup", "menu"); trig.setAttribute("aria-expanded", "false");
    trig.append(h("span", "", tt("{p} · {n} jetons", { p: p.pseudo, n: p.tokens })), h("span", "caret", "▾"));
    menu.setAttribute("role", "menu"); menu.hidden = true;
    const close = () => { menu.hidden = true; trig.setAttribute("aria-expanded", "false"); };
    const item = (label, fn) => { const b = h("button", "", tt(label)); b.type = "button"; b.setAttribute("role", "menuitem"); b.onclick = () => { close(); fn(); }; menu.append(b); return b; };
    const pseudoBtn = item("Changer de pseudo", () => pseudoDialog(p.pseudo, () => location.reload()));
    item("Mon titre", titleDialog);
    item("Proposer une carte", () => { location.href = "creer.html"; });
    const lang = h("div", "acct-lang"); lang.append(h("span", "", tt("Langue")), window.langSwitch()); menu.append(lang);
    item("Crédits", openCredits);
    const out = item("Quitter", () => { save(null); location.reload(); }); out.classList.add("danger");
    trig.onclick = (e) => { e.stopPropagation(); const open = menu.hidden; menu.hidden = !open; trig.setAttribute("aria-expanded", String(open)); if (open) menu.querySelector("button").focus(); };
    document.addEventListener("click", (e) => { if (!wrap.contains(e.target)) close(); });
    wrap.addEventListener("keydown", (e) => { if (e.key === "Escape") { close(); trig.focus(); } });
    wrap.append(trig, menu); who.append(wrap); el.append(who);
    if (location.hash === "#pseudo") { history.replaceState(null, "", location.pathname); setTimeout(() => pseudoBtn.click(), 0); }
    return p;
  }

  return { t: tt, h, RAR, ORDER, CATS, COST, loadCards, compress, header, authBox, cardEl, owned, open, openFree, user: () => S, openCredits, api, json, login, sound };
})();

// Icônes de quêtes à côté des pseudos
document.head.append(Object.assign(document.createElement("script"), { src: "icons.js" }));
