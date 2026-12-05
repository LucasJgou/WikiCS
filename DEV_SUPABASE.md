# Branche de développement (ne pas fusionner config.js dans la production)

- `config.js` pointe vers le projet Supabase `csguessr-wikics-dev`, avec des données fictives.
- `dev-sql/` : schéma installé. `02_wikics.sql` est reconstruit à partir du code (5 cartes par booster, probabilités choisies).
- Le compte admin de développement est `admin@example.com`.
- Ne pas exécuter ces scripts tels quels sur la base de production.
