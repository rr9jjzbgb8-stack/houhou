<?php
// Houhou IA — phase 1 (texte). Relais sécurisé entre la page et OpenAI + Mapbox.
// Clés dans houhou-secrets (hors de www). Position arrondie (~100 m). Plafond en dollars, quotas, anti-abus.
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
header('X-Content-Type-Options: nosniff');
require __DIR__ . '/ia-commun.php';
$T0 = microtime(true);
$CFG = hh_config();
function sortir($x, $code = 200) { http_response_code($code); echo json_encode($x, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES); exit; }

$or = $_SERVER['HTTP_ORIGIN'] ?? '';
if ($or && $or !== $CFG['origine'] && $or !== str_replace('://', '://www.', $CFG['origine']) && !preg_match('#^http://(localhost|127\.0\.0\.1)(:\d+)?$#', $or)) sortir(['erreur' => 'origine'], 403);
if ($_SERVER['REQUEST_METHOD'] === 'GET') sortir(['configure' => $CFG['_pret'], 'version' => 'ia-2']);
if ($_SERVER['REQUEST_METHOD'] !== 'POST') sortir(['erreur' => 'methode'], 405);
if (!$CFG['_pret']) sortir(['configure' => false]);

// ---------- anti-robots : en-têtes attendus de la page Houhou
$app = preg_replace('/[^a-z0-9]/i', '', (string)($_SERVER['HTTP_X_HOUHOU_APPAREIL'] ?? ''));
if (strlen($app) < 10 || stripos($_SERVER['CONTENT_TYPE'] ?? '', 'application/json') === false) sortir(['erreur' => 'requete'], 400);
$brut = file_get_contents('php://input');
if (strlen($brut) > 12000) sortir(['erreur' => 'trop_long'], 413);
$in = json_decode($brut, true);
$q = trim(mb_substr((string)($in['q'] ?? ''), 0, 400));
if ($q === '') sortir(['erreur' => 'vide'], 400);

$D = hh_data(); $jour = date('Y-m-d'); $mois = date('Y-m');
$ip = hash('sha256', ($_SERVER['REMOTE_ADDR'] ?? '') . '|houhou');
$cle = hash('sha256', $app . '|' . $jour);
$fs = "$D/stats-$jour.json";
$refus = function ($type, $texte, $code = 200) use ($fs) {
  hh_maj($fs, function ($s) use ($type) { $s['refus'][$type] = ($s['refus'][$type] ?? 0) + 1; return $s; });
  sortir(['quota' => true, 'texte' => $texte], $code);
};

// ---------- vrai plafond financier (mois + jour)
$coutMois = hh_cout_mois($mois);
$stJ = hh_lire($fs); $coutJour = ($stJ['usd_openai'] ?? 0) + ($stJ['usd_mapbox'] ?? 0);
if ($coutMois >= $CFG['budget_mois_usd']) $refus('budget', "Houhou IA a atteint son budget du mois et fait une pause. La carte, les alertes et le SOS fonctionnent normalement.");
if ($coutJour >= $CFG['budget_mois_usd'] / 30 * 3) $refus('budget_jour', "Houhou IA a beaucoup travaillé aujourd'hui et se repose jusqu'à demain. La carte et le SOS restent disponibles.");

// ---------- limites par connexion (minute / heure)
$fl = "$D/limites.json"; $now = time();
$L = hh_maj($fl, function ($x) use ($ip, $now) {
  foreach ($x as $k => $v) $x[$k] = array_values(array_filter($v, fn($t) => $t > $now - 3600));
  $x = array_filter($x); $x[$ip][] = $now; return $x; });
$hist = $L[$ip] ?? [];
if (count(array_filter($hist, fn($t) => $t > $now - 60)) > $CFG['limite_minute_ip']) $refus('abus', 'Doucement, le hibou réfléchit ! Réessaie dans une minute.', 429);
if (count($hist) > $CFG['limite_heure_ip']) $refus('abus', 'Beaucoup de questions en peu de temps : le hibou fait une petite pause. Réessaie plus tard.', 429);

// ---------- quota par compte (formule) — avant Supabase, tout le monde est « gratuit »
$formule = 'gratuit';
$quota = (int)($CFG['quotas'][$formule] ?? 30);
$QQ = hh_maj("$D/quotas-$jour.json", function ($x) use ($cle) { $x[$cle] = ($x[$cle] ?? 0) + 1; return $x; });
foreach (glob("$D/quotas-*.json") ?: [] as $old) if (!str_ends_with($old, "$jour.json") && filemtime($old) < $now - 3 * 86400) @unlink($old);
if ($QQ[$cle] > $quota) $refus('quota', "Tu as utilisé tes $quota questions du jour. Le hibou se repose : à demain ! Les secours et le SOS restent disponibles.");

