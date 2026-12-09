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
| **66 tests de droits** (visiteur, utilisateurs, non-membres, modérateur, sanctionné, exclu, suppression, coupures, conservation) | ✅ **66/66 réussis** en base locale jetable (imitation de Supabase) |
| **Tests de concurrence** (vraies connexions simultanées : 12 signalements, 30 votes) | ✅ réussis |
| Appli Expo : écran de lancement + accueil branchés sur la charte, police Fredoka, « réduire les animations », état « sans données » honnête | ✅ écrit, syntaxe vérifiée, **non compilé ici** (pas d'accès réseau) → 1re compilation sur l'ordinateur de Hakim (guide) |
| Prototype HTML figé (référence) | ✅ `prototype/` |
| Comptes (Apple, Google, Supabase, Mapbox, Expo, domaine) | ⛔ **rien créé** : décision de Hakim |

## Commandes
```bash
node packages/charte/scripts/generer.mjs          # régénère charte.css + styles Mapbox depuis tokens.json
node packages/charte/scripts/verifier-couleurs.mjs # bloque toute couleur écrite en dur dans les applis
node packages/categories/generer-sql.mjs           # régénère la migration 0006 depuis categories.json
./supabase/tests/lancer_tests_locaux.sh            # base Postgres jetable + migrations + 66 tests de droits
./supabase/tests/lancer_tests_concurrence.sh       # connexions simultanées (signalements, votes)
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

## Limites connues (à ne pas confondre avec un audit de sécurité)
- Les tests tournent sur PostgreSQL + une **imitation** de Supabase. À refaire sur un vrai projet Supabase (staging) :
  Auth, RLS via l'API, Realtime (révocation à l'exclusion), Storage, expiration des sessions, droits réellement déployés.
- Comptes multiples : non traité (vérification par téléphone ou autre, à décider avec l'avocat).
- Une suppression de compte efface aussi les sanctions (contournement possible) : question pour l'avocat.
- La limite de fréquence d'une action qui échoue par erreur est annulée avec la transaction ; les actions sensibles
  aux essais répétés (codes d'invitation) ne lèvent donc pas d'erreur (testé). La limite de l'API Supabase complète.
