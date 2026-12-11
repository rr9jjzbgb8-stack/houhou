<?php
// Houhou : bandeau d'infos. Lit les titres publics de franceinfo et les renvoie en JSON.
// Garde une copie 10 minutes pour ne pas solliciter les sources à chaque visite.
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: public, max-age=300');

$cache = __DIR__ . '/actu-cache.json';
if (is_file($cache) && time() - filemtime($cache) < 600) { readfile($cache); exit; }

$feeds = [
  ['https://www.francetvinfo.fr/titres.rss', 'franceinfo'],
  ['https://www.francetvinfo.fr/france/ile-de-france.rss', 'franceinfo · Île-de-France'],
];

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

$out = []; $vus = [];
foreach ($feeds as [$url, $src]) {
  $x = lire($url);
  if (!$x) continue;
  $r = @simplexml_load_string($x, 'SimpleXMLElement', LIBXML_NOCDATA);
  if (!$r || !isset($r->channel->item)) continue;
  $n = 0;
  foreach ($r->channel->item as $it) {
    $t = trim(html_entity_decode(strip_tags((string)$it->title), ENT_QUOTES, 'UTF-8'));
    $l = trim((string)$it->link);
    if ($t === '' || !preg_match('#^https://#', $l) || isset($vus[$t])) continue;
    $vus[$t] = 1;
    $out[] = ['t' => mb_substr($t, 0, 160), 's' => $src, 'u' => $l];
    if (++$n >= 8) break;
  }
}

$json = json_encode(['items' => $out, 'at' => date('c')], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
if ($out) { @file_put_contents($cache, $json); echo $json; exit; }
if (is_file($cache)) { readfile($cache); exit; }
echo $json;
