-- POUR LES TESTS LOCAUX UNIQUEMENT : imite ce que Supabase fournit (rôles, auth.uid(), vault).
-- Ne jamais appliquer en production.
do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'service_role') then create role service_role nologin bypassrls; end if;
end $$;
create schema if not exists auth;
create or replace function auth.uid() returns uuid language sql stable as
$$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
grant usage on schema auth to anon, authenticated;
grant execute on function auth.uid() to anon, authenticated;
create schema if not exists vault;
create table if not exists vault.secrets_local (name text primary key, decrypted_secret text);
create or replace view vault.decrypted_secrets as select name, decrypted_secret from vault.secrets_local;
insert into vault.secrets_local values ('cle_contacts', 'cle-de-test-locale-uniquement') on conflict do nothing;
