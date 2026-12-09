// Génère, depuis tokens.json : dist/charte.css et dist/mapbox-style-{jour,nuit}.json
// Usage : node packages/charte/scripts/generer.mjs
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
const ici = dirname(fileURLToPath(import.meta.url));
const t = JSON.parse(readFileSync(join(ici, '..', 'tokens.json'), 'utf8'));
const dist = join(ici, '..', 'dist'); mkdirSync(dist, { recursive: true });
const plat = (o, pre = '') => Object.entries(o).flatMap(([k, v]) =>
  typeof v === 'string' ? [[pre + k, v]] : Array.isArray(v) ? v.map((x, i) => [`${pre}${k}-${i + 1}`, x]) : []);
const vars = (o, pre) => plat(o).map(([k, v]) => `  --h-${pre}${k}: ${v};`).join('\n');
const css = `/* GÉNÉRÉ depuis tokens.json — ne pas modifier à la main */
:root{\n${vars(t.communs, '')}\n${vars(t.hibou, 'hibou-')}\n${vars(t.lancement, 'lancement-')}\n}
:root,:root[data-theme=light]{\n${vars(t.jour, '')}\n}
:root[data-theme=dark]{\n${vars(t.nuit, '')}\n}
`;
writeFileSync(join(dist, 'charte.css'), css);
// Styles Mapbox : squelette à finir dans Mapbox Studio (les couleurs viennent d'ici, jamais d'ailleurs)
const couleur = v => Array.isArray(v) ? v[0] : v;
const style = (m, nom) => ({
  version: 8, name: `Houhou ${nom}`,
  metadata: { 'houhou:charte': t._meta.nom, 'houhou:genere': true },
  sources: { composite: { type: 'vector', url: 'mapbox://mapbox.mapbox-streets-v8' } },
  sprite: 'mapbox://sprites/mapbox/streets-v12', glyphs: 'mapbox://fonts/mapbox/{fontstack}/{range}.pbf',
  layers: [
    { id: 'fond', type: 'background', paint: { 'background-color': m.carte } },
    { id: 'parcs', type: 'fill', source: 'composite', 'source-layer': 'landuse', filter: ['==', ['get', 'class'], 'park'], paint: { 'fill-color': m.parc } },
    { id: 'eau', type: 'fill', source: 'composite', 'source-layer': 'water', paint: { 'fill-color': m.seine, 'fill-outline-color': m.seineBord } },
    { id: 'batiments', type: 'fill', source: 'composite', 'source-layer': 'building', minzoom: 16, paint: { 'fill-color': m.monument, 'fill-opacity': 0.7 } },
    { id: 'rues-bord', type: 'line', source: 'composite', 'source-layer': 'road', minzoom: 13, paint: { 'line-color': m.rueBord, 'line-width': ['interpolate', ['linear'], ['zoom'], 13, 2, 18, 20] } },
    { id: 'rues', type: 'line', source: 'composite', 'source-layer': 'road', minzoom: 13, paint: { 'line-color': couleur(m.rue), 'line-width': ['interpolate', ['linear'], ['zoom'], 13, 1, 18, 16] } },
    { id: 'noms-rues', type: 'symbol', source: 'composite', 'source-layer': 'road', minzoom: 14, layout: { 'text-field': ['get', 'name'], 'symbol-placement': 'line', 'text-size': 12 }, paint: { 'text-color': m.texte2, 'text-halo-color': m.carte, 'text-halo-width': 1.5 } },
    { id: 'lieux', type: 'symbol', source: 'composite', 'source-layer': 'place_label', layout: { 'text-field': ['get', 'name'], 'text-size': ['interpolate', ['linear'], ['zoom'], 9, 12, 14, 15] }, paint: { 'text-color': m.texte, 'text-halo-color': m.carte, 'text-halo-width': 2 } }
  ]
});
writeFileSync(join(dist, 'mapbox-style-jour.json'), JSON.stringify(style(t.jour, 'jour'), null, 2));
writeFileSync(join(dist, 'mapbox-style-nuit.json'), JSON.stringify(style(t.nuit, 'nuit'), null, 2));
console.log('Charte générée : charte.css, mapbox-style-jour.json, mapbox-style-nuit.json');
