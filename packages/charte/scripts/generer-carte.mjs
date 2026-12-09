// Génère les styles Mapbox Houhou (jour et nuit) depuis tokens.json.
// Deux versions par thème :
//   dist/mapbox/houhou-{jour,nuit}-studio.json : à importer dans Mapbox Studio (aucune source perso)
//   dist/mapbox/houhou-{jour,nuit}-appli.json  : pour l'appli (ajoute les couches Houhou : alertes, zones, lieux sûrs)
// Source de données : Mapbox Streets v8 (toutes les rues, bâtiments, parcs, eau, métro d'Île-de-France)
// + Mapbox Traffic v1 (trafic en direct). Aucune couleur ici : tout vient de tokens.json.
// Usage : node packages/charte/scripts/generer-carte.mjs
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ici = dirname(fileURLToPath(import.meta.url));
const t = JSON.parse(readFileSync(join(ici, '..', 'tokens.json'), 'utf8'));
const dist = join(ici, '..', 'dist', 'mapbox');
mkdirSync(dist, { recursive: true });

const PARIS = { centre: [2.3522, 48.8566], zoom: 12.4 };
const POLICE = { normal: ['DIN Pro Medium', 'Arial Unicode MS Regular'], gras: ['DIN Pro Bold', 'Arial Unicode MS Bold'] };
const z = (...pairs) => ['interpolate', ['exponential', 1.5], ['zoom'], ...pairs];
const cls = (...c) => ['match', ['get', 'class'], c, true, false];
const pasTunnel = ['!=', ['get', 'structure'], 'tunnel'];

// Hiérarchie des rues : [classes, largeur rue (zoom 10 → 18), couleurs]
const RUES = (m) => [
  { id: 'chemins', classes: ['path', 'pedestrian', 'track'], min: 14, l: [14, 0.6, 18, 3], c: m.chemin, bord: null, tirets: [2, 1.5] },
  { id: 'rues-service', classes: ['service', 'street_limited'], min: 13.5, l: [14, 1, 18, 8], c: m.rue, bord: m.rueBord },
  { id: 'rues', classes: ['street', 'tertiary', 'tertiary_link'], min: 11.5, l: [12, 0.8, 14, 2.5, 18, 18], c: m.rue, bord: m.rueBord },
  { id: 'grandes-rues', classes: ['secondary', 'secondary_link', 'primary', 'primary_link'], min: 8, l: [9, 0.8, 13, 3, 18, 26], c: m.grandeRue, bord: m.grandeRueBord },
  { id: 'voies-rapides', classes: ['trunk', 'trunk_link', 'motorway', 'motorway_link'], min: 5, l: [6, 0.8, 12, 3, 18, 30], c: m.autoroute, bord: m.autorouteBord },
];

function couchesRues(m, structure) {
  const out = [];
  const filtreStructure = structure === 'tunnel' ? ['==', ['get', 'structure'], 'tunnel']
    : structure === 'pont' ? ['==', ['get', 'structure'], 'bridge']
    : ['match', ['get', 'structure'], ['tunnel', 'bridge'], false, true];
  const suff = structure === 'tunnel' ? '-tunnel' : structure === 'pont' ? '-pont' : '';
  for (const r of RUES(m)) {
    const filtre = ['all', cls(...r.classes), filtreStructure];
    if (r.bord) out.push({
      id: `${r.id}${suff}-bord`, type: 'line', source: 'composite', 'source-layer': 'road', minzoom: r.min, filter: filtre,
      layout: { 'line-cap': 'round', 'line-join': 'round' },
      paint: { 'line-color': r.bord, 'line-width': z(...r.l.map((v, i) => (i % 2 ? v * 1.35 + 1 : v))), 'line-opacity': structure === 'tunnel' ? 0.5 : 1 },
    });
    const p = { 'line-color': r.c, 'line-width': z(...r.l), 'line-opacity': structure === 'tunnel' ? 0.55 : 1 };
    if (r.tirets) p['line-dasharray'] = r.tirets;
    out.push({ id: `${r.id}${suff}`, type: 'line', source: 'composite', 'source-layer': 'road', minzoom: r.min, filter: filtre, layout: { 'line-cap': 'round', 'line-join': 'round' }, paint: p });
  }
  return out;
}

