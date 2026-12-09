#!/usr/bin/env bash
# Tests de CONCURRENCE : vraies connexions PostgreSQL simultanées (pas des tests séquentiels).
#  1) 12 personnes signalent au même endroit au même instant → un seul événement, 12 contributeurs.
#  2) 30 votes simultanés sur un même événement → aucun vote perdu, statut identique à un recalcul à froid.
set -euo pipefail
ICI="$(cd "$(dirname "$0")/../.." && pwd)"
PGBIN="${PGBIN:-$(ls -d /usr/lib/postgresql/*/bin 2>/dev/null | tail -1)}"
TMP="$(mktemp -d)"; PORT="${PORT:-55433}"
RUN=""; if [ "$(id -u)" = 0 ]; then RUN="runuser -u nobody --"; chmod 777 "$TMP"; fi
nettoyer() { $RUN "$PGBIN/pg_ctl" -D "$TMP/db" -m immediate stop >/dev/null 2>&1 || true; rm -rf "$TMP"; }
trap nettoyer EXIT
$RUN "$PGBIN/initdb" -D "$TMP/db" -U postgres -A trust >/dev/null
$RUN "$PGBIN/pg_ctl" -D "$TMP/db" -o "-p $PORT -k $TMP -c listen_addresses='' -c max_connections=100" -l "$TMP/log" start -w >/dev/null
P="psql -h $TMP -p $PORT -U postgres -d postgres -v ON_ERROR_STOP=1 -q -t -A"
$P -f "$ICI/supabase/tests/shim_supabase_local.sql" >/dev/null
for f in "$ICI"/supabase/migrations/*.sql; do $P -f "$f" >/dev/null 2>&1; done
uid() { printf '00000000-0000-0000-0000-%012d' "$1"; }
for i in $(seq 1 60); do $P -c "insert into public.profiles (user_id, pseudo, adulte_declare) values ('$(uid $i)', 'Testeur $i', true)"; done
en_tant_que() { $P -c "set role authenticated; select set_config('request.jwt.claim.sub', '$(uid $1)', false); $2" ; }

# 1) Signalements simultanés au même endroit
for i in $(seq 1 12); do en_tant_que "$i" "select public.create_observation('foule', 48.8600 + $i * 0.00001, 2.3400)" >/dev/null & done; wait
NB_EV=$($P -c "select count(*) from private.events where categorie = 'foule'")
NB_OBS=$($P -c "select observations from public.event_cards where categorie = 'foule'")
[ "$NB_EV" = "1" ] && echo "OK  12 signalements simultanés au même endroit → 1 seul événement" || { echo "ÉCHEC : $NB_EV événements"; exit 1; }
[ "$NB_OBS" = "12" ] && echo "OK  12 contributeurs indépendants comptés (aucun perdu)" || { echo "ÉCHEC : $NB_OBS contributeurs"; exit 1; }

# 2) Votes simultanés
EV=$(en_tant_que 20 "select public.create_observation('bouchon', 48.8000, 2.3000)" | tail -1)
for i in $(seq 21 50); do V=toujours_la; [ $((i % 3)) = 0 ] && V=faux; en_tant_que "$i" "select public.vote_event('$EV', '$V')" >/dev/null & done; wait
NB_V=$($P -c "select count(*) from private.event_votes where event_id = '$EV'")
AVANT=$($P -c "select statut || '/' || observations from public.event_cards where id = '$EV'")
$P -c "select private.recalculer('$EV')" >/dev/null
APRES=$($P -c "select statut || '/' || observations from public.event_cards where id = '$EV'")
[ "$NB_V" = "30" ] && echo "OK  30 votes simultanés : aucun vote perdu" || { echo "ÉCHEC : $NB_V votes"; exit 1; }
[ "$AVANT" = "$APRES" ] && echo "OK  statut après votes simultanés = recalcul à froid ($APRES)" || { echo "ÉCHEC : $AVANT ≠ $APRES"; exit 1; }
echo "=== TESTS DE CONCURRENCE RÉUSSIS ==="