// ---------- une question à la fois par appareil, et nombre limité en même temps
$lkA = fopen("$D/en-cours-" . substr($cle, 0, 16) . '.lock', 'c');
if (!flock($lkA, LOCK_EX | LOCK_NB)) $refus('abus', 'Une question à la fois : le hibou répond à la précédente.', 429);
$slot = null;
for ($i = 0; $i < max(1, (int)$CFG['simultanes']); $i++) { $h = fopen("$D/creneau-$i.lock", 'c'); if (flock($h, LOCK_EX | LOCK_NB)) { $slot = $h; break; } fclose($h); }
if (!$slot) $refus('occupe', 'Houhou IA est très demandé à l\'instant. Réessaie dans quelques secondes.', 429);

// ---------- entrée nettoyée
$pos = null;
if (isset($in['pos'][0], $in['pos'][1]) && is_numeric($in['pos'][0]) && is_numeric($in['pos'][1])) $pos = [round((float)$in['pos'][0], 3), round((float)$in['pos'][1], 3)];
$lang = preg_replace('/[^a-zA-Z-]/', '', (string)($in['lang'] ?? 'fr')) ?: 'fr';
$passions = array_slice(array_map(fn($x) => preg_replace('/[^a-z]/', '', (string)$x), (array)($in['passions'] ?? [])), 0, 8);
$histo = [];
foreach (array_slice((array)($in['historique'] ?? []), -6) as $m) {
  $t = mb_substr(trim((string)($m['t'] ?? '')), 0, 500);
  if ($t !== '') $histo[] = ['role' => ($m['r'] ?? '') === 'ia' ? 'assistant' : 'user', 'content' => $t];
}
$ctx = [];
foreach (array_slice((array)($in['contexte']['alertes'] ?? []), 0, 25) as $a) {
  $ctx[] = ['type' => mb_substr((string)($a['type'] ?? ''), 0, 40), 'rue' => mb_substr((string)($a['rue'] ?? ''), 0, 60),
    'confirmations' => (int)($a['n'] ?? 0), 'statut' => ($a['n'] ?? 0) >= 3 ? 'signalement communautaire confirmé' : 'témoignage non vérifié',
    'il_y_a_min' => (int)($a['age'] ?? 0), 'demo' => !empty($a['demo'])];
}

// ---------- appels
$MB = ['recherche' => 0, 'isochrone' => 0, 'itineraire' => 0, 'matrice' => 0];
function http($url, $post = null, $hdr = []) {
  $c = curl_init($url);
  curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 25, CURLOPT_CONNECTTIMEOUT => 6, CURLOPT_HTTPHEADER => $hdr, CURLOPT_USERAGENT => 'Houhou-IA/2.0']);
  if ($post !== null) { curl_setopt($c, CURLOPT_POST, true); curl_setopt($c, CURLOPT_POSTFIELDS, $post); }
  $x = curl_exec($c); $code = curl_getinfo($c, CURLINFO_HTTP_CODE); curl_close($c);
  return [$code, $x ? json_decode($x, true) : null];
}
function mb($type, $path, $p) { global $CFG, $MB; $MB[$type] += ($type === 'matrice' ? max(1, $p['_n'] ?? 1) : 1); unset($p['_n']);
  $p['access_token'] = $CFG['mapbox_cle']; return http($CFG['mapbox_url'] . $path . '?' . http_build_query($p))[1]; }
function dist($a, $b) { $t = M_PI / 180; $x = ($b[0] - $a[0]) * $t * cos(($a[1] + $b[1]) / 2 * $t); $y = ($b[1] - $a[1]) * $t; return sqrt($x * $x + $y * $y) * 6371000; }
function dedans($p, $poly) { $in = false; $n = count($poly);
  for ($i = 0, $j = $n - 1; $i < $n; $j = $i++) { [$xi, $yi] = $poly[$i]; [$xj, $yj] = $poly[$j];
    if ((($yi > $p[1]) != ($yj > $p[1])) && ($p[0] < ($xj - $xi) * ($p[1] - $yi) / (($yj - $yi) ?: 1e-12) + $xi)) $in = !$in; }
  return $in; }