function style(theme, nom, avecCouchesHouhou) {
  const m = t.carteMapbox[theme];
  const tr = t.carteMapbox.trafic;
  const cat = t.categories;
  const sources = {
    composite: { type: 'vector', url: 'mapbox://mapbox.mapbox-streets-v8' },
    trafic: { type: 'vector', url: 'mapbox://mapbox.mapbox-traffic-v1' },
  };
  const layers = [
    { id: 'fond', type: 'background', paint: { 'background-color': m.terre } },
    // Sol : parcs, bois, cimetières, terrains
    { id: 'bois', type: 'fill', source: 'composite', 'source-layer': 'landuse', filter: cls('wood', 'scrub', 'grass'), paint: { 'fill-color': m.bois, 'fill-opacity': 0.9 } },
    { id: 'parcs', type: 'fill', source: 'composite', 'source-layer': 'landuse', filter: cls('park', 'pitch', 'cemetery', 'garden'), paint: { 'fill-color': m.parc, 'fill-outline-color': m.parcBord } },
    // Eau : Seine, canaux, lacs
    { id: 'eau', type: 'fill', source: 'composite', 'source-layer': 'water', paint: { 'fill-color': m.seine } },
    { id: 'eau-bord', type: 'line', source: 'composite', 'source-layer': 'water', minzoom: 11, paint: { 'line-color': m.seineBord, 'line-width': z(11, 0.5, 18, 2.5), 'line-opacity': 0.8 } },
    { id: 'canaux', type: 'line', source: 'composite', 'source-layer': 'waterway', minzoom: 11, paint: { 'line-color': m.seine, 'line-width': z(11, 1, 18, 8) } },
    // Bâtiments à plat (zoom 14 à 15), puis en 3D
    { id: 'batiments', type: 'fill', source: 'composite', 'source-layer': 'building', minzoom: 14, maxzoom: 15.5, filter: ['!=', ['get', 'underground'], 'true'], paint: { 'fill-color': m.immeuble, 'fill-outline-color': m.immeubleBord } },
    // Rues : tunnels, puis au sol, puis voies ferrées, puis ponts
    ...couchesRues(m, 'tunnel'),
    ...couchesRues(m, 'sol'),
    { id: 'rail', type: 'line', source: 'composite', 'source-layer': 'road', minzoom: 11, filter: ['all', cls('major_rail', 'minor_rail'), pasTunnel], paint: { 'line-color': m.rail, 'line-width': z(11, 1, 18, 3) } },
    { id: 'rail-traverses', type: 'line', source: 'composite', 'source-layer': 'road', minzoom: 14, filter: ['all', cls('major_rail', 'minor_rail'), pasTunnel], paint: { 'line-color': m.rail, 'line-width': z(14, 3, 18, 8), 'line-dasharray': [0.15, 2] } },
    ...couchesRues(m, 'pont'),
    // Trafic en direct, façon GPS, dans les couleurs Houhou
    {
      id: 'trafic', type: 'line', source: 'trafic', 'source-layer': 'traffic', minzoom: 10,
      filter: ['match', ['get', 'class'], ['motorway', 'motorway_link', 'trunk', 'trunk_link', 'primary', 'primary_link', 'secondary', 'secondary_link', 'tertiary', 'street'], true, false],
      layout: { 'line-cap': 'round', 'line-join': 'round' },
      paint: {
        'line-color': ['match', ['get', 'congestion'], 'low', tr.fluide, 'moderate', tr.modere, 'heavy', tr.charge, 'severe', tr.bouche, tr.fluide],
        'line-width': z(10, 1, 14, 3, 18, 9),
        'line-offset': z(10, 0.5, 18, 6),
        'line-opacity': ['match', ['get', 'congestion'], 'low', 0.55, 0.95],
      },
    },
    // Bâtiments en 3D (inclinez la carte à deux doigts)
    {
      id: 'batiments-3d', type: 'fill-extrusion', source: 'composite', 'source-layer': 'building', minzoom: 15,
      filter: ['all', ['==', ['get', 'extrude'], 'true'], ['!=', ['get', 'underground'], 'true']],
      paint: {
        'fill-extrusion-color': m.immeuble3d,
        'fill-extrusion-height': ['interpolate', ['linear'], ['zoom'], 15, 0, 15.6, ['get', 'height']],
        'fill-extrusion-base': ['interpolate', ['linear'], ['zoom'], 15, 0, 15.6, ['get', 'min_height']],
        'fill-extrusion-opacity': 0.85,
        'fill-extrusion-vertical-gradient': true,
      },
    },
    // Limites (départements, communes)
    { id: 'limites', type: 'line', source: 'composite', 'source-layer': 'admin', filter: ['all', ['>=', ['get', 'admin_level'], 1], ['==', ['get', 'maritime'], 'false']], paint: { 'line-color': m.limite, 'line-width': z(8, 0.8, 14, 2), 'line-dasharray': [3, 2.5], 'line-opacity': 0.8 } },
    // Noms des rues
    {
      id: 'noms-rues', type: 'symbol', source: 'composite', 'source-layer': 'road', minzoom: 13.5,
      filter: ['all', ['has', 'name'], cls('motorway', 'trunk', 'primary', 'secondary', 'tertiary', 'street', 'street_limited', 'pedestrian')],
      layout: { 'symbol-placement': 'line', 'text-field': ['coalesce', ['get', 'name_fr'], ['get', 'name']], 'text-font': POLICE.normal, 'text-size': z(13.5, 10, 18, 15), 'text-max-angle': 30 },
      paint: { 'text-color': m.texte2, 'text-halo-color': m.halo, 'text-halo-width': 1.6 },
    },
    // Métro, RER, tram : pastille + nom
    {
      id: 'stations', type: 'symbol', source: 'composite', 'source-layer': 'transit_stop_label', minzoom: 13,
      filter: ['match', ['get', 'mode'], ['metro_rail', 'rail', 'light_rail', 'tram'], true, false],
      layout: { 'text-field': ['concat', '● ', ['get', 'name']], 'text-font': POLICE.gras, 'text-size': z(13, 10, 17, 14), 'text-anchor': 'top', 'text-offset': [0, 0.4], 'text-max-width': 8 },
      paint: { 'text-color': m.metro, 'text-halo-color': m.halo, 'text-halo-width': 1.8 },
    },
    // Lieux qui comptent pour la sécurité : police, hôpitaux, pompiers
    {
      id: 'lieux-surs', type: 'symbol', source: 'composite', 'source-layer': 'poi_label', minzoom: 13.5,
      filter: ['match', ['get', 'maki'], ['police', 'hospital', 'fire-station'], true, false],
      layout: { 'text-field': ['concat', ['match', ['get', 'maki'], 'hospital', '✚ ', 'police', '◆ ', '▲ '], ['get', 'name']], 'text-font': POLICE.gras, 'text-size': z(13.5, 10, 17, 13), 'text-max-width': 9 },
      paint: { 'text-color': ['match', ['get', 'maki'], 'hospital', m.sante, 'police', m.police, m.pompiers], 'text-halo-color': m.halo, 'text-halo-width': 1.8 },
    },
    // Monuments et grands lieux
    {
      id: 'monuments', type: 'symbol', source: 'composite', 'source-layer': 'poi_label', minzoom: 12.5,
      filter: ['all', ['<=', ['get', 'filterrank'], 2], ['match', ['get', 'maki'], ['monument', 'attraction', 'museum', 'castle', 'religious-christian', 'park', 'stadium', 'theatre'], true, false]],
      layout: { 'text-field': ['coalesce', ['get', 'name_fr'], ['get', 'name']], 'text-font': POLICE.gras, 'text-size': z(12.5, 11, 17, 15), 'text-max-width': 8 },
      paint: { 'text-color': m.texte, 'text-halo-color': m.halo, 'text-halo-width': 2 },
    },
    // Quartiers et arrondissements, en lavande comme sur la charte
    {
      id: 'quartiers', type: 'symbol', source: 'composite', 'source-layer': 'place_label', minzoom: 11, maxzoom: 16,
      filter: ['match', ['get', 'type'], ['suburb', 'quarter', 'neighbourhood'], true, false],
      layout: { 'text-field': ['coalesce', ['get', 'name_fr'], ['get', 'name']], 'text-font': POLICE.gras, 'text-size': z(11, 12, 15, 18), 'text-transform': 'none', 'text-max-width': 7 },
      paint: { 'text-color': m.quartier, 'text-halo-color': m.halo, 'text-halo-width': 1.5 },
    },
    // Villes et communes d'Île-de-France
    {
      id: 'villes', type: 'symbol', source: 'composite', 'source-layer': 'place_label', maxzoom: 14,
      filter: ['match', ['get', 'type'], ['city', 'town', 'village'], true, false],
      layout: { 'text-field': ['coalesce', ['get', 'name_fr'], ['get', 'name']], 'text-font': POLICE.gras, 'text-size': ['interpolate', ['linear'], ['zoom'], 8, ['match', ['get', 'type'], 'city', 16, 11], 13, ['match', ['get', 'type'], 'city', 24, 15]] },
      paint: { 'text-color': m.texte, 'text-halo-color': m.halo, 'text-halo-width': 2 },
    },
  ];

  if (avecCouchesHouhou) {
    // Couches remplies par l'appli (données Supabase), vides au départ
    const vide = { type: 'geojson', data: { type: 'FeatureCollection', features: [] } };
    sources['houhou-alertes'] = { ...vide, cluster: false };
    sources['houhou-lieux-surs'] = vide;
    const couleurCat = ['match', ['get', 'cat'], ...Object.entries(cat).flat(), cat.autre];
    layers.push(
      // Zones « ça chauffe » : plusieurs alertes au même endroit
      { id: 'houhou-zones', type: 'heatmap', source: 'houhou-alertes', maxzoom: 17, filter: ['!=', ['get', 'positif'], true],
        paint: { 'heatmap-weight': ['coalesce', ['get', 'poids'], 1], 'heatmap-radius': z(10, 18, 16, 60), 'heatmap-opacity': 0.55,
          'heatmap-color': ['interpolate', ['linear'], ['heatmap-density'], 0, 'rgba(0,0,0,0)', 0.3, tr.modere, 0.7, tr.charge, 1, tr.bouche] } },
      { id: 'houhou-alertes-halo', type: 'circle', source: 'houhou-alertes', paint: { 'circle-radius': z(10, 8, 17, 22), 'circle-color': couleurCat, 'circle-opacity': 0.22, 'circle-blur': 0.4 } },
      { id: 'houhou-alertes', type: 'circle', source: 'houhou-alertes', paint: { 'circle-radius': z(10, 4, 17, 11), 'circle-color': couleurCat, 'circle-stroke-color': t.communs.blanc, 'circle-stroke-width': 2 } },
      { id: 'houhou-alertes-rue', type: 'symbol', source: 'houhou-alertes', minzoom: 14,
        layout: { 'text-field': ['get', 'rue'], 'text-font': POLICE.gras, 'text-size': 12, 'text-anchor': 'top', 'text-offset': [0, 1.1], 'text-optional': true },
        paint: { 'text-color': m.texte, 'text-halo-color': m.halo, 'text-halo-width': 2 } },
      { id: 'houhou-lieux-surs', type: 'circle', source: 'houhou-lieux-surs', minzoom: 13, paint: { 'circle-radius': 7, 'circle-color': t.communs.calme, 'circle-stroke-color': t.communs.blanc, 'circle-stroke-width': 2 } },
    );
  }

  return {
    version: 8,
    name: `Houhou ${nom}${avecCouchesHouhou ? ' (appli)' : ''}`,
    metadata: { 'houhou:charte': t._meta.nom, 'houhou:genere': 'packages/charte/scripts/generer-carte.mjs', 'houhou:theme': theme },
    center: PARIS.centre, zoom: PARIS.zoom, pitch: 0, bearing: 0,
    sources,
    glyphs: 'mapbox://fonts/mapbox/{fontstack}/{range}.pbf',
    layers,
  };
}

for (const [theme, nom] of [['jour', 'jour'], ['nuit', 'nuit']]) {
  writeFileSync(join(dist, `houhou-${theme}-studio.json`), JSON.stringify(style(theme, nom, false), null, 2));
  writeFileSync(join(dist, `houhou-${theme}-appli.json`), JSON.stringify(style(theme, nom, true), null, 2));
}
console.log('Styles Mapbox générés dans dist/mapbox : houhou-{jour,nuit}-{studio,appli}.json');
