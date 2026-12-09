-- HOUHOU · 0005 · Modération motivée et conservation des données

-- ---------- Modération (réservée aux modérateurs ; chaque action est motivée et journalisée) ----------
create or replace function public.mod_retirer_evenement(p_event uuid, p_motif text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not private.est_moderateur() then raise exception 'reserve_moderation'; end if;
  if coalesce(char_length(p_motif), 0) < 5 then raise exception 'motif_obligatoire'; end if;
  update private.events set statut = 'retire', fin = now() where id = p_event;
  update public.event_cards set statut = 'retire' where id = p_event;
  insert into moderation.actions (cible_type, cible_id, action, motif, moderateur)
  values ('evenement', p_event, 'retrait', p_motif, auth.uid());
end $$;

create or replace function public.mod_publier_evenement(p_event uuid, p_motif text) returns void
language plpgsql security definer set search_path = '' as $$
declare e record; c record; pos record;
begin
  if not private.est_moderateur() then raise exception 'reserve_moderation'; end if;
  select * into e from private.events where id = p_event and statut = 'en_attente';
  if not found then raise exception 'rien_a_publier'; end if;
  select * into c from public.categories where code = e.categorie;
  update private.events set statut = 'nouveau' where id = p_event;
  select * into pos from private.degrader(e.lat, e.lng, c.precision_m);
  insert into public.event_cards (id, categorie, lat_p, lng_p, statut, debut, expire_le)
  values (e.id, e.categorie, pos.lat_p, pos.lng_p, 'nouveau', e.debut, e.expire_le);
  insert into moderation.actions (cible_type, cible_id, action, motif, moderateur)
  values ('evenement', p_event, 'publication', p_motif, auth.uid());
end $$;

create or replace function public.mod_sanctionner(p_user uuid, p_niveau smallint, p_motif text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare s uuid; duree interval;
begin
  if not private.est_moderateur() then raise exception 'reserve_moderation'; end if;
  if coalesce(char_length(p_motif), 0) < 5 then raise exception 'motif_obligatoire'; end if;
  duree := case p_niveau when 1 then interval '24 hours' when 2 then interval '7 days'
                         when 3 then interval '30 days' else null end;
  insert into moderation.sanctions (user_id, niveau, motif, fin, cree_par)
  values (p_user, p_niveau, p_motif, case when p_niveau = 0 then now() when duree is null then null else now() + duree end, auth.uid())
  returning id into s;
  insert into moderation.actions (cible_type, cible_id, action, motif, moderateur)
  values ('profil', p_user, 'sanction_niveau_' || p_niveau, p_motif, auth.uid());
  return s;
end $$;

-- Interrupteur de COUPURE (jamais d'ouverture d'une fonction non validée par les stores)
create or replace function public.admin_couper(p_fonction text, p_zone text, p_motif text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from moderation.moderators where user_id = auth.uid() and role = 'administrateur') then
    raise exception 'reserve_administrateur';
  end if;
  insert into ops.feature_flags (fonction, zone, actif, motif, auteur) values (p_fonction, p_zone, false, p_motif, auth.uid())
  on conflict (fonction, zone) do update set actif = false, motif = excluded.motif, auteur = excluded.auteur, maj_le = now();
end $$;

-- Ses propres sanctions + contestation
create or replace function public.mes_sanctions() returns table (id uuid, niveau smallint, motif text, debut timestamptz, fin timestamptz)
language sql stable security definer set search_path = '' as $$
  select id, niveau, motif, debut, fin from moderation.sanctions where user_id = auth.uid() order by debut desc
$$;
create or replace function public.contester_sanction(p_sanction uuid, p_texte text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from moderation.sanctions where id = p_sanction and user_id = auth.uid()) then
    raise exception 'sanction_introuvable';
  end if;
  insert into moderation.appeals (sanction_id, texte) values (p_sanction, p_texte);
end $$;

-- ---------- Conservation (lancée chaque heure par pg_cron en production, rôle serveur seulement) ----------
insert into ops.data_retention_rules (objet, regle, duree) values
 ('group_messages', 'suppression réelle', interval '48 hours'),
 ('events', 'suppression complète (événement, observations, votes, médias) 30 jours après la fin ; seules des statistiques agrégées sans personne ni lieu restent', interval '30 days'),
 ('share_sessions', 'suppression à la fin, au plus tard', interval '24 hours'),
 ('devices', 'suppression après inactivité', interval '90 days'),
 ('notification_outbox', 'suppression', interval '30 days'),
 ('rate_limits', 'suppression', interval '2 days'),
 ('moderation.reports', 'suppression après clôture', interval '12 months'),
 ('moderation.actions', 'anonymisation du modérateur et de la cible (à valider par l''avocat)', interval '3 years')
on conflict (objet) do nothing;

create or replace function ops.purger() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r jsonb := '{}'; n integer;
begin
  -- 1) Messages de groupe : suppression réelle à 48 h
  delete from public.group_messages where expire_le <= now();
  get diagnostics n = row_count; r := r || jsonb_build_object('messages_supprimes', n);
  -- 2) Événements dont la validité est écoulée : statut 'expire' (distinct de 'termine' = fini sur le terrain)
  update private.events set statut = 'expire', fin = coalesce(fin, expire_le)
   where expire_le <= now() and statut in ('nouveau','corrobore','conteste','en_attente');
  delete from public.event_cards where expire_le <= now() or statut in ('retire','termine','expire');
  -- 3) 30 jours après la fin : SUPPRESSION complète de l'événement, de ses observations, votes, doublons, médias.
  --    Seules restent les statistiques agrégées par jour et catégorie (ops.stats_quotidiennes) : ni personne, ni lieu.
  delete from private.events where coalesce(fin, expire_le) < now() - interval '30 days';
  get diagnostics n = row_count; r := r || jsonb_build_object('evenements_supprimes', n);
  -- 4) Le reste
  delete from private.share_sessions where fin_prevue < now() or cree_le < now() - interval '24 hours';
  delete from public.devices where derniere_activite < now() - interval '90 days';
  delete from ops.notification_outbox where cree_le < now() - interval '30 days';
  delete from ops.rate_limits where fenetre < now() - interval '2 days';
  delete from private.group_invitations where expire_le < now() - interval '30 days';
  delete from moderation.reports where clos_le < now() - interval '12 months';
  update moderation.actions set moderateur = null where cree_le < now() - interval '3 years';
  return r;
