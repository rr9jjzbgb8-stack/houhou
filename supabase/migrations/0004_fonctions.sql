-- HOUHOU · 0004 · Fonctions serveur (seule porte d'entrée pour les écritures sensibles)
-- Chaque fonction : authentification, droits, validation, coupures, limite de fréquence, doublons, verrous.
-- NOTE limite de fréquence : un compteur incrémenté puis suivi d'une ERREUR est annulé avec la transaction.
-- Là où l'abus passe par des échecs (codes d'invitation devinés), la fonction NE lève PAS d'erreur :
-- elle renvoie un résultat vide, pour que le compteur soit bien conservé (testé).

create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;

-- ---------- Limite de fréquence ----------
create or replace function private.limiter(p_action text, max_par_heure integer) returns boolean
language plpgsql security definer set search_path = '' as $$
declare n integer;
begin
  insert into ops.rate_limits (user_id, action, fenetre, compte)
  values (auth.uid(), p_action, date_trunc('hour', now()), 1)
  on conflict (user_id, action, fenetre) do update set compte = ops.rate_limits.compte + 1
  returning compte into n;
  return n <= max_par_heure;
end $$;
create or replace function private.limiter_ou_erreur(p_action text, max_par_heure integer) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not private.limiter(p_action, max_par_heure) then
    raise exception 'limite_atteinte' using hint = 'Trop d''actions en peu de temps, réessaie plus tard.';
  end if;
end $$;

create or replace function private.exiger_compte() returns uuid
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'connexion_requise'; end if;
  if not exists (select 1 from public.profiles where user_id = auth.uid() and adulte_declare) then
    raise exception 'profil_incomplet' using hint = 'Pilote réservé aux adultes : profil et CGU requis.';
  end if;
  if exists (select 1 from private.deletion_requests where user_id = auth.uid()) then
    raise exception 'compte_en_suppression';
  end if;
  return auth.uid();
end $$;

-- ---------- Coupures (appliquées par le SERVEUR, quelle que soit l'appli) ----------
-- fonctions : publication · categorie:<code> · medias · messages_groupes · notifications · demandes_aide
create or replace function private.coupe(p_fonction text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from ops.feature_flags where fonction = p_fonction and zone = '*' and not actif)
$$;
create or replace function private.zone_coupee(p_lat double precision, p_lng double precision) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from ops.zones_coupees z where z.actif
                 and p_lat between z.lat_min and z.lat_max and p_lng between z.lng_min and z.lng_max)
$$;

