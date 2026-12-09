#!/usr/bin/env bash
# Lance une base Postgres jetable, applique les migrations + l'imitation locale de Supabase, puis les tests de droits.
# Aucun accès Internet, aucune donnée réelle, aucun secret.
set -euo pipefail
ICI="$(cd "$(dirname "$0")/../.." && pwd)"
PGBIN="${PGBIN:-$(ls -d /usr/lib/postgresql/*/bin 2>/dev/null | tail -1)}"
TMP="$(mktemp -d)"; PORT="${PORT:-55432}"
nettoyer() { ${RUN:-} "$PGBIN/pg_ctl" -D "$TMP/db" -m immediate stop >/dev/null 2>&1 || true; rm -rf "$TMP"; }
trap nettoyer EXIT
RUN=""; if [ "$(id -u)" = 0 ]; then RUN="runuser -u nobody --"; chmod 777 "$TMP"; fi
$RUN "$PGBIN/initdb" -D "$TMP/db" -U postgres -A trust >/dev/null
$RUN "$PGBIN/pg_ctl" -D "$TMP/db" -o "-p $PORT -k $TMP -c listen_addresses=''" -l "$TMP/log" start >/dev/null
P="psql -h $TMP -p $PORT -U postgres -d postgres -v ON_ERROR_STOP=1 -q"
$P -f "$ICI/supabase/tests/shim_supabase_local.sql" >/dev/null
for f in "$ICI"/supabase/migrations/*.sql; do $P -f "$f" >/dev/null 2>"$TMP/err" || { cat "$TMP/err"; echo "Migration en échec : $f"; exit 1; }; done
$P -f "$ICI/supabase/tests/tests_droits.sql" 2>&1 | sed -n 's/^psql:.*NOTICE:  //p; s/^ *\(=== .*\)$/\1/p; /ÉCHEC :/p; /ERROR/p'
