<?php
// Houhou IA — phase 1 (texte). Relais sécurisé entre la page et OpenAI + Mapbox.
// Les clés restent sur le serveur (ia-config.php), jamais dans la page.
// Positions arrondies (~100 m) avant d'être envoyées à l'IA. Quotas par appareil et plafond global par jour.
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
header('X-Content-Type-Options: nosniff');

// ---------- configuration (hors du dossier web si possible)
$CFG = ['openai_cle' => '', 'mapbox_cle' => '', 'modele_simple' => 'gpt-5.4-nano', 'modele_fort' => 'gpt-5.4-mini',
  'quota_jour_appareil' => 30, 'plafond_jour_global' => 2000, 'openai_url' => 'https://api.openai.com/v1/responses',
  'mapbox_url' => 'https://api.mapbox.com', 'origine' => 'https://houhou.app'];
foreach ([dirname(__DIR__, 2) . '/houhou-secrets/ia-config.php', dirname(__DIR__) . '/houhou-secrets/ia-config.php', __DIR__ . '/ia-config.php'] as $f) {
  if (is_file($f)) { $c = include $f; if (is_array($c)) $CFG = array_merge($CFG, $c); break; }
}
$PRET = strlen($CFG['openai_cle']) > 20 && strlen($CFG['mapbox_cle']) > 20 && strpos($CFG['openai_cle'] . $CFG['mapbox_cle'], 'COLLE_ICI') === false;
function sortir($x, $code = 200) { http_response_code($code); echo json_encode($x, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES); exit; }

// même origine seulement (la page houhou.app)
$or = $_SERVER['HTTP_ORIGIN'] ?? '';
if ($or && $or !== $CFG['origine'] && $or !== str_replace('://', '://www.', $CFG['origine']) && !preg_match('#^http://(localhost|127\.0\.0\.1)(:\d+)?$#', $or)) sortir(['erreur' => 'origine'], 403);

if ($_SERVER['REQUEST_METHOD'] === 'GET') sortir(['configure' => $PRET, 'version' => 'ia-1']);
if ($_SERVER['REQUEST_METHOD'] !== 'POST') sortir(['erreur' => 'methode'], 405);
if (!$PRET) sortir(['configure' => false]);

$brut = file_get_contents('php://input');
if (strlen($brut) > 12000) sortir(['erreur' => 'trop_long'], 413);
$in = json_decode($brut, true);
$q = trim(mb_substr((string)($in['q'] ?? ''), 0, 400));
if ($q === '') sortir(['erreur' => 'vide'], 400);

// ---------- quotas (fichiers dans ia-data, protégé par .htaccess)
$D = __DIR__ . '/ia-data';
if (!is_dir($D)) { @mkdir($D, 0750); @file_put_contents("$D/.htaccess", "Require all denied\nDeny from all\n"); }
$jour = date('Y-m-d');
$app = preg_replace('/[^a-z0-9]/i', '', (string)($_SERVER['HTTP_X_HOUHOU_APPAREIL'] ?? ''));
$cle = hash('sha256', ($app ?: 'x') . '|' . ($_SERVER['REMOTE_ADDR'] ?? '') . '|' . $jour);
$fq = "$D/quotas-$jour.json";
$h = fopen($fq, 'c+'); flock($h, LOCK_EX);
$Q = json_decode(stream_get_contents($h) ?: '{}', true) ?: [];
$Q['_total'] = ($Q['_total'] ?? 0) + 1; $Q[$cle] = ($Q[$cle] ?? 0) + 1;
$depasse = $Q[$cle] > $CFG['quota_jour_appareil'] ? 'appareil' : ($Q['_total'] > $CFG['plafond_jour_global'] ? 'global' : '');
ftruncate($h, 0); rewind($h); fwrite($h, json_encode($Q)); flock($h, LOCK_UN); fclose($h);
foreach (glob("$D/quotas-*.json") as $old) if ($old !== $fq && filemtime($old) < time() - 3 * 86400) @unlink($old);
if ($depasse === 'appareil') sortir(['quota' => true, 'texte' => "Tu as utilisé tes {$CFG['quota_jour_appareil']} questions du jour. Le hibou se repose : à demain ! Les secours et le SOS restent disponibles."]);
if ($depasse === 'global') sortir(['quota' => true, 'texte' => "Houhou IA est très demandé aujourd'hui et fait une pause. La carte, les alertes et le SOS fonctionnent normalement."]);

