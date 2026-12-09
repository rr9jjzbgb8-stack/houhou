-- HOUHOU · 0003 · Sécurité : RLS sur toutes les tables + droits explicites au plus juste
-- Rappel Supabase : les vues contournent la RLS par défaut → aucune vue publique ici ;
-- les projections publiques sont des TABLES (event_cards, profile_cards) remplies par le serveur.

-- 1) RLS activée sur absolument toutes les tables des 4 schémas
do $$
declare r record;
begin
  for r in select schemaname, tablename from pg_tables
           where schemaname in ('public','private','moderation','ops') loop
    execute format('alter table %I.%I enable row level security', r.schemaname, r.tablename);
  end loop;
end $$;

-- 2) Fonctions d'aide (SECURITY DEFINER, chemin de recherche vide)
create or replace function private.est_membre(g uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.group_members m where m.group_id = g and m.user_id = auth.uid())
$$;
create or replace function private.est_admin_groupe(g uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.group_members m
                 where m.group_id = g and m.user_id = auth.uid() and m.role = 'admin')
$$;
create or replace function private.est_moderateur() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from moderation.moderators where user_id = auth.uid())
$$;
create or replace function private.sanction_active(u uuid) returns smallint
language sql stable security definer set search_path = '' as $$
  select coalesce(max(niveau), -1)::smallint from moderation.sanctions
  where user_id = u and niveau >= 1 and debut <= now() and (fin is null or fin > now())
$$;
grant usage on schema private to anon, authenticated;     -- usage du schéma pour appeler les fonctions d'aide…
revoke all on all tables in schema private from anon, authenticated;   -- …mais aucune table lisible
grant execute on function private.est_membre(uuid), private.est_admin_groupe(uuid),
  private.est_moderateur() to authenticated;

-- 3) Lecture publique (y compris sans compte)
grant select on public.categories, public.event_cards, public.official_items to anon, authenticated;
create policy "categories lisibles" on public.categories for select to anon, authenticated using (true);
create policy "cartes actives" on public.event_cards for select to anon, authenticated
  using (expire_le > now() and statut not in ('retire'));
create policy "infos officielles valides" on public.official_items for select to anon, authenticated
  using (valide_jusqu > now());

-- 4) Profils : chacun lit le sien ; ne modifie QUE pseudo, langue, mode_senior (droits par colonne)
grant select on public.profiles to authenticated;
grant update (pseudo, langue, mode_senior) on public.profiles to authenticated;
create policy "mon profil lecture" on public.profiles for select to authenticated using (user_id = auth.uid());
create policy "mon profil modif" on public.profiles for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select on public.profile_cards to authenticated;
create policy "cartes de profil" on public.profile_cards for select to authenticated using (true);

-- 5) Groupes privés : visibles des seuls membres
grant select on public.groups, public.group_members, public.group_messages to authenticated;
create policy "mes groupes" on public.groups for select to authenticated using (private.est_membre(id));
create policy "membres de mes groupes" on public.group_members for select to authenticated
  using (private.est_membre(group_id));
create policy "messages de mes groupes" on public.group_messages for select to authenticated
  using (private.est_membre(group_id) and expire_le > now()
         and not exists (select 1 from public.user_blocks b where b.user_id = auth.uid() and b.bloque = auteur));
-- Écriture des messages : uniquement via send_group_message() (aucun droit insert direct).

-- 6) Données personnelles : chacun les siennes
grant select, delete on public.trusted_contacts to authenticated;
create policy "mes contacts" on public.trusted_contacts for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select, insert, update, delete on public.zone_subscriptions, public.devices, public.user_blocks to authenticated;
create policy "mes zones" on public.zone_subscriptions for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "mes appareils" on public.devices for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "mes blocages" on public.user_blocks for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select on public.consent_records to authenticated;
create policy "mes consentements" on public.consent_records for select to authenticated using (user_id = auth.uid());

-- 7) Rien d'autre : private / moderation / ops ne sont accessibles QUE par les fonctions serveur.
revoke all on all tables in schema moderation, ops from anon, authenticated;
