<?php
// Houhou : bandeau d'infos pratiques pour la vie parisienne.
// Garde : transports, dangers, météo, sorties. Écarte : politique (sauf urgence).
// Copie gardée 10 minutes pour ne pas solliciter les sources à chaque visite.
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: public, max-age=300');

$cache = __DIR__ . '/actu-cache.json';
if (is_file($cache) && time() - filemtime($cache) < 600) { readfile($cache); exit; }

function lire($url) {
  $ua = 'Houhou/1.0 (+https://houhou.app)';
  if (function_exists('curl_init')) {
    $c = curl_init($url);
    curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_FOLLOWLOCATION => true,
      CURLOPT_TIMEOUT => 6, CURLOPT_USERAGENT => $ua]);
    $x = curl_exec($c); curl_close($c);
    if ($x) return $x;
  }
  $ctx = stream_context_create(['http' => ['timeout' => 6, 'user_agent' => $ua]]);
  return @file_get_contents($url, false, $ctx);
}
function a($t, $mots) { foreach ($mots as $m) if (mb_stripos($t, $m) !== false) return true; return false; }

$URGENT = ['attentat', 'explosion', 'fusillade', 'prise d\'otage', 'otages', 'alerte enlèvement', 'vigilance rouge',
  'confinement', 'alerte attentat', 'déclaration de guerre', 'attaque contre la france'];
$TRAFIC = ['ratp', 'métro', 'metro', 'rer ', 'rer a', 'rer b', 'rer c', 'rer d', 'rer e', 'transilien', 'sncf', 'ligne ',
  'trafic', 'grève', 'greve', 'périphérique', 'bouchon', 'embouteillage', 'autoroute', 'a86', 'a1 ', 'a4 ', 'a13', 'travaux',
  'fermée', 'fermé', 'fermeture', 'bloqué', 'bloquée', 'coupée', 'circulation', 'vélib', 'aéroport', 'orly', 'roissy'];
$ATTENTION = ['manifestation', 'manif', 'rassemblement', 'incendie', 'feu ', 'accident', 'police', 'agression', 'vol ',
  'pickpocket', 'sécurité', 'panne', 'coupure', 'fuite', 'effondrement', 'rixe', 'violences', 'interpellé', 'disparu',
  'champs-élysées', 'colis suspect', 'évacuation', 'évacué', 'foule', 'cohue', 'affluence', 'match', 'psg', 'stade de france', 'secours', 'pompiers'];
$METEO = ['météo', 'meteo', 'pluie', 'orage', 'neige', 'verglas', 'canicule', 'chaleur', 'froid', 'vent ', 'tempête',
  'vigilance', 'inondation', 'crue', 'seine', 'pollution', 'qualité de l\'air', 'grand froid'];
$SORTIR = ['expo', 'exposition', 'concert', 'festival', 'marché de noël', 'marchés de noël', 'spectacle', 'musée', 'salon',
  'fête', 'illuminations', 'patinoire', 'brocante', 'gratuit', 'nocturne', 'sapin'];
$POLITIQUE = ['gouvernement', 'ministre', 'macron', 'élysée', 'matignon', 'assemblée', 'sénat', 'député', 'sénateur',
  'élection', 'présidentielle', 'municipales', 'sondage', 'parti ', ' rn ', 'lfi', 'mélenchon', 'le pen', 'bardella',
  'budget', 'réforme', 'premier ministre', 'motion de censure', 'conseil des ministres', 'primaire', 'candidat', 'ps ', 'lr '];
$PARIS = ['paris', 'parisien', 'île-de-france', 'ile-de-france', 'francilien', 'arrondissement', 'seine-saint-denis',
  'hauts-de-seine', 'val-de-marne', 'essonne', 'yvelines', 'val-d\'oise', 'seine-et-marne', 'belleville', 'montmartre',
  'bastille', 'marais', 'saint-denis', 'boulogne', 'versailles', 'la défense'];

