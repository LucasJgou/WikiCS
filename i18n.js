// Traductions français / anglais de WikiCS. Même mécanisme que CSguessr : le choix est mémorisé dans le navigateur
// (clé « geoguessr_lang », partagée avec CSguessr car les deux sites sont sur le même domaine github.io).
// Le français sert de clé : pour corriger ou ajouter un texte, modifie la ligne correspondante ci-dessous (« français »: "English").
// Les variables s'écrivent {n}. Les noms et descriptions des cartes viennent de la base et ne sont pas traduits.
(() => {
  const EN = {
    // ----- Barre du haut, pied de page, comptes -----
    "Ouvrir 10 boosters · {n} jetons": "Open 10 boosters · {n} tokens", "Ouvrir 10 boosters offerts": "Open 10 free boosters",
    "Aller à la dernière carte": "Skip to the last card", "Tes {n} boosters": "Your {n} boosters",
    "Seuls certains boosters ont pu être ouverts : {e}": "Only some boosters could be opened: {e}",
    "Booster": "Booster", "Collection": "Collection", "Marché": "Market", "Quêtes": "Quests", "Proposer une carte": "Submit a card",
    "Crédits": "Credits", "Fermer": "Close", "Quitter": "Log out", "Changer de pseudo": "Change username",
    "Navigation principale": "Main navigation", "Aller au contenu": "Skip to content", "Langue": "Language",
    "Non connecté": "Not logged in", "{p} · {n} jetons": "{p} · {n} tokens",
    "Se connecter": "Log in", "Créer le compte": "Create account", "Connecte-toi pour jouer": "Log in to play",
    "Connexion admin": "Admin login", "E-mail admin": "Admin e-mail", "Pseudo": "Username", "Mot de passe": "Password",
    "Pseudo : 3 à 16 lettres, chiffres ou _.": "Username: 3 to 16 letters, digits or _.",
    "Ce pseudo n’est pas autorisé.": "This username is not allowed.", "Ce pseudo est déjà pris.": "This username is already taken.",
    "Pseudo refusé.": "Username refused.",
    "Désactive « Confirm email » dans Supabase (Authentication → Providers → Email).": "Turn off “Confirm email” in Supabase (Authentication → Providers → Email).",
    "{c} · {v} · {y}": "{c} · {v} · {y}",
    "© {y} {n} - Créé par Lucas Jégou, Roman Joly et Maxime Maygnan": "© {y} {n} - Created by Lucas Jégou, Roman Joly and Maxime Maygnan",
    "Nouveau pseudo": "New username", "Valider": "Confirm", "Annuler": "Cancel",
    "3 à 16 lettres, chiffres ou _. Ton pseudo est unique et c’est aussi ton identifiant de connexion : un seul changement tous les 30 jours.":
      "3 to 16 letters, digits or _. Your username is unique and is also your login: you can change it once every 30 days.",

    // ----- Crédits -----
    "Ce compte est suspendu.": "This account is suspended.",
    "Mon titre": "My title", "Le titre s’affiche à côté de ton pseudo dans les classements de CSguessr. Tu en gagnes un en réussissant un défi Hardcore.": "Your title is shown next to your username in the CSguessr rankings. You earn one by completing a Hardcore challenge.",
    "Impossible de charger tes titres pour le moment.": "Couldn’t load your titles right now.", "Tu n’as encore aucun titre : réussis un défi Hardcore sur CSguessr.": "You have no title yet: complete a Hardcore challenge on CSguessr.",
    "Automatique (le plus rare)": "Automatic (the rarest)", "Aucun titre": "No title", "C’est enregistré.": "Saved.", "Refusé :": "Refused:",
    "Forçat du Brasier": "Brazier Convict", "Oracle Sans Zoom": "Zoomless Oracle", "Œil du Chaos": "Eye of Chaos", "Rétine d’Éclair": "Lightning Retina", "Veilleur du Sablier": "Hourglass Watcher", "Voyant du Brouillard": "Seer of the Fog",
    "Obédient Créateur de la Matière Cosmique et de CSguessr": "Obedient Creator of Cosmic Matter and of CSguessr",
    "Nouvelles : {n}": "New: {n}", "Doublons : {n}": "Duplicates: {n}", "Meilleure carte : ": "Best card: ",
    "Tu as été surenchéri": "You've been outbid", "Enchère gagnée": "Auction won", "Carte vendue": "Card sold",
    "Cofondateur": "Co-founder", "Contributeur": "Contributor",
    "Écriture du code du jeu": "Wrote the game code", "Graphismes et visuels": "Graphics and visuals",
    "Comptes, base de données et stockage des images": "Accounts, database and image storage", "Hébergement du site": "Website hosting",
    "Police Bricolage Grotesque (licence SIL Open Font License)": "Bricolage Grotesque font (SIL Open Font License)",
    "{n} est un jeu de cartes à collectionner sur la vie du campus de CentraleSupélec : salles, assos, cours, lieux… Les jetons se gagnent en jouant à CSguessr.":
      "{n} is a collectible card game about life on the CentraleSupélec campus: rooms, clubs, courses, places… Tokens are earned by playing CSguessr.",
    "Les fondateurs": "The founders", "Une question, une idée, une carte à signaler ? Écris-nous sur LinkedIn.": "A question, an idea, a card to report? Write to us on LinkedIn.",
    "Outils et ressources": "Tools and resources", "Contenus et données": "Content and data",
    "Les cartes sont proposées par les joueurs et vérifiées avant d’apparaître dans le jeu. Seuls ton pseudo, tes jetons et ta collection sont enregistrés.":
      "Cards are submitted by players and checked before they appear in the game. Only your username, your tokens and your collection are stored.",
    "Les noms, logos et marques cités appartiennent à leurs propriétaires respectifs.": "The names, logos and brands mentioned belong to their respective owners.",
    "Jeu associé : ": "Companion game: ",
    "Projet réalisé dans le cadre du cours d’anglais GameLab à CentraleSupélec.": "Project developed as part of the GameLab English course at CentraleSupélec.",

    // ----- Raretés et catégories -----
    "Commune": "Common", "Peu commune": "Uncommon", "Rare": "Rare", "Épique": "Epic", "Légendaire": "Legendary", "Secrète": "Secret",
    "Lieu": "Place", "Salle": "Room", "Asso": "Club", "Événement": "Event", "Tradition": "Tradition", "Cours": "Course", "Personne": "Person", "Autre": "Other",
    "Carte": "Card", "Nouvelle": "New",

    // ----- Booster (index) -----
    "Gagne des jetons en jouant à CSguessr, puis ouvre des boosters pour collectionner les cartes du campus.":
      "Earn tokens by playing CSguessr, then open boosters to collect the campus cards.",
    "Gagne des jetons sur CSguessr, ouvre des boosters et collectionne les cartes du campus de CentraleSupélec.":
      "Earn tokens on CSguessr, open boosters and collect the cards of the CentraleSupélec campus.",
    "Suivant": "Next", "Ouvrir un autre booster": "Open another booster",
    "Ce compte n’a pas de profil de joueur (compte admin ?). Clique sur Quitter, puis crée un compte avec un pseudo.":
      "This account has no player profile (admin account?). Click Log out, then create an account with a username.",
    "Booster offert · {n} en réserve": "Free booster · {n} in stock", "Booster · {n} jetons": "Booster · {n} tokens",
    "Aucune carte n’a encore été validée. Reviens bientôt !": "No card has been approved yet. Come back soon!",
    "Booster offert ! Tu as {n} jetons.": "Free booster! You have {n} tokens.",
    "Il te manque {n} jetons : gagne-en en jouant à CSguessr.": "You are {n} tokens short: earn some by playing CSguessr.",
    "Tu as {n} jetons.": "You have {n} tokens.",
    "✨ Carte secrète ! ✨": "✨ Secret card! ✨", "⭐ Carte légendaire ! ⭐ ({i} / {n})": "⭐ Legendary card! ⭐ ({i} / {n})",
    "Ton booster": "Your booster",
    "Pas assez de jetons : gagne-en en jouant à CSguessr.": "Not enough tokens: earn some by playing CSguessr.",
    "Erreur : {e}": "Error: {e}",
    "Révélation d’une grande carte": "Reveal of a big card", "Catégorie": "Category", "Rareté": "Rarity", "Introuvable": "Unfindable",
    "Carte secrète": "Secret card", "Continuer": "Continue", "Passer": "Skip",

    // ----- Collection -----
    "Ma collection": "My collection", "Rechercher une carte": "Search for a card", "Nom de la carte…": "Card name…", "Toutes": "All",
    "Aucune carte de ta collection ne correspond à « {q} ».": "No card in your collection matches “{q}”.",
    "Aucune carte de cette rareté pour l’instant.": "No card of this rarity yet.",
    "Tu n’as encore aucune carte. Ouvre un booster pour commencer ta collection !": "You don’t have any card yet. Open a booster to start your collection!",
    "{n} cartes sur {t} découvertes.": "{n} of {t} cards discovered.", "{n} carte sur {t} découverte.": "{n} of {t} cards discovered.",

    // ----- Marché -----
    "Salle des marchés – WikiCS": "Trading floor – WikiCS", "Salle des marchés": "Trading floor",
    "Enchéris sur les cartes du bot et des autres joueurs. Les jetons misés sont réservés, puis rendus si quelqu’un surenchérit.":
      "Bid on cards from the bot and from other players. Tokens you bid are reserved, then returned if someone outbids you.",
    "Vendre un doublon": "Sell a duplicate", "Clique sur le doublon à vendre": "Click the duplicate you want to sell",
    "Prix de départ (jetons)": "Starting price (tokens)", "Pas d’enchère minimum": "Minimum bid step", "Durée (heures, de 1 à 72)": "Duration (hours, 1 to 72)",
    "Anti-sniping (+30 s en fin d’enchère)": "Anti-sniping (+30 s at the end of the auction)", "Mettre aux enchères": "Put up for auction",
    "Enchères en cours": "Ongoing auctions", "Mes enchères terminées (7 jours)": "My finished auctions (7 days)",
    "Clôture en cours…": "Closing…", "Fin dans {t}": "Ends in {t}", "{d} j {h} h": "{d} d {h} h", "{h} h {m} min": "{h} h {m} min", "{m} min {s} s": "{m} min {s} s",
    "🔍 Voir dans ma collection": "🔍 See in my collection",
    "Déjà dans ta collection (×{n})": "Already in your collection (×{n})", "✨ Nouvelle dans ta collection !": "✨ New in your collection!",
    "Vendeur : ": "Seller: ", "Bot du marché": "Market bot", "Départ : {n} jetons": "Start: {n} tokens",
    "Enchère : {n} jetons ({w})": "Bid: {n} tokens ({w})", "tu mènes": "you lead",
    "Invendue : carte rendue.": "Unsold: card returned.", "Remportée !": "Won!", "Vendue.": "Sold.",
    "Pas minimum : {n}": "Minimum step: {n}", " · anti-sniping": " · anti-sniping",
    "Confirmer ? Tes jetons te sont rendus": "Confirm? Your tokens are returned", "Annuler ma mise": "Cancel my bid",
    "Mise annulée : tes jetons te sont rendus.": "Bid cancelled: your tokens are returned.",
    "Enchérir": "Bid", "Ta mise pour {c}": "Your bid for {c}", "Mise enregistrée.": "Bid placed.",
    "Aucune enchère pour le moment.": "No auction at the moment.", "Taxe prélevée sur la vente : {n} %.": "Fee taken on the sale: {n} %.",
    "Marché indisponible : {e}": "Market unavailable: {e}", "{c}, {r}, {n} en trop": "{c}, {r}, {n} spare",
    "Aucun doublon disponible.": "No duplicate available.", "Refusé : {e}": "Refused: {e}",
    "Choisis d’abord une carte.": "Pick a card first.", "Carte mise aux enchères.": "Card put up for auction.",
    "✓ Choisie": "✓ Chosen",

    // ----- Quêtes -----
    "Quêtes – WikiCS": "Quests – WikiCS", "Quêtes et icônes": "Quests and icons", "Mes icônes": "My icons",
    "Tout le monde commence avec l’icône par défaut. Chaque quête a trois paliers : les deux premiers rapportent des jetons, le dernier débloque une icône, d’autant plus rare et brillante que la quête est difficile (Bronze, Argent, Or, puis Légendaire). Clique sur une icône obtenue pour l’afficher à côté de ton pseudo.":
      "Everyone starts with the default icon. Each quest has three tiers: the first two give tokens, the last unlocks an icon, rarer and shinier the harder the quest (Bronze, Silver, Gold, then Legendary). Click an icon you own to show it next to your username.",
    "Bronze": "Bronze", "Argent": "Silver", "Or": "Gold", "Icône par défaut": "Default icon", "{t} (verrouillée)": "{t} (locked)",
    // paliers : nouvelles descriptions
    "Terminer des parties multijoueur": "Finish multiplayer games", "Terminer plusieurs parties dans la même journée": "Finish several games in the same day", "Jouer plusieurs jours de suite": "Play several days in a row", "Enchaîner des parties (solo ou compétitif) à plus de 23 000 points": "Chain games (solo or competitive) above 23,000 points", "Faire plus de 24 000 points sur des parties solo ou compétitives": "Score more than 24,000 points in solo or competitive games", "Finir 1er du classement compétitif de plusieurs semaines": "Finish 1st in the competitive leaderboard over several weeks", "Communes": "Commons", "Posséder des cartes Communes différentes": "Own different Common cards", "Peu communes": "Uncommons", "Posséder des cartes Peu communes différentes": "Own different Uncommon cards", "Rares": "Rares", "Posséder des cartes Rares différentes": "Own different Rare cards", "Épiques": "Epics", "Posséder des cartes Épiques différentes": "Own different Epic cards", "Légendaires": "Legendaries", "Posséder des cartes Légendaires différentes": "Own different Legendary cards", "Secrètes": "Secrets", "Posséder des cartes Secrètes": "Own Secret cards",
    "{d} · {n} jetons": "{d} · {n} tokens", "✓ Obtenue": "✓ Obtained", "Réclamer": "Claim",
    "{n} jetons": "{n} tokens", "l’icône": "the icon", "Palier {n} : {x} → {r}": "Tier {n}: {x} → {r}",
    "Réclamer le palier {n}": "Claim tier {n}", "Réclamer l’icône": "Claim the icon",
    "Quêtes indisponibles : {e}": "Quests unavailable: {e}",
    "Collectionneur": "Collector", "Posséder une carte de chaque rareté, de Commune à Légendaire": "Own one card of each rarity, from Common to Legendary",
    "Champion": "Champion", "Finir 1er du classement compétitif d’une semaine": "Finish 1st in a week’s competitive leaderboard",
    "500 Communes": "500 Commons", "Posséder 500 cartes Communes différentes": "Own 500 different Common cards",
    "10 Épiques": "10 Epics", "Posséder 10 cartes Épiques différentes": "Own 10 different Epic cards",
    "2 Légendaires": "2 Legendaries", "Posséder 2 cartes Légendaires différentes": "Own 2 different Legendary cards",
    "55 Peu communes": "55 Uncommons", "Posséder 55 cartes Peu communes différentes": "Own 55 different Uncommon cards",
    "60 Rares": "60 Rares", "Posséder 60 cartes Rares différentes": "Own 60 different Rare cards",
    "Toutes les Secrètes": "All the Secrets", "Posséder toutes les cartes Secrètes": "Own all the Secret cards",
    "Œil de lynx": "Eagle eye", "Plus de 24 000 points sur une partie solo ou compétitive": "More than 24,000 points in a solo or competitive game",
    "Marathon": "Marathon", "Terminer 10 parties dans la même journée": "Finish 10 games in the same day",
    "Esprit d’équipe": "Team spirit", "Terminer une partie multijoueur": "Finish a multiplayer game",
    "Série de feu": "Hot streak", "5 parties d’affilée (solo ou compétitif) à plus de 23 000 points": "5 games in a row (solo or competitive) above 23,000 points",
    "Assidu": "Dedicated", "Jouer 7 jours de suite": "Play 7 days in a row",

    // ----- Proposer une carte -----
    "Proposer une carte – WikiCS": "Submit a card – WikiCS",
    "Crée une carte du campus : un lieu, une salle, une asso… Elle sera vérifiée avant d’apparaître dans les boosters, et sa rareté pourra être ajustée.":
      "Create a campus card: a place, a room, a club… It will be checked before appearing in boosters, and its rarity may be adjusted.",
    "⚠️ Ta sécurité d’abord : ne te mets jamais en danger pour prendre une photo. Pas de toit, de rebord, de chantier ni de zone interdite, pas de photo au milieu de la route ou en roulant. Aucune photo ne vaut un risque.":
      "⚠️ Safety first: never put yourself in danger to take a photo. No roofs, ledges, building sites or restricted areas, no photos in the middle of the road or while moving. No photo is worth a risk.",
    "Nom": "Name", "Description": "Description", "Catégorie": "Category", "Rareté proposée": "Proposed rarity", "Photo": "Photo", "Envoyer la carte": "Send the card",
    "Nom de la carte": "Card name", "Description de la carte": "Card description",
    "Format d’image non lu. Essaie une photo JPEG ou PNG.": "Image format not readable. Try a JPEG or PNG photo.",
    "Choisis une photo.": "Choose a photo.", "Envoi en cours…": "Sending…",
    "envoi de l’image refusé ({n})": "image upload refused ({n})", "enregistrement de la carte refusé ({n})": "card saving refused ({n})",
    "Carte envoyée, merci ! Elle apparaîtra après validation.": "Card sent, thank you! It will appear once approved.", "Échec : {e}": "Failed: {e}"
  };

  const KEY = "geoguessr_lang";
  let lang = null;
  try { lang = localStorage.getItem(KEY); } catch {}
  if (lang !== "fr" && lang !== "en") lang = String(navigator.language || "fr").toLowerCase().startsWith("fr") ? "fr" : "en";

  const REV = {}; Object.entries(EN).forEach(([fr, en]) => { REV[en] = fr; });
  const fill = (s, v) => (v ? s.replace(/\{(\w+)\}/g, (m, k) => (k in v ? v[k] : m)) : s);
  window.getLang = () => lang;
  window.t = (fr, vars) => fill(lang === "en" && EN[fr] !== undefined ? EN[fr] : fr, vars);
  const handlers = [];
  window.onLang = (fn) => { handlers.push(fn); };

  const css = document.createElement("style");
  css.textContent = `
    .langsw{display:inline-flex;gap:2px;padding:3px;border-radius:999px;background:rgba(16,37,45,.85);border:1px solid rgba(245,246,242,.25)}
    .langsw button{min-height:0;border:0;background:transparent;color:#f5f6f2;font:700 .8rem "Bricolage Grotesque",system-ui,-apple-system,"Segoe UI",sans-serif;padding:.3rem .6rem;border-radius:999px;cursor:pointer}
    .langsw button[aria-pressed=true]{background:#f0b429;color:#10252d}
    .langsw button:focus-visible{outline:3px solid #f0b429;outline-offset:2px}
    html[lang=en] #pick input:checked+.wc::after{content:"✓ Chosen"}`;
  document.head.appendChild(css);

  // Traduit les textes fixes des pages (HTML écrit en français) dans les deux sens ; les cartes ne sont jamais touchées.
  const SKIP = ".wc,.who,.pill,script,style,textarea,.langsw";
  function walk(root) {
    const tw = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
    const nodes = []; for (let n = tw.nextNode(); n; n = tw.nextNode()) nodes.push(n);
    nodes.forEach((n) => {
      if (n.parentElement && n.parentElement.closest(SKIP)) return;
      const raw = n.nodeValue, s = raw.trim(); if (!s) return;
      const to = lang === "en" ? EN[s] : REV[s];
      if (to !== undefined) n.nodeValue = raw.replace(s, to);
    });
    root.querySelectorAll("[placeholder],[aria-label],[title]").forEach((el) => {
      if (el.closest(SKIP)) return;
      ["placeholder", "aria-label", "title"].forEach((a) => {
        const v = el.getAttribute(a); if (!v) return;
        const to = lang === "en" ? EN[v] : REV[v]; if (to !== undefined) el.setAttribute(a, to);
      });
    });
  }
  function applyStatic() {
    document.documentElement.lang = lang;
    const to = (v) => (lang === "en" ? EN[v] : REV[v]);
    const ti = to(document.title); if (ti !== undefined) document.title = ti;
    const md = document.querySelector('meta[name="description"]');
    if (md) { const d = to(md.content); if (d !== undefined) md.content = d; }
    if (document.body) walk(document.body);
    document.querySelectorAll(".langsw button").forEach((b) => b.setAttribute("aria-pressed", String(b.dataset.lang === lang)));
  }
  window.applyLang = applyStatic;

  function setLang(l) {
    if (l === lang) return;
    lang = l;
    try { localStorage.setItem(KEY, l); } catch {}
    applyStatic();
    handlers.forEach((fn) => { try { fn(); } catch (e) { /* une page ne doit pas bloquer les autres */ } });
    document.dispatchEvent(new CustomEvent("langchange"));
  }
  // Sélecteur FR | EN (même apparence que CSguessr), à placer où l'on veut
  window.langSwitch = () => {
    const c = document.createElement("div");
    c.className = "langsw"; c.setAttribute("role", "group"); c.setAttribute("aria-label", window.t("Langue"));
    [["fr", "FR", "Français"], ["en", "EN", "English"]].forEach(([code, label, name]) => {
      const b = document.createElement("button");
      b.type = "button"; b.textContent = label; b.title = name; b.lang = code; b.dataset.lang = code; b.setAttribute("aria-pressed", String(code === lang));
      b.addEventListener("click", () => setLang(code));
      c.appendChild(b);
    });
    return c;
  };

  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", applyStatic); else applyStatic();
})();
