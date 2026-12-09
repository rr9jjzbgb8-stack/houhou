-- HOUHOU · 0007 · PostGIS (index géographiques). Ignoré proprement si l'extension est absente (tests locaux).
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'postgis') then
    create extension if not exists postgis with schema extensions;
    alter table private.events add column if not exists geom extensions.geography(Point, 4326)
      generated always as (extensions.st_setsrid(extensions.st_makepoint(lng, lat), 4326)::extensions.geography) stored;
    create index if not exists events_geom_idx on private.events using gist (geom);
    alter table public.event_cards add column if not exists geom_p extensions.geography(Point, 4326)
      generated always as (extensions.st_setsrid(extensions.st_makepoint(lng_p, lat_p), 4326)::extensions.geography) stored;
    create index if not exists cards_geom_idx on public.event_cards using gist (geom_p);
    -- Recherche de doublons par requête spatiale INDEXÉE (remplace la version haversine)
    execute $f$
      create or replace function private.trouver_doublon(p_cat text, p_lat double precision, p_lng double precision,
        p_rayon integer, out ev uuid, out dist double precision)
      language sql stable security definer set search_path = '' as $b$
        select e.id, extensions.st_distance(e.geom, extensions.st_setsrid(extensions.st_makepoint(p_lng, p_lat), 4326)::extensions.geography)
        from private.events e
        where e.categorie = p_cat and e.expire_le > now() and e.statut in ('nouveau','corrobore','conteste')
          and extensions.st_dwithin(e.geom, extensions.st_setsrid(extensions.st_makepoint(p_lng, p_lat), 4326)::extensions.geography, p_rayon)
        order by 2 limit 1
      $b$ $f$;
  else
    raise notice 'PostGIS absent : index géographiques non créés (normal en test local).';
  end if;
end $$;
