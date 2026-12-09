# Houhou — dépôt du projet (phase 0)

> « Un hibou averti en vaut deux. » Réseau social géographique vivant : information locale, contenus communautaires, entraide, prévention.
> **Propriétaire : Hakim (ou la société Houhou).** Ce dépôt doit vivre sur un compte au nom de Hakim ou de la société, jamais sur celui d'un prestataire.

## État : phase 0 (préparation, aucune dépense)
| Élément | État |
|---|---|
| Charte : source unique `packages/charte/tokens.json` + générateurs (CSS, styles Mapbox jour/nuit) | ✅ fait |
| Contrôle automatique « aucune couleur hors charte » | ✅ fait (passe) |
| Catégories : configuration unique `packages/categories/categories.json` → SQL généré | ✅ fait |
| Base de données Supabase : 7 migrations (schémas, tables, RLS, droits par colonne, fonctions, modération, conservation) | ✅ écrit |
| **44 tests de droits** (visiteur, utilisateurs, non-membres, modérateur, sanctionné) | ✅ **44/44 réussis** en base locale jetable |
| Écran Expo branché sur la charte (`apps/mobile/App.tsx`) | ✅ réécrit, **non compilé** (dépendances non installées ici : pas d'accès réseau) |
| Prototype HTML figé (référence) | ✅ `prototype/` |
| Comptes (Apple, Google, Supabase, Mapbox, Expo, domaine) | ⛔ **rien créé** : décision de Hakim |

## Commandes
```bash
node packages/charte/scripts/generer.mjs          # régénère charte.css + styles Mapbox depuis tokens.json
node packages/charte/scripts/verifier-couleurs.mjs # bloque toute couleur écrite en dur dans les applis
node packages/categories/generer-sql.mjs           # régénère la migration 0006 depuis categories.json
./supabase/tests/lancer_tests_locaux.sh            # base Postgres jetable + migrations + 44 tests de droits
```

## Arborescence
```
apps/mobile      appli Expo (iOS/Android)        apps/web    PWA du pilote (à venir)
apps/admin       modération (à venir)            packages/charte, categories, types
supabase/        migrations, tests, seed (démo UNIQUEMENT)
prototype/       bêta HTML figée                  docs/        décisions, sécurité, juridique, charte
```

## Règles du projet (non négociables)
1. Les 3 images de `docs/charte/` font foi : logo, mascotte, slogan, palette, immeubles, halos inchangés.
2. Les secours d'abord : 112 accessible partout, aucune promesse de secours, jamais d'incitation à intervenir.
3. On ne récompense pas le danger ; le succès ne se mesure pas au nombre de dangers.
4. Aucune donnée de démonstration en production ; aucun lieu de secours fictif.
5. Aucun secret dans le code, les documents ou les conversations (`.env` jamais versionné).
6. Aucune dépense, publication ou démarche irréversible sans validation de Hakim.
7. Interrupteurs à distance : **pour couper, jamais pour ouvrir** une fonction non validée par Apple/Google (règles 2.3.1 et 2.5.19).

## Écarts assumés par rapport au dossier de phase 0
- RLS **activée** sur toutes les tables ; elle n'est pas « forcée » pour le propriétaire, car les fonctions serveur
  (SECURITY DEFINER, appartenant au propriétaire) doivent écrire les projections publiques. Le rôle propriétaire n'est
  jamais utilisé par l'appli ; les clients n'ont **aucun droit direct** sur `private`, `moderation`, `ops`.
- Messages de groupe dans `public.group_messages` (et non `private`) pour permettre le temps réel Supabase,
  protégés par RLS « membres seulement » (testé).