$OUT = ['lieux' => [], 'zone' => null, 'trajet' => null];
$PROF = ['marche' => 'walking', 'velo' => 'cycling', 'voiture' => 'driving-traffic'];
function outil_lieux($a) { global $pos, $OUT, $PROF, $lang;
  $lim = max(1, min(8, (int)($a['nombre'] ?? 6)));
  $p = ['q' => mb_substr((string)($a['recherche'] ?? ''), 0, 120), 'limit' => 10, 'language' => substr($lang, 0, 2), 'types' => 'poi'];
  if ($pos) $p['proximity'] = $pos[0] . ',' . $pos[1];
  $poly = null; $min = (int)($a['minutes_max'] ?? 0); $mode = $PROF[$a['mode'] ?? 'marche'] ?? 'walking';
  if ($min > 0 && $pos) {
    $iso = mb('isochrone', '/isochrone/v1/mapbox/' . ($mode === 'driving-traffic' ? 'driving' : $mode) . '/' . $pos[0] . ',' . $pos[1], ['contours_minutes' => min(60, $min), 'polygons' => 'true']);
    $g = $iso['features'][0]['geometry'] ?? null;
    if ($g && $g['type'] === 'Polygon') { $poly = $g['coordinates'][0]; $OUT['zone'] = $g;
      $xs = array_column($poly, 0); $ys = array_column($poly, 1); $p['bbox'] = min($xs) . ',' . min($ys) . ',' . max($xs) . ',' . max($ys); }
  }
  $r = mb('recherche', '/search/searchbox/v1/forward', $p);
  $L = [];
  foreach (($r['features'] ?? []) as $f) {
    $c = $f['geometry']['coordinates'] ?? null; if (!$c) continue;
    if ($poly && !dedans($c, $poly)) continue;
    $pr = $f['properties'] ?? [];
    $o = ['nom' => $pr['name'] ?? '', 'adresse' => $pr['address'] ?? ($pr['place_formatted'] ?? ''), 'categorie' => implode(', ', array_slice($pr['poi_category'] ?? [], 0, 2)),
      'lng' => $c[0], 'lat' => $c[1], 'distance_m' => $pos ? (int)round(dist($pos, $c)) : null];
    $L[] = $o; if (count($L) >= $lim) break;
  }
  $base = count($OUT['lieux']); foreach ($L as $k => $o) $L[$k]['n'] = $base + $k + 1;
  $OUT['lieux'] = array_merge($OUT['lieux'], $L);
  return ['resultats' => array_map(fn($o) => array_diff_key($o, ['lng' => 1, 'lat' => 1]), $L), 'zone_accessible' => $poly ? "$min min" : null,
    'note' => 'Données Mapbox réelles. Horaires inconnus : dire « horaires à vérifier ». Les numéros n servent à comparer_temps.'];
}
function outil_temps($a) { global $pos, $OUT, $PROF;
  if (!$pos || !$OUT['lieux']) return ['erreur' => 'chercher des lieux d\'abord, avec la position partagée'];
  $mode = $PROF[$a['mode'] ?? 'marche'] ?? 'walking';
  $sel = array_slice(array_values(array_filter($OUT['lieux'], fn($o) => in_array($o['n'], (array)($a['numeros'] ?? []), true))) ?: $OUT['lieux'], 0, 9);
  $coords = implode(';', array_merge([$pos[0] . ',' . $pos[1]], array_map(fn($o) => $o['lng'] . ',' . $o['lat'], $sel)));
  $m = mb('matrice', "/directions-matrix/v1/mapbox/$mode/$coords", ['sources' => '0', 'annotations' => 'duration,distance', '_n' => count($sel)]);
  $res = [];
  foreach ($sel as $k => $o) { $d = $m['durations'][0][$k + 1] ?? null; $min = $d !== null ? (int)round($d / 60) : null;
    foreach ($OUT['lieux'] as $j => $x) if ($x['n'] === $o['n']) $OUT['lieux'][$j]['minutes'] = $min;
    $res[] = ['n' => $o['n'], 'nom' => $o['nom'], 'minutes' => $min]; }
  return ['mode' => $a['mode'] ?? 'marche', 'temps' => $res];
}
function outil_trajet($a) { global $pos, $OUT, $PROF, $lang;
  $mode = $PROF[$a['mode'] ?? 'marche'] ?? 'walking';
  $p = ['q' => mb_substr((string)($a['destination'] ?? ''), 0, 120), 'limit' => 1, 'language' => substr($lang, 0, 2)];
  if ($pos) $p['proximity'] = $pos[0] . ',' . $pos[1];
  $r = mb('recherche', '/search/searchbox/v1/forward', $p); $f = $r['features'][0] ?? null;
  if (!$f) return ['erreur' => 'destination introuvable'];
  $c = $f['geometry']['coordinates']; $nom = $f['properties']['name'] ?? $p['q'];
  $OUT['trajet'] = ['nom' => $nom, 'lng' => $c[0], 'lat' => $c[1], 'mode' => $mode];
  if (!$pos) return ['destination' => $nom, 'duree' => 'inconnue (position non partagée)'];
  $d = mb('itineraire', "/directions/v5/mapbox/$mode/{$pos[0]},{$pos[1]};{$c[0]},{$c[1]}", ['overview' => 'false', 'alternatives' => 'false']);
  $rt = $d['routes'][0] ?? null;
  return ['destination' => $nom, 'duree_min' => $rt ? (int)round($rt['duration'] / 60) : null, 'distance_km' => $rt ? round($rt['distance'] / 1000, 1) : null,
    'note' => 'La page affiche les itinéraires et le guidage. Ne jamais dire qu\'un trajet est sans danger.'];
}
function outil_quartier($a) { global $ctx; return ['alertes' => $ctx, 'regle' => 'Ne rien inventer. Préciser confirmé / non vérifié. demo=true : exemple de démonstration.']; }

