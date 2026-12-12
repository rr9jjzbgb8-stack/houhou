<?php
// Houhou IA — installation des clés par Hakim lui-même, depuis son iPhone.
// Les clés sont rangées dans « houhou-secrets » (À CÔTÉ de www), fichier lisible par le seul propriétaire.
// Sécurités : fonctionne seulement dans les 30 minutes après le dépôt du fichier, une seule fois, puis s'efface.
require __DIR__ . '/ia-commun.php';
header('Cache-Control: no-store'); header('X-Robots-Tag: noindex'); header('X-Frame-Options: DENY');
header("Content-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; form-action 'self'");
$CFG = hh_config();
$SEC = hh_secrets();
$age = time() - filemtime(__FILE__);
function page($titre, $corps) { echo '<!doctype html><html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex"><title>Houhou IA · installation</title><style>
body{margin:0;background:#1B1650;color:#fff;font:16px/1.45 ui-rounded,system-ui,-apple-system,sans-serif;padding:22px 18px 40px}h1{font-size:25px;margin:0 0 6px}p{margin:8px 0}
.c{background:#2A2458;border-radius:20px;padding:16px;margin-top:14px}label{display:block;font-weight:700;margin:14px 0 6px}
input{width:100%;box-sizing:border-box;height:50px;border:0;border-radius:14px;padding:0 14px;font:16px ui-monospace,monospace}
button{width:100%;height:56px;border:0;border-radius:18px;background:#F7C548;color:#2E1A4A;font:700 18px ui-rounded,system-ui,sans-serif;margin-top:18px}
small{color:#C9BFFF}.ok{color:#5BE3A6}.ko{color:#FF8A95}a{color:#F7C548}</style></head><body><h1>🦉 ' . $titre . '</h1>' . $corps . '</body></html>'; exit; }

if ($CFG['_pret']) { @unlink(__FILE__); page('Déjà installé', '<p class="ok">Les clés sont déjà en place.</p><p>Ce fichier d\'installation vient d\'être supprimé par sécurité.</p><p><a href="ia-admin.php">Ouvrir le tableau de bord</a></p>'); }
if ($age > 1800) page('Installation fermée', '<p class="ko">Par sécurité, l\'installation ne fonctionne que dans les 30 minutes qui suivent le dépôt de ce fichier.</p><p>Dans FE File Explorer : supprime <b>ia-installer.php</b>, renvoie-le, puis rouvre cette page.</p>');

@mkdir($SEC, 0700, true);
if (!is_dir($SEC) || !is_writable($SEC)) page('Dossier impossible à créer', '<p class="ko">Le serveur n\'a pas pu créer le dossier « houhou-secrets » à côté de « www ».</p><p>Rien n\'a été enregistré. Fais une capture de cet écran pour Claude (elle ne contient aucune clé).</p>');
$fn = "$SEC/installation-jeton.txt";

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
  $j = is_file($fn) ? trim(file_get_contents($fn)) : '';
  if (!$j || !hash_equals($j, (string)($_POST['j'] ?? ''))) page('Session expirée', '<p class="ko">Recharge la page et recommence.</p>');
  $oa = trim((string)($_POST['openai'] ?? '')); $mbk = trim((string)($_POST['mapbox'] ?? ''));
  $mdp = (string)($_POST['mdp'] ?? ''); $mdp2 = (string)($_POST['mdp2'] ?? ''); $bud = (int)($_POST['budget'] ?? 20);
  $err = [];
  if (!preg_match('/^sk-[A-Za-z0-9_\-]{20,}$/', $oa)) $err[] = 'La clé OpenAI doit commencer par « sk- ».';
  if (!preg_match('/^(pk|sk)\.[A-Za-z0-9_\-\.]{20,}$/', $mbk)) $err[] = 'Le jeton Mapbox doit commencer par « pk. » ou « sk. ».';
  if (mb_strlen($mdp) < 10) $err[] = 'Le mot de passe du tableau de bord doit faire au moins 10 caractères.';
  if ($mdp !== $mdp2) $err[] = 'Les deux mots de passe ne sont pas identiques.';
  if ($bud < 1 || $bud > 1000) $err[] = 'Le budget doit être entre 1 et 1000 dollars par mois.';
  // vérification des clés (appels gratuits ou quasi gratuits)
  if (!$err) {
    $c = curl_init(getenv('HOUHOU_TEST_OPENAI_MODELS') ?: 'https://api.openai.com/v1/models');
    curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 15, CURLOPT_HTTPHEADER => ['Authorization: Bearer ' . $oa]]);
    curl_exec($c); $co = curl_getinfo($c, CURLINFO_HTTP_CODE); curl_close($c);
    if ($co !== 200) $err[] = "OpenAI refuse cette clé (code $co). Vérifie-la dans platform.openai.com.";
    $c = curl_init((getenv('HOUHOU_TEST_MAPBOX') ?: 'https://api.mapbox.com') . '/search/searchbox/v1/forward?q=Paris&limit=1&access_token=' . urlencode($mbk));
    curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 15]);
    curl_exec($c); $cm = curl_getinfo($c, CURLINFO_HTTP_CODE); curl_close($c);
    if ($cm !== 200) $err[] = "Mapbox refuse ce jeton (code $cm). Utilise un jeton sans restriction d'adresse web, réservé au serveur.";
  }
  if ($err) page('Presque !', '<p class="ko">' . implode('<br>', array_map('htmlspecialchars', $err)) . '</p><p>Rien n\'a été enregistré. <a href="ia-installer.php">Recommencer</a></p>');
  $conf = ['openai_cle' => $oa, 'mapbox_cle' => $mbk, 'admin_hash' => password_hash($mdp, PASSWORD_DEFAULT), 'budget_mois_usd' => $bud, 'installe_le' => date('c')];
  $f = "$SEC/ia-config.php";
  $ok = file_put_contents($f, "<?php\n// Houhou IA — clés installées le " . date('d/m/Y H:i') . ". Ne jamais copier ce fichier ailleurs.\nreturn " . var_export($conf, true) . ";\n", LOCK_EX);
  @chmod($f, 0600); @chmod($SEC, 0700); @unlink($fn);
  if (!$ok) page('Échec de l\'enregistrement', '<p class="ko">Le fichier n\'a pas pu être écrit. Rien n\'est installé.</p>');
  $sup = @unlink(__FILE__);
  page('C\'est installé !', '<p class="ok">✅ Clé OpenAI vérifiée<br>✅ Jeton Mapbox vérifié<br>✅ Rangées dans « houhou-secrets », hors de www' . (hh_droits_ok($f) ? '<br>✅ Fichier lisible par toi seul' : '<br><span class="ko">⚠️ Droits du fichier à vérifier</span>') . '<br>✅ Budget : ' . $bud . ' $ par mois</p>'
    . ($sup ? '<p>Cette page d\'installation s\'est supprimée toute seule.</p>' : '<p class="ko">Supprime maintenant <b>ia-installer.php</b> dans FE File Explorer.</p>')
    . '<p><a href="./?v=ia">Ouvrir Houhou</a> · <a href="ia-admin.php">Tableau de bord</a></p><p><small>Tu peux fermer cette page. Ne fais pas de capture de tes clés.</small></p>');
}
$j = bin2hex(random_bytes(16)); file_put_contents($fn, $j); @chmod($fn, 0600);
$reste = max(1, (int)ceil((1800 - $age) / 60));
page('Installer Houhou IA', '<p>Colle tes clés toi-même. Elles restent sur <b>ton</b> serveur, rangées hors de la partie publique. Ne les envoie à personne, pas même à Claude.</p><p><small>Page ouverte encore ' . $reste . ' min.</small></p>
<form method="post" class="c" autocomplete="off"><input type="hidden" name="j" value="' . $j . '">
<label>1 · Clé OpenAI <small>(commence par sk-)</small></label><input name="openai" type="password" autocomplete="off" autocapitalize="off" spellcheck="false" required>
<label>2 · Jeton Mapbox « serveur » <small>(commence par pk. ou sk.)</small></label><input name="mapbox" type="password" autocomplete="off" autocapitalize="off" spellcheck="false" required>
<label>3 · Mot de passe du tableau de bord <small>(10 caractères minimum, à garder)</small></label><input name="mdp" type="password" autocomplete="new-password" required>
<label>4 · Le même mot de passe, encore</label><input name="mdp2" type="password" autocomplete="new-password" required>
<label>5 · Budget maximum par mois, en dollars</label><input name="budget" type="number" inputmode="numeric" value="20" min="1" max="1000">
<button type="submit">🦉 Installer</button></form>');
