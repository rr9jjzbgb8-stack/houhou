// Bloque toute couleur écrite en dur hors de la charte (#RRGGBB, rgb(), rgba()) dans les applis.
// Usage : node packages/charte/scripts/verifier-couleurs.mjs  → code 1 si une couleur est trouvée.
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join, extname } from 'node:path';
const racines = ['apps/mobile', 'apps/web', 'apps/admin'];
const exts = new Set(['.ts', '.tsx', '.js', '.jsx', '.css']);
const motif = /#[0-9a-fA-F]{3,8}\b|rgba?\(/g;
let fautes = [];
const parcourir = d => { let l; try { l = readdirSync(d); } catch { return; }
  for (const f of l) { if (f === 'node_modules' || f.startsWith('.')) continue; const p = join(d, f);
    if (statSync(p).isDirectory()) parcourir(p);
    else if (exts.has(extname(p))) readFileSync(p, 'utf8').split('\n').forEach((ligne, i) => {
      if (ligne.includes('charte-autorise')) return; const m = ligne.match(motif); if (m) fautes.push(`${p}:${i + 1}  ${m.join(' ')}`); });
  } };
racines.forEach(parcourir);
if (fautes.length) { console.error('Couleurs hors charte :\n' + fautes.join('\n')); process.exit(1); }
console.log('OK : aucune couleur hors charte dans les applis.');
