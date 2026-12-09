-- HOUHOU · 0001 · Schémas, réglages, fonctions utilitaires
-- Principe : seul le schéma "public" est exposé à l'API. "private", "moderation" et "ops" ne le sont jamais.
-- Toute table a la RLS activée ET forcée. Les droits sont donnés au plus juste (colonne par colonne si besoin).

create schema if not exists private;
create schema if not exists moderation;
create schema if not exists ops;

revoke all on schema private, moderation, ops from public, anon, authenticated;
grant usage on schema public to anon, authenticated;

-- Par défaut, aucune nouvelle table/fonction n'est accessible : on accorde explicitement.
alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke execute on functions from public, anon, authenticated;
alter default privileges in schema private revoke all on tables from anon, authenticated;
alter default privileges in schema moderation revoke all on tables from anon, authenticated;
alter default privileges in schema ops revoke all on tables from anon, authenticated;

-- Environnement : 'demo' | 'staging' | 'production'. Les catégories "demo_seulement" ne vivent qu'en 'demo'.
create table ops.settings (
  cle text primary key,
  valeur text not null
);
alter table ops.settings enable row level security;
alter table ops.settings force row level security;
insert into ops.settings (cle, valeur) values ('environnement', 'production')
  on conflict (cle) do nothing;

create or replace function private.environnement() returns text
language sql stable security definer set search_path = '' as $$
  select valeur from ops.settings where cle = 'environnement'
$$;

-- Distance en mètres (haversine) : suffisant pour regrouper et dégrader ; PostGIS prendra le relais (0007).
create or replace function private.distance_m(lat1 double precision, lng1 double precision,
                                             lat2 double precision, lng2 double precision)
returns double precision language sql immutable as $$
  select 2 * 6371000 * asin(sqrt(
    power(sin(radians(lat2 - lat1) / 2), 2) +
    cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lng2 - lng1) / 2), 2)))
$$;

-- Position publique dégradée : arrondie sur une grille de `pas_m` mètres (jamais la position exacte).
create or replace function private.degrader(lat double precision, lng double precision, pas_m integer,
                                           out lat_p double precision, out lng_p double precision)
language plpgsql immutable as $$
declare
  dlat double precision := pas_m / 111320.0;
  dlng double precision := pas_m / (111320.0 * cos(radians(lat)));
begin
  lat_p := round(lat / dlat) * dlat;
  lng_p := round(lng / dlng) * dlng;
end $$;

-- Identifiant de l'utilisateur connecté (fourni par Supabase Auth : auth.uid()).
create or replace function private.moi() returns uuid
language sql stable as $$ select auth.uid() $$;

