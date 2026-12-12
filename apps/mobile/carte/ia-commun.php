<?php
// Houhou IA — partie commune (configuration, secrets hors de www, statistiques, plafonds).
// Ce fichier n'affiche rien s'il est ouvert directement.
if (realpath($_SERVER['SCRIPT_FILENAME'] ?? '') === realpath(__FILE__)) { http_response_code(404); exit; }

date_default_timezone_set('Europe/Paris');
function hh_mois_fr($ym = null) { $m = ['janvier','février','mars','avril','mai','juin','juillet','août','septembre','octobre','novembre','décembre']; [$y, $n] = explode('-', $ym ?: date('Y-m')); return $m[(int)$n - 1] . ' ' . $y; }
// Dossier des secrets : À CÔTÉ de « www », jamais dedans. (carte -> www -> dossier personnel)
function hh_secrets() {
  $env = getenv('HOUHOU_SECRETS');            // seulement pour les tests
  return $env ?: dirname(__DIR__, 2) . '/houhou-secrets';
}
function hh_config() {
  $CFG = [
    'openai_cle' => '', 'mapbox_cle' => '', 'admin_hash' => '',
    'modele_simple' => 'gpt-5.4-nano', 'modele_fort' => 'gpt-5.4-mini',
    // prix en dollars par million de tokens (à mettre à jour si OpenAI change ses tarifs)
    'prix' => ['gpt-5.4-nano' => [0.20, 1.25], 'gpt-5.4-mini' => [0.75, 4.50]],
    // estimation maximale Mapbox par appel, sans compter la part gratuite (dollars)
    'prix_mapbox' => ['recherche' => 0.001, 'isochrone' => 0.002, 'itineraire' => 0.002, 'matrice' => 0.002],
    'budget_mois_usd' => 20,                  // VRAI plafond : au-delà, l'IA se met en pause jusqu'au mois suivant
    'quotas' => ['gratuit' => 30, 'plus' => 100, 'famille' => 150, 'pro' => 300], // questions / jour / compte
    'limite_minute_ip' => 8, 'limite_heure_ip' => 60, 'simultanes' => 4,
    'openai_url' => 'https://api.openai.com/v1/responses', 'mapbox_url' => 'https://api.mapbox.com',
    'origine' => 'https://houhou.app',
  ];
  $f = hh_secrets() . '/ia-config.php';
  if (is_file($f)) { $c = include $f; if (is_array($c)) $CFG = array_replace_recursive($CFG, $c); }
  $CFG['_fichier'] = $f;
  $CFG['_pret'] = strlen($CFG['openai_cle']) > 20 && strlen($CFG['mapbox_cle']) > 20 && strpos($CFG['openai_cle'] . $CFG['mapbox_cle'], 'COLLE_ICI') === false;
  return $CFG;
}
function hh_data() { $d = hh_secrets() . '/ia-data'; if (!is_dir($d)) @mkdir($d, 0700, true); return $d; }
// lecture/écriture JSON avec verrou
function hh_maj($fichier, callable $fn) {
  $h = @fopen($fichier, 'c+'); if (!$h) return $fn([]);
  flock($h, LOCK_EX); $x = json_decode(stream_get_contents($h) ?: '{}', true) ?: [];
  $x = $fn($x); ftruncate($h, 0); rewind($h); fwrite($h, json_encode($x)); fflush($h); flock($h, LOCK_UN); fclose($h);
  @chmod($fichier, 0600); return $x;
}
function hh_lire($fichier) { return is_file($fichier) ? (json_decode(file_get_contents($fichier), true) ?: []) : []; }
function hh_cout_mois($mois = null) { $mois = $mois ?: date('Y-m'); $t = 0;
  foreach (glob(hh_data() . "/stats-$mois-*.json") ?: [] as $f) { $s = hh_lire($f); $t += ($s['usd_openai'] ?? 0) + ($s['usd_mapbox'] ?? 0); }
  return $t; }
// droits : le fichier de clés ne doit être lisible que par le propriétaire
function hh_droits_ok($f) { if (!is_file($f)) return null; return (fileperms($f) & 0077) === 0; }
