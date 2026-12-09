# Plan de sécurité — Houhou

## Actifs et titulaires (tous au nom de Hakim ou de la société)
E-mail du projet (domaine Houhou) · nom de domaine (verrou de transfert) · dépôt Git (organisation privée) ·
Apple Developer (organisation, D-U-N-S) · Google Play Console · Expo · Supabase · Mapbox · coffre de secrets ·
sauvegardes · charte (3 images + fichiers vectoriels) · documents juridiques, marque, e-Soleau · contrats.

## Règles
- Double authentification partout ; codes de secours imprimés et rangés hors ligne ; 2 administrateurs de confiance.
- Secrets uniquement dans le coffre (Supabase Vault, secrets EAS) ; **jamais** dans le code, un document ou une conversation.
- La clé `service_role` n'existe que côté serveur. L'appli n'a que la clé publique (anon), dont la sécurité repose sur la RLS.
- Plafonds de dépense et alertes de facturation sur chaque service payant.
- Départ d'un intervenant : retrait des accès le jour même, rotation des secrets.
- Sauvegarde hebdomadaire chiffrée hors fournisseur ; **restauration testée** avant le pilote puis chaque trimestre.

## Procédure d'incident
1. Détecter (alerte, signalement)  2. **Couper** la fonction (`admin_couper`)  3. Évaluer (données touchées ? personnes ?)
4. Si violation de données personnelles présentant un risque : **notification CNIL sous 72 h**, information des personnes si risque élevé
5. Corriger, documenter, tirer les leçons (fiche dans `docs/securite/incidents/`).

## Critères bloquants avant pilote
Voir le dossier de phase 0, section 11-A (15 critères). Les tests `supabase/tests` en couvrent une partie automatiquement.
