// Génère supabase/migrations/0006_categories.sql depuis categories.json (source unique partagée).
import { readFileSync, writeFileSync } from 'node:fs';
const d = JSON.parse(readFileSync(new URL('./categories.json', import.meta.url)));
const q = s => s === null || s === undefined ? 'null' : typeof s === 'string' ? `'${s.replace(/'/g, "''")}'` : String(s);
const lignes = d.categories.map(c => `  (${[c.code, c.libelle, c.groupe, c.duree_min, c.precision_m, c.publication, c.photo, c.notif].map(q).join(', ')})`);
writeFileSync(new URL('../../supabase/migrations/0006_categories.sql', import.meta.url),
`-- HOUHOU · 0006 · Configuration des catégories (GÉNÉRÉ depuis packages/categories/categories.json)
-- Ce n'est PAS une donnée de démonstration : c'est la configuration. Les catégories "demo_seulement"
-- sont refusées par create_observation() hors de l'environnement 'demo' (Apple 1.7).
insert into public.categories (code, libelle, groupe, duree_min, precision_m, publication, photo, notif) values
${lignes.join(',\n')}
on conflict (code) do update set libelle = excluded.libelle, groupe = excluded.groupe, duree_min = excluded.duree_min,
  precision_m = excluded.precision_m, publication = excluded.publication, photo = excluded.photo, notif = excluded.notif;
`);
console.log('0006_categories.sql généré :', d.categories.length, 'catégories');