end $$;

-- Exécution des suppressions de compte (lancée par le serveur ; la suppression du compte d'authentification
-- se fait ensuite par la fonction serveur supabase/functions/supprimer-comptes via l'API d'administration)
create or replace function ops.executer_suppressions() returns setof uuid
language plpgsql security definer set search_path = '' as $$
declare d record; g record;
begin
  for d in select user_id from private.deletion_requests where execute_le is null for update skip locked loop
    -- groupes : départ propre (transfert d'administration si besoin)
    for g in select group_id from public.group_members where user_id = d.user_id loop
      perform private.quitter(g.group_id, d.user_id);
    end loop;
    -- contenus : les messages de l'utilisateur sont supprimés ; ses événements perdent auteur et note
    delete from public.group_messages where auteur = d.user_id;
    update private.events set auteur = null, note = null where auteur = d.user_id;
    update private.event_observations set observateur = null, note = null where observateur = d.user_id;
    delete from private.media m using private.event_observations o
      where m.observation_id = o.id and o.observateur is null and m.etat <> 'protege';
    -- profil et tout ce qui en dépend (contacts, appareils, zones, blocages, scores, votes, consentements…)
    delete from public.profiles where user_id = d.user_id;           -- cascade
    delete from ops.rate_limits where user_id = d.user_id;
    update private.deletion_requests set execute_le = now() where user_id = d.user_id;
    return next d.user_id;                                          -- à transmettre à auth.admin.deleteUser
  end loop;
end $$;
revoke execute on function ops.executer_suppressions() from public, anon, authenticated;

-- Coupure par zone géographique (administrateur)
create or replace function public.admin_couper_zone(p_nom text, p_lat_min double precision, p_lat_max double precision,
  p_lng_min double precision, p_lng_max double precision, p_motif text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from moderation.moderators where user_id = auth.uid() and role = 'administrateur') then
    raise exception 'reserve_administrateur';
  end if;
  insert into ops.zones_coupees (nom, lat_min, lat_max, lng_min, lng_max, motif)
  values (p_nom, p_lat_min, p_lat_max, p_lng_min, p_lng_max, p_motif)
  on conflict (nom) do update set actif = true, motif = excluded.motif, maj_le = now();
end $$;
grant execute on function public.admin_couper_zone(text, double precision, double precision, double precision, double precision, text) to authenticated;

revoke execute on function ops.purger() from public, anon, authenticated;

grant execute on function public.mod_retirer_evenement(uuid, text), public.mod_publier_evenement(uuid, text),
  public.mod_sanctionner(uuid, smallint, text), public.admin_couper(text, text, text),
  public.mes_sanctions(), public.contester_sanction(uuid, text) to authenticated;
