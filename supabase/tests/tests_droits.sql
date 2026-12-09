-- HOUHOU · Tests automatiques des droits (comptes autorisés ET non autorisés)
-- Lancement : ./supabase/tests/lancer_tests_locaux.sh  (base Postgres jetable, sans Internet)
\set ON_ERROR_STOP 1
\set QUIET 1
set client_min_messages = notice;

create schema test;
create table test.resultats (n serial, nom text);
grant usage on schema test to anon, authenticated;
grant insert on test.resultats to anon, authenticated;
grant usage on sequence test.resultats_n_seq to anon, authenticated;
create function test.ok(cond boolean, nom text) returns void language plpgsql as $$
begin
  if cond is distinct from true then raise exception 'ÉCHEC : %', nom; end if;
  insert into test.resultats (nom) values (nom);
  raise notice 'OK  %', nom;
end $$;
grant execute on function test.ok(boolean, text) to anon, authenticated;
-- refus attendu : exécute la requête et vérifie qu'elle échoue avec le message attendu
create function test.refus(requete text, attendu text, nom text) returns void language plpgsql as $$
begin
  begin
    execute requete;
  exception when others then
    if sqlerrm ilike '%' || attendu || '%' then
      insert into test.resultats (nom) values (nom); raise notice 'OK  %', nom; return;
    end if;
    raise exception 'ÉCHEC : % (erreur inattendue : %)', nom, sqlerrm;
  end;
  raise exception 'ÉCHEC : % (aurait dû être refusé)', nom;
end $$;
grant execute on function test.refus(text, text, text) to anon, authenticated;

-- Comptes de test
\set A '\'aaaaaaaa-0000-0000-0000-000000000001\''
\set B '\'bbbbbbbb-0000-0000-0000-000000000002\''
\set C '\'cccccccc-0000-0000-0000-000000000003\''
\set D '\'dddddddd-0000-0000-0000-000000000004\''

-- ===================== VISITEUR SANS COMPTE =====================
set role anon;
select set_config('request.jwt.claim.sub', '', false);
select test.ok((select count(*) from public.categories) = 19, 'visiteur : lit les 19 catégories');
select test.ok((select count(*) from public.event_cards) = 0, 'visiteur : lit la carte publique (vide)');
select test.refus('select * from private.events', 'permission denied', 'visiteur : ne lit PAS les événements privés');
select test.refus('select * from public.group_messages', 'permission denied', 'visiteur : ne lit PAS les messages de groupe');
select test.refus($$select public.create_observation('foule', 48.85, 2.35)$$, 'permission denied', 'visiteur : ne peut PAS publier');
reset role;

-- ===================== UTILISATEUR A =====================
set role authenticated;
select set_config('request.jwt.claim.sub', :A, false);
select test.refus($$select public.create_observation('foule', 48.85, 2.35)$$, 'profil_incomplet', 'A sans profil : publication refusée');
select test.refus($$select public.create_profile('Ado', false, 'v1')$$, 'reserve_aux_adultes', 'mineur déclaré : profil refusé');
select public.create_profile('Hibou A', true, 'cgu-v1');
select test.ok((select pseudo from public.profiles) = 'Hibou A', 'A : lit son profil');
update public.profiles set pseudo = 'Hibou Alpha';
select test.ok((select pseudo from public.profile_cards where user_id = :A) = 'Hibou Alpha', 'A : pseudo public synchronisé');
select test.refus($$update public.profiles set adulte_declare = false$$, 'permission denied', 'A : ne modifie PAS une colonne protégée');
select test.refus('select * from private.scores', 'permission denied', 'A : ne lit PAS les scores (calcul serveur)');
select public.create_observation('foule', 48.858370, 2.294481, 'Beaucoup de monde');
select test.ok((select count(*) from public.event_cards) = 1, 'A : son observation apparaît sur la carte publique');
select test.ok((select lat_p <> 48.858370 from public.event_cards limit 1), 'carte publique : position exacte jamais exposée');
select test.ok(not exists (select 1 from information_schema.columns where table_name = 'event_cards' and column_name in ('auteur','author','user_id')),
  'carte publique : aucune colonne auteur');
select test.refus($$select public.create_observation('agression', 48.85, 2.35)$$, 'categorie_non_autorisee', 'catégorie « crime » refusée hors démo (Apple 1.7)');
select test.refus($$select public.create_observation('sos', 48.85, 2.35)$$, 'utiliser_demande_aide', 'Besoin d''aide jamais sur la carte publique');
select test.refus($$select public.create_observation('foule', 48.85, 2.35, 'voiture AB-123-CD')$$, 'plaque_interdite', 'plaque d''immatriculation refusée');
select public.create_observation('bonplan', 48.86, 2.34, 'Vin chaud à 3 €');
select test.ok((select count(*) from public.event_cards where categorie = 'bonplan') = 0, 'bonne nouvelle : en attente de modération a priori');
select public.add_trusted_contact('Maman', 'famille', '06 00 00 00 00');
select test.ok((select count(*) from public.trusted_contacts) = 1, 'A : voit son contact de confiance');
select test.ok((select position('06 00' in encode(telephone_chiffre, 'escape')) = 0 from public.trusted_contacts), 'téléphone stocké chiffré');
\set QUIET 0
select public.create_group('immeuble', 'Résidence Les Lilas') as code_groupe \gset
\set QUIET 1
select public.send_group_message((select id from public.groups limit 1), 'Tout le monde va bien ?');
reset role;