// ---------- entrée nettoyée
$pos = null;
if (isset($in['pos'][0], $in['pos'][1]) && is_numeric($in['pos'][0]) && is_numeric($in['pos'][1])) {
  $pos = [round((float)$in['pos'][0], 3), round((float)$in['pos'][1], 3)]; // ~100 m
}
$lang = preg_replace('/[^a-zA-Z-]/', '', (string)($in['lang'] ?? 'fr')) ?: 'fr';
$passions = array_slice(array_map(fn($x) => preg_replace('/[^a-z]/', '', (string)$x), (array)($in['passions'] ?? [])), 0, 8);
$hist = [];
foreach (array_slice((array)($in['historique'] ?? []), -6) as $m) {
  $r = ($m['r'] ?? '') === 'ia' ? 'assistant' : 'user';
  $t = mb_substr(trim((string)($m['t'] ?? '')), 0, 500);
  if ($t !== '') $hist[] = ['role' => $r, 'content' => $t];
}
$ctx = [];
foreach (array_slice((array)($in['contexte']['alertes'] ?? []), 0, 25) as $a) {
  $ctx[] = ['type' => mb_substr((string)($a['type'] ?? ''), 0, 40), 'rue' => mb_substr((string)($a['rue'] ?? ''), 0, 60),
    'confirmations' => (int)($a['n'] ?? 0), 'statut' => ($a['n'] ?? 0) >= 3 ? 'signalement communautaire confirmé' : 'témoignage non vérifié',
    'il_y_a_min' => (int)($a['age'] ?? 0), 'demo' => !empty($a['demo'])];
}

// ---------- appels HTTP
function http($url, $post = null, $hdr = []) {
  $c = curl_init($url);
  curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 25, CURLOPT_CONNECTTIMEOUT => 6,
    CURLOPT_HTTPHEADER => $hdr, CURLOPT_USERAGENT => 'Houhou-IA/1.0']);
  if ($post !== null) { curl_setopt($c, CURLOPT_POST, true); curl_setopt($c, CURLOPT_POSTFIELDS, $post); }
  $x = curl_exec($c); $code = curl_getinfo($c, CURLINFO_HTTP_CODE); curl_close($c);
  return [$code, $x ? json_decode($x, true) : null];
}
function mb($path, $p) { global $CFG; $p['access_token'] = $CFG['mapbox_cle'];
  return http($CFG['mapbox_url'] . $path . '?' . http_build_query($p))[1]; }
function dist($a, $b) { $t = M_PI / 180; $x = ($b[0] - $a[0]) * $t * cos(($a[1] + $b[1]) / 2 * $t); $y = ($b[1] - $a[1]) * $t; return sqrt($x * $x + $y * $y) * 6371000; }
function dedans($p, $poly) { $in = false; $n = count($poly);
  for ($i = 0, $j = $n - 1; $i < $n; $j = $i++) { [$xi, $yi] = $poly[$i]; [$xj, $yj] = $poly[$j];
    if ((($yi > $p[1]) != ($yj > $p[1])) && ($p[0] < ($xj - $xi) * ($p[1] - $yi) / (($yj - $yi) ?: 1e-12) + $xi)) $in = !$in; }
  return $in; }

