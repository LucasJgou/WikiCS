-- Quête « Marathon » : seules les parties solo et compétitives comptent (le multijoueur, déclaré par le navigateur, est exclu).
-- Appliqué directement sur la base. La quête « Multijoueur » compte toujours les parties multi (voulu : jeu entre amis).
do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.quest_progress'::regproc);
  n := replace(d, 'select max(n) from (select count(*) n from g group by d) x', 'select max(n) from (select count(*) n from g where mode <> ''multi'' group by d) x');
  if n = d then raise exception 'remplacement impossible : definition inattendue'; end if;
  execute n;
end $$;
