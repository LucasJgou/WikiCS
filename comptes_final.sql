-- À exécuter UNE FOIS, après la mise en ligne du nouveau CSguessr : les invités ne peuvent plus enregistrer de score.
drop policy "ajout de score" on public.scores;
drop policy "ajout de score competitif" on public.scores_comp;
revoke insert, update, delete on public.scores, public.scores_comp from anon, authenticated;
-- Rattache les scores envoyés par l'ancien site entre-temps (comptes qui n'ont pas changé de pseudo)
update public.scores s set user_id = p.id from public.profiles p
  where s.user_id is null and p.pseudo_changed_at is null and lower(p.pseudo) = lower(btrim(s.pseudo))
    and s.created_at > (select min(created_at) from auth.users where id = p.id);
update public.scores_comp s set user_id = p.id from public.profiles p
  where s.user_id is null and p.pseudo_changed_at is null and lower(p.pseudo) = lower(btrim(s.pseudo))
    and s.created_at > (select min(created_at) from auth.users where id = p.id);
select public.prune_scores();