$items = [];
$vus = [];
$feeds = [
  ['https://www.francetvinfo.fr/france/ile-de-france.rss', 'franceinfo IDF', true],
  ['https://www.francetvinfo.fr/titres.rss', 'franceinfo', false],
];
foreach ($feeds as [$url, $src, $local]) {
  $x = lire($url);
  if (!$x) continue;
  $r = @simplexml_load_string($x, 'SimpleXMLElement', LIBXML_NOCDATA);
  if (!$r || !isset($r->channel->item)) continue;
  foreach ($r->channel->item as $it) {
    $t = trim(html_entity_decode(strip_tags((string)$it->title), ENT_QUOTES, 'UTF-8'));
    $l = trim((string)$it->link);
    if ($t === '' || !preg_match('#^https://#', $l) || isset($vus[$t])) continue;
    $T = ' ' . $t . ' ';
    $k = null;
    if (a($T, $URGENT) && ($local || a($T, $PARIS) || a($T, ['france']))) $k = 'urgent';
    elseif (a($T, $POLITIQUE)) continue;                 // la politique ne nous intéresse pas ici
    elseif (a($T, $TRAFIC)) $k = 'trafic';
    elseif (a($T, $METEO)) $k = 'meteo';
    elseif (a($T, $ATTENTION)) $k = 'attention';
    elseif (a($T, $SORTIR)) $k = 'sortir';
    elseif (mb_stripos($T, 'guerre') !== false) $k = 'monde';
    elseif ($local || a($T, $PARIS)) $k = 'paris';
    else continue;                                      // actu générale : on laisse au journal
    if (!$local && $k !== 'urgent' && $k !== 'monde' && !a($T, $PARIS) && $k !== 'meteo' && $k !== 'trafic') continue;
    $vus[$t] = 1;
    $items[] = ['t' => mb_substr($t, 0, 150), 's' => $src, 'u' => $l, 'k' => $k];
  }
}

// Sorties du moment : agenda ouvert de la Ville de Paris (« Que faire à Paris ? », licence ODbL)
$now = gmdate('Y-m-d\TH:i:s');
$q = 'https://opendata.paris.fr/api/explore/v2.1/catalog/datasets/que-faire-a-paris-/records?limit=40'
   . '&select=title,url,address_name,date_start,date_end'
   . '&where=' . rawurlencode("date_start <= '$now' and date_end >= '$now'");
$x = lire($q);
if ($x) {
  $j = json_decode($x, true);
  $ev = isset($j['results']) && is_array($j['results']) ? $j['results'] : [];
  shuffle($ev);
  $n = 0;
  foreach ($ev as $e) {
    $t = trim(html_entity_decode((string)($e['title'] ?? ''), ENT_QUOTES, 'UTF-8'));
    $u = (string)($e['url'] ?? '');
    if ($t === '' || !preg_match('#^https://#', $u)) continue;
    $lieu = trim((string)($e['address_name'] ?? ''));
    $items[] = ['t' => mb_substr($t . ($lieu ? ' · ' . $lieu : ''), 0, 150), 's' => 'Que faire à Paris', 'u' => $u, 'k' => 'sortir'];
    if (++$n >= 5) break;
  }
}

// Ordre : urgences d'abord, puis on mélange les catégories pour que ce soit vivant
$par = [];
foreach ($items as $i) $par[$i['k']][] = $i;
$out = $par['urgent'] ?? [];
$ordre = ['trafic', 'attention', 'sortir', 'meteo', 'paris', 'sortir', 'monde'];
$max = ['trafic' => 4, 'attention' => 4, 'sortir' => 5, 'meteo' => 2, 'paris' => 3, 'monde' => 1];
$pris = [];
for ($tour = 0; $tour < 6; $tour++) {
  foreach ($ordre as $k) {
    if (empty($par[$k])) continue;
    if (($pris[$k] ?? 0) >= $max[$k]) continue;
    $out[] = array_shift($par[$k]);
    $pris[$k] = ($pris[$k] ?? 0) + 1;
  }
}

$json = json_encode(['items' => $out, 'at' => date('c')], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
if ($out) { @file_put_contents($cache, $json); echo $json; exit; }
if (is_file($cache)) { readfile($cache); exit; }
echo $json;
