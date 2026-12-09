-- HOUHOU · 0008 · Planification automatique (pg_cron). Ignoré proprement si pg_cron est absent (tests locaux).
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('houhou-purge-horaire', '7 * * * *', 'select ops.purger()');
    perform cron.schedule('houhou-suppressions', '*/15 * * * *', 'select ops.executer_suppressions()');
  else
    raise notice 'pg_cron absent : planification non installée (normal en test local).';
  end if;
end $$;
-- Contrôle de cohérence : chaque règle documentée doit correspondre à une action de ops.purger()
-- (vérifié par le test « conservation » de supabase/tests/tests_droits.sql).