-- ===================== UTILISATEUR B =====================
set role authenticated;
select set_config('request.jwt.claim.sub', :B, false);
select public.create_profile('Hibou B', true, 'cgu-v1');
select test.ok((select count(*) from public.profiles) = 1, 'B : ne voit que son propre profil');
select test.ok((select count(*) from public.trusted_contacts) = 0, 'B : ne voit PAS les contacts de A');
select test.ok((select count(*) from public.groups) = 0, 'B non membre : ne voit PAS le groupe');
select test.ok((select count(*) from public.group_messages) = 0, 'B non membre : ne lit PAS les messages');
select test.refus($$select public.join_group('ZZZZZZ')$$, 'code_invalide', 'code de groupe faux refusé');
select public.join_group(:'code_groupe');
select test.ok((select count(*) from public.group_messages) = 1, 'B membre : lit les messages du groupe');
select test.refus($$select public.send_group_message((select id from public.groups limit 1), 'Plaque GH 456 JK vue')$$, 'plaque_interdite', 'groupe : plaque refusée');
-- votes
select public.vote_event((select id from public.event_cards where categorie = 'foule'), 'toujours_la');
select public.vote_event((select id from public.event_cards where categorie = 'foule'), 'toujours_la');
select test.ok((select statut from public.event_cards where categorie = 'foule') = 'corrobore', 'confirmation indépendante : statut corroboré');
-- B bloque A → ne voit plus ses messages
insert into public.user_blocks (user_id, bloque) values (:B, :A);
select test.ok((select count(*) from public.group_messages) = 0, 'blocage : B ne voit plus les messages de A');
select test.refus($$select public.mod_retirer_evenement((select id from public.event_cards limit 1), 'test abusif')$$, 'reserve_moderation', 'B : ne peut PAS modérer');
reset role;
select test.ok((select count(*) from private.event_votes) = 1, 'un seul vote actif par personne et par événement');

-- A ne peut pas voter sur son propre événement
set role authenticated;
select set_config('request.jwt.claim.sub', :A, false);
select test.refus($$select public.vote_event((select id from public.event_cards where categorie = 'foule'), 'faux')$$, 'pas_de_vote_sur_son_evenement', 'pas de vote sur son propre événement');
-- doublon : une 2e observation proche est rattachée au même événement
reset role;

-- ===================== MODÉRATEUR C, SANCTIONNÉ D =====================
set role authenticated;
select set_config('request.jwt.claim.sub', :C, false);
select public.create_profile('Modo C', true, 'cgu-v1');
reset role;
insert into moderation.moderators values (:C, 'administrateur');
insert into public.profiles (user_id, pseudo, adulte_declare) values (:D, 'Hibou D', true);
set role authenticated;
select set_config('request.jwt.claim.sub', :C, false);
select public.create_observation('foule', 48.858400, 2.294500);
select test.ok((select observations from public.event_cards where categorie = 'foule') >= 2, 'doublon proche rattaché au même événement');
select test.ok((select count(*) from public.groups) = 0, 'modérateur non membre : ne lit pas le groupe par défaut');
select test.refus($$select public.mod_retirer_evenement((select id from public.event_cards where categorie = 'foule'), '')$$, 'motif_obligatoire', 'modération : motif obligatoire');
select test.refus($$select id from private.events$$, 'permission denied', 'modérateur : pas de lecture directe des événements privés');
reset role;
select id as bp from private.events where categorie = 'bonplan' limit 1 \gset
set role authenticated;
select set_config('request.jwt.claim.sub', :C, false);
select public.mod_publier_evenement(:'bp', 'Bon plan vérifié');
reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', :C, false);
select test.refus('select * from moderation.actions', 'permission denied', 'même un modérateur ne lit pas les tables directement');
select test.ok((select count(*) from public.event_cards where categorie = 'bonplan') = 1, 'bonne nouvelle publiée après modération');
select public.mod_sanctionner(:D::uuid, 1::smallint, 'Fausses alertes répétées');
reset role;

set role anon;
select set_config('request.jwt.claim.sub', '', false);
select test.ok((select count(*) from public.event_cards where categorie = 'bonplan') = 1, 'visiteur : voit la bonne nouvelle publiée');
reset role;

set role authenticated;
select set_config('request.jwt.claim.sub', :D, false);

select test.refus($$select public.create_observation('foule', 48.80, 2.30)$$, 'compte_suspendu', 'compte suspendu : publication refusée');
select test.ok((select count(*) from public.mes_sanctions()) = 1, 'sanctionné : voit sa sanction motivée');
select public.contester_sanction((select id from public.mes_sanctions() limit 1), 'Je conteste : c''était vrai.');
reset role;

-- ===================== LIMITE DE FRÉQUENCE =====================
set role authenticated;
select set_config('request.jwt.claim.sub', :B, false);
do $$ begin
  for i in 1..11 loop perform public.create_observation('bouchon', 48.80 + i * 0.01, 2.30); end loop;
  raise exception 'ÉCHEC : limite non atteinte';
exception when others then
  if sqlerrm like '%limite_atteinte%' then perform test.ok(true, 'limite de fréquence : 11e publication refusée');
  else raise; end if;
end $$;
reset role;

-- ===================== INTERRUPTEUR DE COUPURE + CONSERVATION =====================
set role authenticated;
select set_config('request.jwt.claim.sub', :C, false);
select public.admin_couper('publication', '*', 'Test de coupure d''urgence');
reset role;
set role authenticated;
select set_config('request.jwt.claim.sub', :A, false);
select test.refus($$select public.create_observation('ferme', 48.81, 2.31)$$, 'publication_suspendue', 'interrupteur : publication coupée à distance');
reset role;
update public.group_messages set expire_le = now() - interval '1 minute';
select ops.purger();
select test.ok((select count(*) from public.group_messages) = 0, 'conservation : messages supprimés réellement après 48 h');

\echo
select '=== ' || count(*) || ' TESTS RÉUSSIS, 0 ÉCHEC ===' as resultat from test.resultats;
