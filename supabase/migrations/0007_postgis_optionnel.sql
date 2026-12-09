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
  else
    raise notice 'PostGIS absent : index géographiques non créés (normal en test local).';
  end if;
end $$;
