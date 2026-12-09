// CHARTE HOUHOU v1 — source unique des couleurs et dimensions (voir tokens.json).
// Ne jamais écrire une couleur en dur dans un écran : importer `charte`.
import tokens from './tokens.json';
export const charte = tokens;
export type Mode = 'jour' | 'nuit';
export const palette = (mode: Mode) => (mode === 'nuit' ? tokens.nuit : tokens.jour);
export const estNuit = (d = new Date()) => d.getHours() >= tokens.animations.heureNuit || d.getHours() < tokens.animations.heureJour;
export default tokens;
