-- Quête Champion : un seul palier (1 semaine à la 1re place = 40 jetons + l'icône).
-- Les paliers 2 et 3 sont supprimés ; les joueurs qui les avaient réclamés gardent leurs jetons et leur icône.
delete from public.quest_tiers where quest_id = 'champion' and tier > 1;