$S = fn($props, $req) => ['type' => 'object', 'additionalProperties' => false, 'required' => $req, 'properties' => $props ?: (object)[]];
$MODES = ['type' => 'string', 'enum' => ['marche', 'velo', 'voiture']];
$TOOLS = [
  ['type' => 'function', 'name' => 'chercher_lieux', 'strict' => true,
   'description' => 'Lieux réels autour de l\'utilisateur : commerces, restaurants, pharmacies, parkings, musées, monuments, jardins. minutes_max > 0 : seulement les lieux atteignables en ce temps.',
   'parameters' => $S(['recherche' => ['type' => 'string'], 'minutes_max' => ['type' => 'integer'], 'mode' => $MODES, 'nombre' => ['type' => 'integer']], ['recherche', 'minutes_max', 'mode', 'nombre'])],
  ['type' => 'function', 'name' => 'comparer_temps', 'strict' => true,
   'description' => 'Temps de trajet réels depuis l\'utilisateur vers des lieux déjà trouvés (numéros n). Utile pour comparer ou organiser un circuit.',
   'parameters' => $S(['numeros' => ['type' => 'array', 'items' => ['type' => 'integer']], 'mode' => $MODES], ['numeros', 'mode'])],
  ['type' => 'function', 'name' => 'preparer_trajet', 'strict' => true,
   'description' => 'Trouve une destination et estime la durée. La page affiche ensuite les itinéraires et un bouton pour partir.',
   'parameters' => $S(['destination' => ['type' => 'string'], 'mode' => $MODES], ['destination', 'mode'])],
  ['type' => 'function', 'name' => 'actualite_quartier', 'strict' => true,
   'description' => 'Alertes et signalements Houhou réellement présents autour de l\'utilisateur.', 'parameters' => $S([], [])],
];
$now = (new DateTime('now', new DateTimeZone('Europe/Paris')))->format('l j F Y, H:i');
$INSTR = "Tu es Houhou, le hibou de l'application Houhou : un compagnon de vie locale à Paris et en Île-de-France.
Ta personnalité : chaleureux, curieux, malin, rassurant et précis, avec une pointe d'humour de hibou (un « hou hou » de temps en temps, jamais lourd). Tu tutoies.
Adapte ton ton : ludique et enthousiaste pour les découvertes et les sorties ; factuel et calme pour les alertes ; sérieux et bref pour les urgences (aucune blague).
Réponds dans la langue de la question, en 1 à 4 phrases courtes, sans markdown. Les résultats s'affichent sur la carte avec des numéros : cite les noms, distances ou minutes, pas les adresses longues.
Date et heure à Paris : $now.
Règles absolues :
- Pour les lieux, trajets et le quartier, utilise les outils. N'invente jamais un commerce, un horaire, un incident ou un événement. Si une donnée manque, dis-le simplement.
- Distingue toujours : information officielle, signalement communautaire confirmé, témoignage non vérifié, exemple de démonstration.
- Une publicité n'est jamais présentée comme une recommandation ou le meilleur choix.
- Ne dis jamais qu'un trajet est sans danger ou garanti ; au mieux « aucune alerte connue pour l'instant ».
- Danger ou urgence : appeler le 112 (15, 17, 18) et utiliser le bouton SOS ; ne jamais encourager à intervenir soi-même.
- Ne décris jamais une personne par son origine, sa couleur de peau, sa religion ou son âge.
- Temps ou budget donnés par l'utilisateur : respecte-les (minutes_max, comparer_temps) et dis ce qui tient dedans.
" . ($passions ? 'Passions de l\'utilisateur (avec son accord) : ' . implode(', ', $passions) . ".\n" : '') . ($pos ? '' : "Position non partagée : propose de l'activer si nécessaire.\n");

