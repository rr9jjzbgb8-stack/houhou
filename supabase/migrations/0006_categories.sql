-- HOUHOU · 0006 · Configuration des catégories (GÉNÉRÉ depuis packages/categories/categories.json)
-- Ce n'est PAS une donnée de démonstration : c'est la configuration. Les catégories "demo_seulement"
-- sont refusées par create_observation() hors de l'environnement 'demo' (Apple 1.7).
insert into public.categories (code, libelle, groupe, duree_min, precision_m, publication, photo, notif) values
  ('marche', 'Attention où tu marches', 'rue', 1440, 20, 'libre', true, 2),
  ('vol', 'Gare au sac', 'rue', 120, 300, 'demo_seulement', false, 2),
  ('rixe', 'Ça chauffe', 'rue', 90, 300, 'demo_seulement', false, 2),
  ('petards', 'Ça pétarade', 'rue', 60, 150, 'libre', false, 1),
  ('foule', 'Sardines', 'rue', 60, 100, 'libre', true, 1),
  ('danger', 'Ça sent le roussi', 'rue', 120, 150, 'moderation_a_priori', false, 2),
  ('autre', 'Inhabituel', 'rue', 120, 150, 'moderation_a_priori', false, 1),
  ('bouchon', 'Ça bouchonne', 'route', 60, 100, 'libre', false, 1),
  ('accident', 'Accident', 'route', 180, 150, 'libre', false, 2),
  ('ferme', 'Cul-de-sac', 'route', 480, 50, 'libre', true, 1),
  ('bonplan', 'Bon plan', 'bonnes', 480, 50, 'moderation_a_priori', true, 1),
  ('fete', 'Ça fait la fête', 'bonnes', 360, 50, 'moderation_a_priori', true, 1),
  ('soleil', 'Coin sympa', 'bonnes', 240, 50, 'moderation_a_priori', true, 1),
  ('retrouve', 'Retrouvé !', 'bonnes', 1440, 150, 'moderation_a_priori', true, 1),
  ('ouvert', 'Ouvert tard', 'bonnes', 480, 50, 'moderation_a_priori', false, 1),
  ('sos', 'Besoin d''aide', 'aide', 120, null, 'destinataires_seulement', false, 3),
  ('agression', 'Agression', 'grave', 120, 300, 'demo_seulement', false, 3),
  ('couteau', 'Couteau', 'grave', 120, 300, 'demo_seulement', false, 3),
  ('tir', 'Tirs', 'grave', 120, 300, 'demo_seulement', false, 3)
on conflict (code) do update set libelle = excluded.libelle, groupe = excluded.groupe, duree_min = excluded.duree_min,
  precision_m = excluded.precision_m, publication = excluded.publication, photo = excluded.photo, notif = excluded.notif;