// ---------- outils donnés à l'IA (accès limité, lecture seule)
$OUT = ['lieux' => [], 'zone' => null, 'trajet' => null];
$PROF = ['marche' => 'walking', 'velo' => 'cycling', 'voiture' => 'driving-traffic'];
function outil_lieux($a) { global $pos, $OUT, $PROF, $lang;
  $lim = max(1, min(8, (int)($a['nombre'] ?? 6)));
  $p = ['q' => mb_substr((string)($a['recherche'] ?? ''), 0, 120), 'limit' => 10, 'language' => substr($lang, 0, 2), 'types' => 'poi'];
  if ($pos) $p['proximity'] = $pos[0] . ',' . $pos[1];
  $poly = null; $min = (int)($a['minutes_max'] ?? 0); $mode = $PROF[$a['mode'] ?? 'marche'] ?? 'walking';
  if ($min > 0 && $pos) {
    $iso = mb('/isochrone/v1/mapbox/' . ($mode === 'driving-traffic' ? 'driving' : $mode) . '/' . $pos[0] . ',' . $pos[1], ['contours_minutes' => min(60, $min), 'polygons' => 'true']);
    $g = $iso['features'][0]['geometry'] ?? null;
    if ($g && $g['type'] === 'Polygon') { $poly = $g['coordinates'][0]; $OUT['zone'] = $g;
      $xs = array_column($poly, 0); $ys = array_column($poly, 1); $p['bbox'] = min($xs) . ',' . min($ys) . ',' . max($xs) . ',' . max($ys); }
  }
  $r = mb('/search/searchbox/v1/forward', $p);
  $L = [];
  foreach (($r['features'] ?? []) as $f) {
    $c = $f['geometry']['coordinates'] ?? null; if (!$c) continue;
    if ($poly && !dedans($c, $poly)) continue;
    $pr = $f['properties'] ?? [];
    $o = ['nom' => $pr['name'] ?? '', 'adresse' => $pr['address'] ?? ($pr['place_formatted'] ?? ''), 'categorie' => implode(', ', array_slice($pr['poi_category'] ?? [], 0, 2)),
      'lng' => $c[0], 'lat' => $c[1], 'distance_m' => $pos ? (int)round(dist($pos, $c)) : null];
    if (!empty($pr['metadata']['open_hours'])) $o['horaires_connus'] = true;
    $L[] = $o; if (count($L) >= $lim) break;
  }
  $OUT['lieux'] = array_merge($OUT['lieux'], $L);
  return ['resultats' => array_map(fn($o) => array_diff_key($o, ['lng' => 1, 'lat' => 1]), $L), 'zone_accessible' => $poly ? "$min min" : null,
    'note' => 'Données Mapbox. Ne pas inventer d\'horaires : dire « horaires à vérifier » si inconnus.'];
}
function outil_trajet($a) { global $pos, $OUT, $PROF, $lang;
  $mode = $PROF[$a['mode'] ?? 'marche'] ?? 'walking';
  $p = ['q' => mb_substr((string)($a['destination'] ?? ''), 0, 120), 'limit' => 1, 'language' => substr($lang, 0, 2)];
  if ($pos) $p['proximity'] = $pos[0] . ',' . $pos[1];
  $r = mb('/search/searchbox/v1/forward', $p); $f = $r['features'][0] ?? null;
  if (!$f) return ['erreur' => 'destination introuvable'];
  $c = $f['geometry']['coordinates']; $nom = $f['properties']['name'] ?? $p['q'];
  $OUT['trajet'] = ['nom' => $nom, 'lng' => $c[0], 'lat' => $c[1], 'mode' => $mode];
  if (!$pos) return ['destination' => $nom, 'duree' => 'inconnue (position non partagée)'];
  $d = mb("/directions/v5/mapbox/$mode/{$pos[0]},{$pos[1]};{$c[0]},{$c[1]}", ['overview' => 'false', 'alternatives' => 'false']);
  $rt = $d['routes'][0] ?? null;
  return ['destination' => $nom, 'adresse' => $f['properties']['full_address'] ?? '', 'duree_min' => $rt ? (int)round($rt['duration'] / 60) : null,
    'distance_km' => $rt ? round($rt['distance'] / 1000, 1) : null, 'note' => 'La page affichera les itinéraires détaillés et le guidage.'];
}
function outil_quartier($a) { global $ctx; return ['alertes' => $ctx, 'regle' => 'Ne rien inventer. Préciser confirmé / non vérifié. Les éléments demo=true sont des exemples de démonstration.']; }

$TOOLS = [
  ['type' => 'function', 'name' => 'chercher_lieux', 'strict' => true,
   'description' => 'Cherche des lieux réels autour de l\'utilisateur (commerces, restaurants, pharmacies, parkings, musées, jardins, monuments). minutes_max > 0 limite aux lieux atteignables en ce temps (isochrone).',
   'parameters' => ['type' => 'object', 'additionalProperties' => false, 'required' => ['recherche', 'minutes_max', 'mode', 'nombre'],
     'properties' => ['recherche' => ['type' => 'string'], 'minutes_max' => ['type' => 'integer'], 'mode' => ['type' => 'string', 'enum' => ['marche', 'velo', 'voiture']], 'nombre' => ['type' => 'integer']]]],
  ['type' => 'function', 'name' => 'preparer_trajet', 'strict' => true,
   'description' => 'Trouve une destination et estime la durée depuis la position (arrondie) de l\'utilisateur. La page affiche ensuite les itinéraires.',
   'parameters' => ['type' => 'object', 'additionalProperties' => false, 'required' => ['destination', 'mode'],
     'properties' => ['destination' => ['type' => 'string'], 'mode' => ['type' => 'string', 'enum' => ['marche', 'velo', 'voiture']]]]],
  ['type' => 'function', 'name' => 'actualite_quartier', 'strict' => true,
   'description' => 'Renvoie les alertes et signalements Houhou réellement présents autour de l\'utilisateur.',
   'parameters' => ['type' => 'object', 'additionalProperties' => false, 'required' => [], 'properties' => (object)[]]],
];
$now = (new DateTime('now', new DateTimeZone('Europe/Paris')))->format('l j F Y, H:i');
$INSTR = "Tu es Houhou, le hibou de l'application Houhou : un compagnon de vie locale (Paris et Île-de-France), chaleureux, simple et précis. Tutoie l'utilisateur. Réponds dans la langue de sa question, en 1 à 4 phrases courtes, sans markdown.
Date et heure à Paris : $now.
Règles :
- Utilise les outils pour toute information sur des lieux, des trajets ou le quartier. N'invente jamais un lieu, un horaire, un événement ou une alerte. Si une donnée manque, dis-le.
- Pour le quartier, distingue toujours : information officielle, signalement communautaire confirmé, témoignage non vérifié. Signale quand ce sont des exemples de démonstration.
- Contenus sponsorisés : jamais présentés comme les meilleurs résultats.
- Danger ou urgence : dis d'appeler le 112 (ou 15, 17, 18) et d'utiliser le bouton SOS. N'encourage jamais à intervenir soi-même.
- Ne décris jamais une personne par son origine, sa couleur de peau, sa religion ou son âge.
- Les résultats s'affichent sur la carte : ne recopie pas d'adresses longues, cite les noms et distances.
" . ($passions ? 'Passions de l\'utilisateur (avec son accord) : ' . implode(', ', $passions) . ".\n" : '') . ($pos ? '' : "Position non partagée : demande-la si nécessaire.\n");