-- ---------- Profil ----------
create or replace function public.create_profile(p_pseudo text, p_adulte boolean, p_version_cgu text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'connexion_requise'; end if;
  if not p_adulte then raise exception 'reserve_aux_adultes'; end if;
  insert into public.profiles (user_id, pseudo, adulte_declare) values (auth.uid(), p_pseudo, true);
  insert into public.profile_cards (user_id, pseudo) values (auth.uid(), p_pseudo);
  insert into private.scores (user_id) values (auth.uid());
  insert into public.consent_records (user_id, type, version) values
    (auth.uid(), 'cgu', p_version_cgu), (auth.uid(), 'regles_communaute', p_version_cgu);
end $$;

create or replace function private.sync_carte_profil() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.profile_cards set pseudo = new.pseudo where user_id = new.user_id;
  return new;
end $$;
create trigger profil_vers_carte after update of pseudo on public.profiles
  for each row execute function private.sync_carte_profil();

-- ---------- Doublons (version sans PostGIS ; remplacée par une requête spatiale indexée en 0007) ----------
create or replace function private.trouver_doublon(p_cat text, p_lat double precision, p_lng double precision,
  p_rayon integer, out ev uuid, out dist double precision)
language sql stable security definer set search_path = '' as $$
  select e.id, private.distance_m(e.lat, e.lng, p_lat, p_lng)
  from private.events e
  where e.categorie = p_cat and e.expire_le > now() and e.statut in ('nouveau','corrobore','conteste')
    and e.lat between p_lat - p_rayon / 111320.0 and p_lat + p_rayon / 111320.0
    and private.distance_m(e.lat, e.lng, p_lat, p_lng) < p_rayon
  order by 2 limit 1
$$;

-- ---------- Statut : contributeurs INDÉPENDANTS (une personne = une voix, qu'elle observe ou vote) ----------
-- À appeler uniquement avec l'événement VERROUILLÉ (select … for update) par l'appelant.
create or replace function private.recalculer(ev uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare cur text; auteur_ev uuid; pour integer; faux integer; fini integer; s text;
begin
  select statut, auteur into cur, auteur_ev from private.events where id = ev;
  if cur not in ('nouveau','corrobore','conteste') then return; end if;     -- états terminaux/protégés
  -- « pour » = personnes distinctes ayant observé OU voté « toujours là », sauf celles qui ont voté faux/terminé
  with personnes as (
    select observateur as u from private.event_observations where event_id = ev and observateur is not null
    union
    select user_id from private.event_votes where event_id = ev and vote = 'toujours_la'
  )
  select count(*) into pour from personnes p
  where not exists (select 1 from private.event_votes v where v.event_id = ev and v.user_id = p.u and v.vote <> 'toujours_la');
  select count(*) filter (where vote = 'faux'), count(*) filter (where vote = 'termine')
    into faux, fini from private.event_votes where event_id = ev;
  s := case
         when fini >= 2 and fini > pour then 'termine'
         when faux >= 3 and faux >= pour + 2 then 'conteste'      -- contesté, jamais supprimé automatiquement
         when pour >= 2 then 'corrobore'
         else 'nouveau' end;
  update private.events set statut = s, fin = case when s = 'termine' then now() else fin end where id = ev;
  update public.event_cards set statut = s, observations = least(pour, 32000) where id = ev;
end $$;

-- ---------- Observations / événements ----------
create or replace function public.create_observation(p_categorie text, p_lat double precision,
  p_lng double precision, p_note text default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  u uuid := private.exiger_compte();
  c public.categories;
  d record; ev uuid; obs uuid; pos record;
begin
  select * into c from public.categories where code = p_categorie;
  if c.code is null then raise exception 'categorie_inconnue'; end if;
  if c.publication = 'desactivee' or private.coupe('categorie:' || p_categorie) then raise exception 'categorie_desactivee'; end if;
  if c.publication = 'demo_seulement' and private.environnement() <> 'demo' then
    raise exception 'categorie_non_autorisee' using hint = 'Catégorie réservée à la démonstration interne.';
  end if;
  if c.publication = 'destinataires_seulement' then
    raise exception 'utiliser_demande_aide' using hint = 'Besoin d''aide ne va jamais sur la carte publique.';
  end if;
  if private.coupe('publication') then raise exception 'publication_suspendue'; end if;
  if private.zone_coupee(p_lat, p_lng) then raise exception 'zone_suspendue'; end if;
  if private.sanction_active(u) >= 1 then raise exception 'compte_suspendu'; end if;
  if p_note is not null and p_note ~* '\m[A-Z]{2}[- ]?[0-9]{3}[- ]?[A-Z]{2}\M' then raise exception 'plaque_interdite'; end if;
  perform private.limiter_ou_erreur('observation', 10);

  -- Sérialisation par catégorie : deux signalements simultanés ne créent jamais deux événements jumeaux
  perform pg_advisory_xact_lock(hashtext('observation:' || p_categorie));   -- simple et sûr pour le pilote
  select * into d from private.trouver_doublon(p_categorie, p_lat, p_lng, c.rayon_doublon_m);

  if d.ev is null then
    insert into private.events (categorie, lat, lng, auteur, expire_le, note, statut)
    values (p_categorie, p_lat, p_lng, u, now() + make_interval(mins => c.duree_min), p_note,
            case when c.publication = 'moderation_a_priori' then 'en_attente' else 'nouveau' end)
    returning id into ev;
    insert into private.event_observations (event_id, observateur, lat, lng, note) values (ev, u, p_lat, p_lng, p_note);
    if c.publication <> 'moderation_a_priori' then
      select * into pos from private.degrader(p_lat, p_lng, c.precision_m);
      insert into public.event_cards (id, categorie, lat_p, lng_p, statut, debut, expire_le)
      select id, categorie, pos.lat_p, pos.lng_p, statut, debut, expire_le from private.events where id = ev;
    end if;
    insert into ops.stats_quotidiennes (jour, categorie, evenements) values (current_date, p_categorie, 1)
      on conflict (jour, categorie) do update set evenements = ops.stats_quotidiennes.evenements + 1;
  else
    ev := d.ev;
    perform 1 from private.events where id = ev for update;              -- verrou de l'événement
    insert into private.event_observations (event_id, observateur, lat, lng, note)
    values (ev, u, p_lat, p_lng, p_note) returning id into obs;
    insert into private.event_duplicates (event_id, observation_id, distance_m) values (ev, obs, d.dist::int);
    perform private.recalculer(ev);
  end if;
  return ev;
end $$;

create or replace function public.vote_event(p_event uuid, p_vote text) returns void
language plpgsql security definer set search_path = '' as $$
declare u uuid := private.exiger_compte(); e record;
begin
  if p_vote not in ('toujours_la','termine','faux') then raise exception 'vote_invalide'; end if;
  if private.sanction_active(u) >= 1 then raise exception 'compte_suspendu'; end if;
  -- verrou : tous les votes d'un même événement passent l'un après l'autre
  select id, auteur, statut, expire_le into e from private.events where id = p_event for update;
  if not found then raise exception 'evenement_introuvable'; end if;
  if e.statut not in ('nouveau','corrobore','conteste') or e.expire_le <= now() then
    raise exception 'evenement_clos' using hint = 'Cet événement est terminé, expiré ou retiré.';
  end if;
  if e.auteur = u then raise exception 'pas_de_vote_sur_son_evenement'; end if;
  perform private.limiter_ou_erreur('vote', 60);
  insert into private.event_votes (event_id, user_id, vote) values (p_event, u, p_vote)
  on conflict (event_id, user_id) do update set vote = excluded.vote, cree_le = now();
  perform private.recalculer(p_event);
end $$;

-- ---------- Signalement ----------
create or replace function public.report_content(p_type text, p_cible uuid, p_motif text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'connexion_requise'; end if;
  perform private.limiter_ou_erreur('signalement', 20);
  insert into moderation.reports (cible_type, cible_id, auteur, motif) values (p_type, p_cible, auth.uid(), p_motif);
end $$;

-- ---------- Groupes privés ----------
create or replace function private.nouveau_code() returns text
language sql volatile security definer set search_path = '' as $$
  -- 10 caractères parmi 31 (sans 0/O/1/I/L) ≈ 49 bits ; tirage cryptographique
  select string_agg(substr('ABCDEFGHJKMNPQRSTUVWXYZ23456789', (get_byte(b, i) % 31) + 1, 1), '')
  from (select extensions.gen_random_bytes(10) as b) x, generate_series(0, 9) i
$$;
create or replace function private.hacher(code text) returns text
language sql immutable as $$ select encode(sha256(convert_to(upper(regexp_replace(code, '[^A-Za-z0-9]', '', 'g')), 'UTF8')), 'hex') $$;

create or replace function public.create_group(p_type text, p_nom text) returns text
language plpgsql security definer set search_path = '' as $$
declare u uuid := private.exiger_compte(); g uuid; code text;
begin
  if private.coupe('messages_groupes') then raise exception 'groupes_suspendus'; end if;
  perform private.limiter_ou_erreur('creation_groupe', 3);
  insert into public.groups (type, nom, cree_par) values (p_type, p_nom, u) returning id into g;
  insert into public.group_members (group_id, user_id, role) values (g, u, 'admin');
  code := private.nouveau_code();
  insert into private.group_invitations (group_id, code_hache, cree_par, expire_le)
  values (g, private.hacher(code), u, now() + interval '7 days');
  return code;                                   -- montré une seule fois au créateur
end $$;

create or replace function public.create_invitation(p_group uuid, p_jours integer default 7) returns text
language plpgsql security definer set search_path = '' as $$
declare code text;
begin
  perform private.exiger_compte();
  if not private.est_admin_groupe(p_group) then raise exception 'reserve_admin_groupe'; end if;
  code := private.nouveau_code();
  insert into private.group_invitations (group_id, code_hache, cree_par, expire_le)
  values (p_group, private.hacher(code), auth.uid(), now() + make_interval(days => least(greatest(p_jours, 1), 30)));
  return code;
end $$;

create or replace function public.revoke_invitations(p_group uuid) returns integer
language plpgsql security definer set search_path = '' as $$
declare n integer;
begin
  if not private.est_admin_groupe(p_group) then raise exception 'reserve_admin_groupe'; end if;
  update private.group_invitations set revoquee = true where group_id = p_group and not revoquee;
  get diagnostics n = row_count; return n;
end $$;

-- Ne lève PAS d'erreur sur un mauvais code : renvoie null, pour que la limite de tentatives soit conservée.
create or replace function public.join_group(p_code text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare u uuid := private.exiger_compte(); inv record;
begin
  if not private.limiter('rejoindre_groupe', 5) then return null; end if;   -- 5 essais / heure, compteur conservé
  select * into inv from private.group_invitations
   where code_hache = private.hacher(p_code) and not revoquee and expire_le > now() and usages_restants > 0
   for update;
  if not found then return null; end if;
  insert into public.group_members (group_id, user_id) values (inv.group_id, u) on conflict do nothing;
  update private.group_invitations set usages_restants = usages_restants - 1 where id = inv.id;
  return inv.group_id;
end $$;

create or replace function public.exclude_member(p_group uuid, p_user uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not private.est_admin_groupe(p_group) then raise exception 'reserve_admin_groupe'; end if;
  if p_user = auth.uid() then raise exception 'utiliser_quitter'; end if;
  delete from public.group_members where group_id = p_group and user_id = p_user;
end $$;

create or replace function public.transfer_admin(p_group uuid, p_user uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not private.est_admin_groupe(p_group) then raise exception 'reserve_admin_groupe'; end if;
  update public.group_members set role = 'admin' where group_id = p_group and user_id = p_user;
  if not found then raise exception 'pas_membre'; end if;
end $$;

-- Départ : si c'était le dernier administrateur, le membre le plus ancien le devient ; groupe vide = supprimé
create or replace function private.quitter(p_group uuid, p_user uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare suivant uuid;
begin
  delete from public.group_members where group_id = p_group and user_id = p_user;
  if not exists (select 1 from public.group_members where group_id = p_group) then
    delete from public.groups where id = p_group; return;
  end if;
  if not exists (select 1 from public.group_members where group_id = p_group and role = 'admin') then
    select user_id into suivant from public.group_members where group_id = p_group order by rejoint_le limit 1;
    update public.group_members set role = 'admin' where group_id = p_group and user_id = suivant;
  end if;
end $$;
create or replace function public.leave_group(p_group uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin perform private.quitter(p_group, auth.uid()); end $$;

create or replace function public.send_group_message(p_group uuid, p_texte text, p_type text default 'msg')
returns uuid language plpgsql security definer set search_path = '' as $$
declare u uuid := private.exiger_compte(); m uuid;
begin
  if private.coupe('messages_groupes') then raise exception 'messages_suspendus'; end if;
  if not private.est_membre(p_group) then raise exception 'pas_membre'; end if;
  if private.sanction_active(u) >= 1 then raise exception 'compte_suspendu'; end if;
  if p_type not in ('msg','alerte') then raise exception 'type_invalide'; end if;
  if char_length(p_texte) > 140 then raise exception 'trop_long'; end if;
  if p_texte ~* '\m[A-Z]{2}[- ]?[0-9]{3}[- ]?[A-Z]{2}\M' then raise exception 'plaque_interdite'; end if;
  perform private.limiter_ou_erreur('message_groupe', 30);
  insert into public.group_messages (group_id, auteur, type, texte) values (p_group, u, p_type, p_texte)
  returning id into m;
  return m;
end $$;

-- ---------- Proches (téléphone chiffré avec une clé du coffre, jamais en clair en base) ----------
create or replace function private.cle_contacts() returns text
language sql stable security definer set search_path = '' as $$
  select decrypted_secret from vault.decrypted_secrets where name = 'cle_contacts' limit 1
$$;
create or replace function public.add_trusted_contact(p_nom text, p_lien text, p_tel text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare u uuid := private.exiger_compte(); id_c uuid;
begin
  if p_tel !~ '^\+?[0-9 .-]{6,20}$' then raise exception 'telephone_invalide'; end if;
  insert into public.trusted_contacts (user_id, nom, lien, telephone_chiffre)
  values (u, p_nom, p_lien, extensions.pgp_sym_encrypt(p_tel, private.cle_contacts()))
  returning id into id_c;
  return id_c;
end $$;

-- ---------- Suppression de compte (demande ; exécution par ops.executer_suppressions, migration 0005) ----------
create or replace function public.request_account_deletion() returns void
language sql security definer set search_path = '' as $$
  insert into private.deletion_requests (user_id) values (auth.uid())
  on conflict (user_id) do nothing
$$;

-- ---------- Droits d'exécution : uniquement ce qui doit être appelé par l'appli ----------
revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function public.create_profile(text, boolean, text), public.create_observation(text,
  double precision, double precision, text), public.vote_event(uuid, text), public.report_content(text, uuid, text),
  public.create_group(text, text), public.create_invitation(uuid, integer), public.revoke_invitations(uuid),
  public.join_group(text), public.exclude_member(uuid, uuid), public.transfer_admin(uuid, uuid),
  public.leave_group(uuid), public.send_group_message(uuid, text, text), public.add_trusted_contact(text, text, text),
  public.request_account_deletion() to authenticated;
revoke execute on all functions in schema private from public, anon, authenticated;
grant execute on function private.est_membre(uuid), private.est_admin_groupe(uuid),
  private.est_moderateur() to authenticated;
