-- À exécuter après marche.sql. pg_cron travaille en UTC.
create extension if not exists pg_cron;
select cron.schedule('marche-cloture', '* * * * *', 'select public.settle_auctions()');
-- Vérifié chaque heure : publie au premier passage de la semaine (lundi, heure de Paris), puis ne fait rien.
select cron.schedule('marche-bot', '5 * * * *', 'select public.publish_weekly_bot()');
