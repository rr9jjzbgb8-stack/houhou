#!/bin/bash
# Test du serveur Houhou IA contre une fausse OpenAI et un faux Mapbox (aucune vraie clé, aucun coût).
set -u; ICI=$(cd "$(dirname "$0")" && pwd); CARTE="$ICI/../.."; T=$(mktemp -d); ok=0; ko=0
v(){ if eval "$2"; then echo "✅ $1"; ok=$((ok+1)); else echo "❌ $1"; ko=$((ko+1)); fi; }
mkdir -p $T/home/www/carte $T/mock; cp $CARTE/ia.php $CARTE/ia-commun.php $CARTE/ia-installer.php $CARTE/ia-admin.php $T/home/www/carte/; cp $ICI/faux_openai_mapbox.php $T/mock/index.php
(cd $T && PHP_CLI_SERVER_WORKERS=4 HOUHOU_TEST_OPENAI_MODELS=http://127.0.0.1:8291/v1/models HOUHOU_TEST_MAPBOX=http://127.0.0.1:8291 php -S 127.0.0.1:8290 -t home/www >/dev/null 2>&1 &) ; (php -S 127.0.0.1:8291 -t $T/mock $T/mock/index.php >/dev/null 2>&1 &); sleep 1
B=http://127.0.0.1:8290/carte; S=$T/home/houhou-secrets
v "non configuré au départ" '[[ $(curl -s $B/ia.php) == *"\"configure\":false"* ]]'
J=$(curl -s $B/ia-installer.php | grep -o '[a-f0-9]\{32\}' | head -1)
R=$(curl -s -X POST $B/ia-installer.php --data-urlencode "j=$J" --data-urlencode "openai=sk-mauvaise-0123456789abcdefghij" --data-urlencode "mapbox=pk.bon0123456789abcdefghijkl" -d "mdp=motdepasse123&mdp2=motdepasse123&budget=20")
v "mauvaise clé refusée, rien d'enregistré" '[[ $R == *"OpenAI refuse"* && ! -f $S/ia-config.php ]]'
J=$(curl -s $B/ia-installer.php | grep -o '[a-f0-9]\{32\}' | head -1)
curl -s -X POST $B/ia-installer.php --data-urlencode "j=$J" --data-urlencode "openai=sk-bonne-cle-0123456789abcdefghij" --data-urlencode "mapbox=pk.bon0123456789abcdefghijkl" -d "mdp=motdepasse123&mdp2=motdepasse123&budget=20" >/dev/null
v "clés rangées hors de www, droits 600" '[[ -f $S/ia-config.php && $(stat -c %a $S/ia-config.php) == 600 ]]'
v "installateur effacé" '[[ ! -f $T/home/www/carte/ia-installer.php ]]'
sed -i "s#'installe_le'#'openai_url' => 'http://127.0.0.1:8291/v1/responses','mapbox_url' => 'http://127.0.0.1:8291','limite_minute_ip' => 5,'installe_le'#" $S/ia-config.php
H=(-H 'Content-Type: application/json' -H 'X-Houhou-Appareil: appareil0001')
v "requête sans en-têtes refusée" '[[ $(curl -s -X POST -d "{\"q\":\"x\"}" $B/ia.php) == *requete* ]]'
v "réponse avec lieux" '[[ $(curl -s -X POST "${H[@]}" -d "{\"q\":\"musée\",\"pos\":[2.3,48.87]}" $B/ia.php) == *"Musée A"* ]]'
v "comparaison des temps (Matrix)" '[[ $(curl -s -X POST "${H[@]}" -d "{\"q\":\"compare les musées\",\"pos\":[2.3,48.87]}" $B/ia.php) == *"\"minutes\":3"* ]]'
for i in 1 2 3 4; do curl -s -o /dev/null -X POST "${H[@]}" -d '{"q":"musée"}' $B/ia.php; done
v "limite par minute" '[[ $(curl -s -o /dev/null -w "%{http_code}" -X POST "${H[@]}" -d "{\"q\":\"musée\"}" $B/ia.php) == 429 ]]'
sed -i "s/'budget_mois_usd' => 20/'budget_mois_usd' => 0.0001/" $S/ia-config.php
v "plafond financier" '[[ $(curl -s -X POST -H "Content-Type: application/json" -H "X-Houhou-Appareil: appareil0002" -d "{\"q\":\"musée\"}" $B/ia.php) == *budget* ]]'
v "statistiques enregistrées hors de www" '[[ -n $(ls $S/ia-data/stats-*.json 2>/dev/null) ]]'
curl -s -c $T/ck -X POST -d 'mdp=motdepasse123' -o /dev/null $B/ia-admin.php
v "tableau de bord" '[[ $(curl -s -b $T/ck $B/ia-admin.php) == *"Dépense du mois"* ]]'
for i in 1 2 3 4 5; do curl -s -o /dev/null -X POST -d 'mdp=x' $B/ia-admin.php; done
v "blocage après 5 mauvais mots de passe" '[[ $(curl -s -X POST -d "mdp=x" $B/ia-admin.php) == *Bloqué* ]]'
v "ia-commun.php invisible" '[[ $(curl -s -o /dev/null -w "%{http_code}" $B/ia-commun.php) == 404 ]]'
pkill -f "php -S 127.0.0.1:829"; rm -rf $T
echo "$ok/$((ok+ko)) tests serveur"