$fort = mb_strlen($q) > 140 || preg_match('/organis|circuit|visite|programme|itin[ée]raire|compar|plusieurs|heures?\b/iu', $q);
$modele = $fort ? $CFG['modele_fort'] : $CFG['modele_simple'];
$input = array_merge($hist, [['role' => 'user', 'content' => $q]]);
$texte = ''; $usage = ['in' => 0, 'out' => 0]; $err = null;
for ($tour = 0; $tour < 4; $tour++) {
  [$code, $R] = http($CFG['openai_url'], json_encode(['model' => $modele, 'instructions' => $INSTR, 'input' => $input, 'tools' => $TOOLS,
    'store' => false, 'include' => ['reasoning.encrypted_content'], 'reasoning' => ['effort' => 'low'], 'max_output_tokens' => 900], JSON_UNESCAPED_UNICODE),
    ['Content-Type: application/json', 'Authorization: Bearer ' . $CFG['openai_cle']]);
  if ($code !== 200 || !$R) { $err = $code; break; }
  $usage['in'] += $R['usage']['input_tokens'] ?? 0; $usage['out'] += $R['usage']['output_tokens'] ?? 0;
  $appels = [];
  foreach (($R['output'] ?? []) as $it) {
    $input[] = $it;
    if (($it['type'] ?? '') === 'function_call') $appels[] = $it;
    if (($it['type'] ?? '') === 'message') foreach (($it['content'] ?? []) as $cc) if (($cc['type'] ?? '') === 'output_text') $texte .= $cc['text'];
  }
  if (!$appels) break;
  foreach ($appels as $ap) {
    $args = json_decode($ap['arguments'] ?? '{}', true) ?: [];
    $res = match ($ap['name']) { 'chercher_lieux' => outil_lieux($args), 'preparer_trajet' => outil_trajet($args), 'actualite_quartier' => outil_quartier($args), default => ['erreur' => 'outil inconnu'] };
    $input[] = ['type' => 'function_call_output', 'call_id' => $ap['call_id'], 'output' => json_encode($res, JSON_UNESCAPED_UNICODE)];
  }
  $texte = '';
}
// suivi de consommation (tokens par mois), lisible par Hakim via FTP
$fc = "$D/conso-" . date('Y-m') . '.json';
$C = is_file($fc) ? (json_decode(file_get_contents($fc), true) ?: []) : [];
$C[$modele]['demandes'] = ($C[$modele]['demandes'] ?? 0) + 1;
$C[$modele]['tokens_entree'] = ($C[$modele]['tokens_entree'] ?? 0) + $usage['in'];
$C[$modele]['tokens_sortie'] = ($C[$modele]['tokens_sortie'] ?? 0) + $usage['out'];
@file_put_contents($fc, json_encode($C, JSON_PRETTY_PRINT));

if ($err !== null && $texte === '') sortir(['configure' => true, 'erreur' => 'ia_indisponible', 'texte' => "Le hibou n'arrive pas à réfléchir pour l'instant. Réessaie dans un moment : la carte, les alertes et le SOS fonctionnent normalement."]);
sortir(['configure' => true, 'texte' => trim($texte) ?: 'Je n\'ai pas trouvé de réponse fiable.', 'lieux' => array_slice($OUT['lieux'], 0, 10),
  'zone' => $OUT['zone'], 'trajet' => $OUT['trajet'], 'modele' => $modele]);
