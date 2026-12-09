-- HOUHOU · 0004 · Fonctions serveur (seule porte d'entrée pour les écritures sensibles)
-- Chaque fonction : authentification, droits, validation, limite de fréquence, doublons, verrous.

create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;

-- ---------- Limite de fréquence ----------
create or replace function private.limiter(p_action text, max_par_heure integer) returns void
language plpgsql security definer set search_path = '' as $$
declare n integer;
begin
  insert into ops.rate_limits (user_id, action, fenetre, compte)
  values (auth.uid(), p_action, date_trunc('hour', now()), 1)
  on conflict (user_id, action, fenetre) do update set compte = ops.rate_limits.compte + 1
  returning compte into n;
  if n > max_par_heure then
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
  return auth.uid();
end $$;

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

-- Le pseudo public suit le pseudo privé
create or replace function private.sync_carte_profil() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.profile_cards set pseudo = new.pseudo where user_id = new.user_id;
  return new;
end $$;
create trigger profil_vers_carte after update of pseudo on public.profiles
  for each row execute function private.sync_carte_profil();

-- ---------- Observations / événements ----------
create or replace function public.create_observation(p_categorie text, p_lat double precision,
  p_lng double precision, p_note text default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  u uuid := private.exiger_compte();
  c public.categories;
  ev uuid; dist double precision; obs uuid; pos record;
begin
  select * into c from public.categories where code = p_categorie;
  if c.code is null then raise exception 'categorie_inconnue'; end if;
  if c.publication = 'desactivee' then raise exception 'categorie_desactivee'; end if;
  if c.publication = 'demo_seulement' and private.environnement() <> 'demo' then
    raise exception 'categorie_non_autorisee' using hint = 'Catégorie réservée à la démonstration interne.';
  end if;
  if c.publication = 'destinataires_seulement' then
    raise exception 'utiliser_demande_aide' using hint = 'Besoin d''aide ne va jamais sur la carte publique.';
  end if;
  if private.sanction_active(u) >= 1 then raise exception 'compte_suspendu'; end if;
  if exists (select 1 from ops.feature_flags where fonction = 'publication' and zone = '*' and not actif) then
    raise exception 'publication_suspendue';
  end if;
  perform private.limiter('observation', 10);
  if p_note is not null and p_note ~* '\m[A-Z]{2}[- ]?[0-9]{3}[- ]?[A-Z]{2}\M' then
    raise exception 'plaque_interdite';
  end if;

  -- Rapprochement de doublons : même catégorie, actif, à moins de rayon_doublon_m (verrou anti-course)
  perform pg_advisory_xact_lock(hashtext(p_categorie));
  select e.id, private.distance_m(e.lat, e.lng, p_lat, p_lng) into ev, dist
  from private.events e
  where e.categorie = p_categorie and e.expire_le > now() and e.statut not in ('termine','retire')
    and private.distance_m(e.lat, e.lng, p_lat, p_lng) < c.rayon_doublon_m
  order by 2 limit 1;

  if ev is null then
    insert into private.events (categorie, lat, lng, auteur, expire_le, note,
                                statut)
    values (p_categorie, p_lat, p_lng, u, now() + make_interval(mins => c.duree_min), p_note,
            case when c.publication = 'moderation_a_priori' then 'en_attente' else 'nouveau' end)
    returning id into ev;
    insert into private.event_observations (event_id, observateur, lat, lng, note)
    values (ev, u, p_lat, p_lng, p_note);
    if c.publication <> 'moderation_a_priori' then
      select * into pos from private.degrader(p_lat, p_lng, c.precision_m);
      insert into public.event_cards (id, categorie, lat_p, lng_p, statut, debut, expire_le)
      select id, categorie, pos.lat_p, pos.lng_p, statut, debut, expire_le from private.events where id = ev;
    end if;
  else
    insert into private.event_observations (event_id, observateur, lat, lng, note)
    values (ev, u, p_lat, p_lng, p_note) returning id into obs;
    insert into private.event_duplicates (event_id, observation_id, distance_m) values (ev, obs, dist::int);
    perform private.recalculer(ev);
  end if;
  return ev;
end $$;

-- Statut calculé côté serveur à partir d'observateurs DISTINCTS et de votes individuels
create or replace function private.recalculer(ev uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  n_obs integer; oui integer; faux integer; fini integer; s text; cur text;
begin
  select statut into cur from private.events where id = ev;
  if cur in ('retire','confirme_officiel','en_attente') then return; end if;
  select count(distinct observateur) into n_obs from private.event_observations where event_id = ev;
  select count(*) filter (where vote = 'toujours_la'), count(*) filter (where vote = 'faux'),
         count(*) filter (where vote = 'termine')
    into oui, faux, fini from private.event_votes where event_id = ev;
  s := case
         when fini >= 2 and fini > oui then 'termine'
         when faux >= 3 and faux >= (n_obs + oui) + 2 then 'conteste'   -- contesté, jamais supprimé automatiquement
         when n_obs + oui >= 2 then 'corrobore'
         else 'nouveau' end;
  update private.events set statut = s, fin = case when s = 'termine' then now() else fin end where id = ev;
  update public.event_cards set statut = s, observations = least(n_obs + oui, 32000)
    where id = ev;
end $$;

create or replace function public.vote_event(p_event uuid, p_vote text) returns void
language plpgsql security definer set search_path = '' as $$
declare u uuid := private.exiger_compte(); auteur_ev uuid;
begin
  if p_vote not in ('toujours_la','termine','faux') then raise exception 'vote_invalide'; end if;
  if private.sanction_active(u) >= 1 then raise exception 'compte_suspendu'; end if;
  select auteur into auteur_ev from private.events where id = p_event and expire_le > now();
  if not found then raise exception 'evenement_introuvable'; end if;
  if auteur_ev = u then raise exception 'pas_de_vote_sur_son_evenement'; end if;
  perform private.limiter('vote', 60);
  insert into private.event_votes (event_id, user_id, vote) values (p_event, u, p_vote)
  on conflict (event_id, user_id) do update set vote = excluded.vote, cree_le = now();
  perform private.recalculer(p_event);
end $$;

-- ---------- Signalement / blocage ----------
create or replace function public.report_content(p_type text, p_cible uuid, p_motif text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'connexion_requise'; end if;
  perform private.limiter('signalement', 20);
  insert into moderation.reports (cible_type, cible_id, auteur, motif) values (p_type, p_cible, auth.uid(), p_motif);
end $$;

-- ---------- Groupes privés ----------
create or replace function public.create_group(p_type text, p_nom text) returns text
language plpgsql security definer set search_path = '' as $$
declare u uuid := private.exiger_compte(); g uuid; code text;
begin
  perform private.limiter('creation_groupe', 3);
  insert into public.groups (type, nom, cree_par) values (p_type, p_nom, u) returning id into g;
  insert into public.group_members (group_id, user_id, role) values (g, u, 'admin');
  code := upper(substr(translate(encode(extensions.gen_random_bytes(9), 'base64'), '+/=0O1Il', 'ABCDEFGH'), 1, 6));
  insert into private.group_invitations (group_id, code_hache, expire_le)
  values (g, encode(sha256(convert_to(code, 'UTF8')), 'hex'), now() + interval '30 days');
  return code;                                   -- montré une seule fois au créateur
end $$;

create or replace function public.join_group(p_code text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare u uuid := private.exiger_compte(); inv record;
begin
  perform private.limiter('rejoindre_groupe', 10);   -- freine les essais de codes au hasard
  select * into inv from private.group_invitations
   where code_hache = encode(sha256(convert_to(upper(p_code), 'UTF8')), 'hex')
     and expire_le > now() and usages_restants > 0 for update;
  if not found then raise exception 'code_invalide'; end if;
  insert into public.group_members (group_id, user_id) values (inv.group_id, u) on conflict do nothing;
  update private.group_invitations set usages_restants = usages_restants - 1 where code_hache = inv.code_hache;
  return inv.group_id;
end $$;

create or replace function public.leave_group(p_group uuid) returns void
language sql security definer set search_path = '' as $$
  delete from public.group_members where group_id = p_group and user_id = auth.uid()
$$;

create or replace function public.send_group_message(p_group uuid, p_texte text, p_type text default 'msg')
returns uuid language plpgsql security definer set search_path = '' as $$
declare u uuid := private.exiger_compte(); m uuid;
begin
  if not private.est_membre(p_group) then raise exception 'pas_membre'; end if;
  if private.sanction_active(u) >= 1 then raise exception 'compte_suspendu'; end if;
  if p_type not in ('msg','alerte') then raise exception 'type_invalide'; end if;
  if char_length(p_texte) > 140 then raise exception 'trop_long'; end if;
  if p_texte ~* '\m[A-Z]{2}[- ]?[0-9]{3}[- ]?[A-Z]{2}\M' then raise exception 'plaque_interdite'; end if;
  perform private.limiter('message_groupe', 30);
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

-- ---------- Suppression de compte ----------
create or replace function public.request_account_deletion() returns void
language sql security definer set search_path = '' as $$
  insert into private.deletion_requests (user_id) values (auth.uid())
  on conflict (user_id) do nothing
$$;

-- ---------- Droits d'exécution : uniquement ce qui doit être appelé par l'appli ----------
revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function public.create_profile(text, boolean, text), public.create_observation(text,
  double precision, double precision, text), public.vote_event(uuid, text), public.report_content(text, uuid, text),
  public.create_group(text, text), public.join_group(text), public.leave_group(uuid),
  public.send_group_message(uuid, text, text), public.add_trusted_contact(text, text, text),
  public.request_account_deletion() to authenticated;
revoke execute on all functions in schema private from public, anon, authenticated;
grant execute on function private.est_membre(uuid), private.est_admin_groupe(uuid),
  private.est_moderateur() to authenticated;