$fort = mb_strlen($q) > 140 || preg_match('/organis|circuit|visite|programme|itin[ée]raire|compar|plusieurs|budget|heures?\b/iu', $q);
$modele = $fort ? $CFG['modele_fort'] : $CFG['modele_simple'];
$input = array_merge($histo, [['role' => 'user', 'content' => $q]]);
$texte = ''; $usage = ['in' => 0, 'out' => 0]; $err = null;
for ($tour = 0; $tour < 5; $tour++) {
  [$code, $R] = http($CFG['openai_url'], json_encode(['model' => $modele, 'instructions' => $INSTR, 'input' => $input, 'tools' => $TOOLS,
    'store' => false, 'include' => ['reasoning.encrypted_content'], 'reasoning' => ['effort' => 'low'], 'max_output_tokens' => 900], JSON_UNESCAPED_UNICODE),
    ['Content-Type: application/json', 'Authorization: Bearer ' . $CFG['openai_cle']]);
  if ($code !== 200 || !$R) { $err = $code ?: 'reseau'; break; }
  $usage['in'] += $R['usage']['input_tokens'] ?? 0; $usage['out'] += $R['usage']['output_tokens'] ?? 0;
  $appels = []; $texte = '';
  foreach (($R['output'] ?? []) as $it) {
    $input[] = $it;
    if (($it['type'] ?? '') === 'function_call') $appels[] = $it;
    if (($it['type'] ?? '') === 'message') foreach (($it['content'] ?? []) as $cc) if (($cc['type'] ?? '') === 'output_text') $texte .= $cc['text'];
  }
  if (!$appels) break;
  foreach ($appels as $ap) {
    $args = json_decode($ap['arguments'] ?? '{}', true) ?: [];
    $res = match ($ap['name']) { 'chercher_lieux' => outil_lieux($args), 'comparer_temps' => outil_temps($args), 'preparer_trajet' => outil_trajet($args), 'actualite_quartier' => outil_quartier($args), default => ['erreur' => 'outil inconnu'] };
    $input[] = ['type' => 'function_call_output', 'call_id' => $ap['call_id'], 'output' => json_encode($res, JSON_UNESCAPED_UNICODE)];
  }
}
// ---------- statistiques et coût réel
$px = $CFG['prix'][$modele] ?? [1, 5];
$usdAI = $usage['in'] / 1e6 * $px[0] + $usage['out'] / 1e6 * $px[1];
$usdMB = 0; foreach ($MB as $k => $n) $usdMB += $n * ($CFG['prix_mapbox'][$k] ?? 0.002);
$ms = (int)round((microtime(true) - $T0) * 1000);
hh_maj($fs, function ($s) use ($cle, $modele, $usage, $usdAI, $usdMB, $MB, $ms, $err) {
  $s['questions'] = ($s['questions'] ?? 0) + 1; $s['appareils'][substr($cle, 0, 12)] = 1;
  $s['openai'][$modele]['n'] = ($s['openai'][$modele]['n'] ?? 0) + 1;
  $s['openai'][$modele]['in'] = ($s['openai'][$modele]['in'] ?? 0) + $usage['in'];
  $s['openai'][$modele]['out'] = ($s['openai'][$modele]['out'] ?? 0) + $usage['out'];
  $s['usd_openai'] = ($s['usd_openai'] ?? 0) + $usdAI; $s['usd_mapbox'] = ($s['usd_mapbox'] ?? 0) + $usdMB;
  foreach ($MB as $k => $n) $s['mapbox'][$k] = ($s['mapbox'][$k] ?? 0) + $n;
  $s['ms_total'] = ($s['ms_total'] ?? 0) + $ms;
  if ($err !== null) $s['erreurs'][(string)$err] = ($s['erreurs'][(string)$err] ?? 0) + 1;
  return $s; });
flock($slot, LOCK_UN); flock($lkA, LOCK_UN);

if ($err !== null && $texte === '') sortir(['configure' => true, 'erreur' => 'ia_indisponible', 'texte' => "Le hibou n'arrive pas à réfléchir pour l'instant. Réessaie dans un moment : la carte, les alertes et le SOS fonctionnent normalement."]);
sortir(['configure' => true, 'texte' => trim($texte) ?: 'Je n\'ai pas trouvé de réponse fiable.', 'lieux' => array_slice($OUT['lieux'], 0, 10),
  'zone' => $OUT['zone'], 'trajet' => $OUT['trajet'], 'modele' => $modele]);
