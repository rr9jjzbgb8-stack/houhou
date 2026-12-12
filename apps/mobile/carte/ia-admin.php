<?php
// Houhou IA — tableau de bord administrateur (réservé à Hakim, mot de passe choisi à l'installation).
require __DIR__ . '/ia-commun.php';
header('Cache-Control: no-store'); header('X-Robots-Tag: noindex'); header('X-Frame-Options: DENY');
header("Content-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; form-action 'self'");
session_set_cookie_params(['lifetime' => 0, 'path' => '/', 'secure' => !empty($_SERVER['HTTPS']), 'httponly' => true, 'samesite' => 'Strict']);
session_name('houhou_admin'); session_start();
$CFG = hh_config(); $D = hh_data();
$h = fn($x) => htmlspecialchars((string)$x, ENT_QUOTES);
function page($corps) { echo '<!doctype html><html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex"><title>Houhou IA · tableau de bord</title><style>
body{margin:0;background:#1B1650;color:#fff;font:15px/1.4 ui-rounded,system-ui,-apple-system,sans-serif;padding:18px 14px 40px}h1{font-size:23px;margin:0 0 4px}h2{font-size:13px;letter-spacing:1px;color:#C9BFFF;margin:18px 2px 8px}
.g{display:grid;grid-template-columns:1fr 1fr;gap:9px}.k{background:#2A2458;border-radius:16px;padding:12px}.k b{display:block;font-size:22px}.k small{color:#C9BFFF}
.bar{height:12px;border-radius:9px;background:#ffffff22;overflow:hidden;margin-top:6px}.bar i{display:block;height:100%;background:#5BE3A6}.bar i.w{background:#F7C548}.bar i.r{background:#FF6B78}
table{width:100%;border-collapse:collapse;font-size:13px}td,th{padding:6px 4px;border-bottom:1px solid #ffffff1a;text-align:right}td:first-child,th:first-child{text-align:left}
.al{border-radius:14px;padding:10px 12px;margin-top:8px;font-weight:700}.al.r{background:#5A1A2A}.al.w{background:#4A3A10}.al.ok{background:#123F33}
input{width:100%;box-sizing:border-box;height:50px;border:0;border-radius:14px;padding:0 14px;font-size:16px}button{width:100%;height:52px;border:0;border-radius:16px;background:#F7C548;color:#2E1A4A;font:700 17px ui-rounded,system-ui,sans-serif;margin-top:12px}
a{color:#F7C548}small{color:#C9BFFF}</style></head><body>' . $corps . '</body></html>'; exit; }

if (!$CFG['_pret'] || !$CFG['admin_hash']) page('<h1>🦉 Houhou IA</h1><p>Pas encore installé. Utilise d\'abord la page d\'installation.</p>');
if (isset($_GET['sortir'])) { $_SESSION = []; session_destroy(); header('Location: ia-admin.php'); exit; }

// connexion, avec blocage après 5 échecs en 15 minutes
if (empty($_SESSION['ok'])) {
  $ip = hash('sha256', ($_SERVER['REMOTE_ADDR'] ?? '') . '|adm'); $fe = "$D/admin-echecs.json"; $now = time();
  $E = hh_lire($fe); $ech = array_filter($E[$ip] ?? [], fn($t) => $t > $now - 900);
  if (count($ech) >= 5) page('<h1>🔒 Bloqué 15 minutes</h1><p>Trop d\'essais de mot de passe.</p>');
  $msg = '';
  if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    if (password_verify((string)($_POST['mdp'] ?? ''), $CFG['admin_hash'])) { session_regenerate_id(true); $_SESSION['ok'] = 1; header('Location: ia-admin.php'); exit; }
    hh_maj($fe, function ($x) use ($ip, $now) { $x[$ip][] = $now; return $x; }); $msg = '<p style="color:#FF8A95">Mot de passe incorrect.</p>';
  }
  page('<h1>🦉 Tableau de bord Houhou IA</h1>' . $msg . '<form method="post"><input name="mdp" type="password" placeholder="Mot de passe" autocomplete="current-password" required><button>Entrer</button></form>');
}

// ---------- chiffres
$mois = date('Y-m'); $jours = [];
foreach (glob("$D/stats-$mois-*.json") ?: [] as $f) $jours[substr(basename($f, '.json'), 6)] = hh_lire($f);
krsort($jours);
$tot = ['q' => 0, 'ai' => 0, 'mb' => 0, 'ms' => 0, 'err' => 0, 'refus' => [], 'mbx' => [], 'mod' => [], 'app' => []];
foreach ($jours as $s) {
  $tot['q'] += $s['questions'] ?? 0; $tot['ai'] += $s['usd_openai'] ?? 0; $tot['mb'] += $s['usd_mapbox'] ?? 0; $tot['ms'] += $s['ms_total'] ?? 0;
  $tot['err'] += array_sum($s['erreurs'] ?? []); $tot['app'] += $s['appareils'] ?? [];
  foreach (($s['refus'] ?? []) as $k => $n) $tot['refus'][$k] = ($tot['refus'][$k] ?? 0) + $n;
  foreach (($s['mapbox'] ?? []) as $k => $n) $tot['mbx'][$k] = ($tot['mbx'][$k] ?? 0) + $n;
  foreach (($s['openai'] ?? []) as $m => $v) foreach ($v as $k => $n) $tot['mod'][$m][$k] = ($tot['mod'][$m][$k] ?? 0) + $n;
}
$auj = $jours[date('Y-m-d')] ?? [];
$coutAuj = ($auj['usd_openai'] ?? 0) + ($auj['usd_mapbox'] ?? 0);
$cout = $tot['ai'] + $tot['mb']; $bud = (float)$CFG['budget_mois_usd']; $pc = $bud ? min(100, $cout / $bud * 100) : 0;
$nu = count($tot['app']); $parU = $nu ? $cout / $nu : 0; $moy = $tot['q'] ? $tot['ms'] / $tot['q'] / 1000 : 0;
$d = fn($x) => number_format($x, $x < 1 ? 4 : 2, ',', ' ') . ' $';
$al = $pc >= 100 ? '<div class="al r">🛑 Budget du mois atteint : Houhou IA est en pause.</div>' : ($pc >= 80 ? '<div class="al r">⚠️ 80 % du budget du mois utilisé.</div>' : ($pc >= 50 ? '<div class="al w">ℹ️ La moitié du budget du mois est utilisée.</div>' : '<div class="al ok">✅ Budget sous contrôle.</div>'));
if ($coutAuj >= $bud / 30 * 3) $al .= '<div class="al w">⏸️ Plafond du jour atteint : reprise demain.</div>';
// sécurité
$f = $CFG['_fichier']; $droits = hh_droits_ok($f); $dr = realpath($_SERVER['DOCUMENT_ROOT'] ?? '') ?: '';
$horsWww = $dr && strpos(realpath(hh_secrets()) ?: '', $dr) !== 0;
$inst = is_file(__DIR__ . '/ia-installer.php');
$sec = '<div class="al ' . ($horsWww ? 'ok' : 'r') . '">' . ($horsWww ? '✅ Clés rangées hors de www' : '⚠️ Les clés semblent dans la partie publique') . '</div>'
  . '<div class="al ' . ($droits ? 'ok' : 'w') . '">' . ($droits ? '✅ Fichier des clés lisible par toi seul' : '⚠️ Droits du fichier des clés à corriger (600)') . '</div>'
  . ($inst ? '<div class="al r">⚠️ Supprime ia-installer.php dans FE File Explorer</div>' : '')
  . '<div class="al ' . (function_exists('curl_init') ? 'ok' : 'r') . '">' . (function_exists('curl_init') ? '✅ PHP curl disponible' : '⚠️ PHP curl manquant') . '</div>';
$rows = '';
foreach (array_slice($jours, 0, 14, true) as $j => $s) $rows .= '<tr><td>' . $h($j) . '</td><td>' . ($s['questions'] ?? 0) . '</td><td>' . count($s['appareils'] ?? []) . '</td><td>' . $d(($s['usd_openai'] ?? 0) + ($s['usd_mapbox'] ?? 0)) . '</td><td>' . array_sum($s['erreurs'] ?? []) . '</td></tr>';
$mods = ''; foreach ($tot['mod'] as $m => $v) $mods .= '<tr><td>' . $h($m) . '</td><td>' . ($v['n'] ?? 0) . '</td><td>' . number_format($v['in'] ?? 0, 0, ',', ' ') . '</td><td>' . number_format($v['out'] ?? 0, 0, ',', ' ') . '</td></tr>';
$ref = []; foreach (['quota' => 'quota du jour', 'budget' => 'budget du mois', 'budget_jour' => 'plafond du jour', 'abus' => 'anti-abus', 'occupe' => 'trop de demandes simultanées'] as $k => $l) $ref[] = $l . ' : ' . ($tot['refus'][$k] ?? 0);
page('<h1>🦉 Houhou IA · ' . $h(hh_mois_fr()) . '</h1><p><small>Mis à jour à ' . date('H:i') . ' · <a href="ia-admin.php">actualiser</a> · <a href="?sortir=1">se déconnecter</a></small></p>'
 . $al . '<div class="k" style="margin-top:9px"><small>Dépense du mois / budget</small><b>' . $d($cout) . ' / ' . $d($bud) . '</b><div class="bar"><i class="' . ($pc >= 80 ? 'r' : ($pc >= 50 ? 'w' : '')) . '" style="width:' . round($pc) . '%"></i></div></div>'
 . '<h2>CE MOIS-CI</h2><div class="g">'
 . '<div class="k"><small>Utilisateurs IA (appareils)</small><b>' . $nu . '</b></div><div class="k"><small>Questions</small><b>' . $tot['q'] . '</b></div>'
 . '<div class="k"><small>OpenAI</small><b>' . $d($tot['ai']) . '</b></div><div class="k"><small>Mapbox (estimation maximale)</small><b>' . $d($tot['mb']) . '</b></div>'
 . '<div class="k"><small>Coût par utilisateur</small><b>' . $d($parU) . '</b></div><div class="k"><small>Coût aujourd\'hui</small><b>' . $d($coutAuj) . '</b></div>'
 . '<div class="k"><small>Temps moyen de réponse</small><b>' . number_format($moy, 1, ',', ' ') . ' s</b></div><div class="k"><small>Erreurs techniques</small><b>' . $tot['err'] . '</b></div></div>'
 . '<h2>APPELS MAPBOX</h2><div class="k">Recherches : ' . ($tot['mbx']['recherche'] ?? 0) . ' · Itinéraires : ' . ($tot['mbx']['itineraire'] ?? 0) . ' · Zones : ' . ($tot['mbx']['isochrone'] ?? 0) . ' · Comparaisons : ' . ($tot['mbx']['matrice'] ?? 0) . '</div>'
 . '<h2>MODÈLES OPENAI</h2><div class="k"><table><tr><th>Modèle</th><th>Questions</th><th>Tokens entrée</th><th>Tokens sortie</th></tr>' . $mods . '</table></div>'
 . '<h2>REFUS (PROTECTIONS)</h2><div class="k">' . implode(' · ', $ref) . '</div>'
 . '<h2>14 DERNIERS JOURS</h2><div class="k"><table><tr><th>Jour</th><th>Questions</th><th>Utilisateurs</th><th>Coût</th><th>Erreurs</th></tr>' . $rows . '</table></div>'
 . '<h2>SÉCURITÉ</h2>' . $sec
 . '<p><small>Coûts calculés à partir des tokens réels et des tarifs du fichier de configuration. Vérifie aussi les montants officiels sur platform.openai.com et account.mapbox.com.</small></p>');
