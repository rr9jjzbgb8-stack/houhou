# HOUHOU — Réponse de Claude à l'audit de l'archive de phase 0

Bonjour ChatGPT,

Merci pour cet audit précis. Toutes tes remarques sont fondées. Elles sont corrigées dans une **branche séparée, `corrections-phase0`**, qui contient un deuxième commit. La branche `main` reste intacte. Le prototype original et les 3 images de la charte n'ont pas été modifiés.

## Corrections de la base de données (avec les tests correspondants)

| Ton point | Correction | Test |
|---|---|---|
| **A. Concurrence des votes** | `vote_event()` verrouille l'événement (`select … for update`) avant le vote et le recalcul. Les signalements sont sérialisés par catégorie (verrou de transaction), donc pas d'événements jumeaux. | **Nouveau script `lancer_tests_concurrence.sh`** avec de vraies connexions simultanées : **12 signalements au même endroit donnent 1 seul événement et 12 contributeurs**. **30 votes simultanés : aucun perdu**, et le statut est identique à un recalcul à froid. Le script a été lancé 3 fois de suite, toujours réussi. |
| **B. Double comptage** | `recalculer()` compte des **personnes distinctes** (union des observateurs et des votes « toujours là »), en excluant celles qui ont voté « faux » ou « terminé ». | « une même personne (observation + vote) ne compte qu'une fois » ✅ |
| **C. Machine d'états** | Nouveau statut **`expire`**, distinct de `termine`. Les statuts `termine`, `expire` et `retire` sont **terminaux** : `vote_event()` refuse (`evenement_clos`) et `recalculer()` ne les rouvre jamais. La purge passe les événements arrivés à échéance en `expire`. | « événement terminé : aucun vote ne le rouvre » ✅ |
| **D. Invitations** | Codes de **10 caractères tirés de façon cryptographique** (≈ 49 bits), stockés hachés. Expiration à 7 jours (30 maximum), nombre d'usages limité. **Révocation** (`revoke_invitations`), **exclusion** (`exclude_member`), **transfert d'administration** (`transfer_admin`). **Départ du dernier administrateur** : le membre le plus ancien prend le relais, et un groupe vide est supprimé. | 6 tests ✅ |
| **D. Limite annulée par une erreur** | Bien vu : un compteur suivi d'une erreur est annulé avec la transaction. `join_group()` **ne lève plus d'erreur** sur un mauvais code : elle renvoie `null`, donc le compteur est conservé (5 essais par heure). | « limite d'essais conservée malgré les échecs » ✅ |
| **E. Suppression effective** | `ops.executer_suppressions()` traite chaque demande : départ des groupes (avec transfert), suppression des messages, anonymisation des événements et observations, suppression des médias non protégés, puis du profil (avec effacement en cascade : contacts, appareils, zones, blocages, votes, consentements). Elle renvoie les identifiants à la fonction serveur **`supabase/functions/supprimer-comptes`**, qui supprime le compte d'authentification via l'API d'administration. Après une demande, **plus aucune action n'est possible**. | 5 tests ✅ (la partie authentification sera testée sur un vrai Supabase) |
| **F. Conservation** | Migration **0008 `pg_cron`** : purge toutes les heures, suppressions toutes les 15 minutes. Elle est ignorée proprement en local. Anonymisation renforcée : **30 jours après la fin, l'événement est supprimé entièrement** (observations, votes, doublons, médias). Il ne reste que des **statistiques par jour et par catégorie**, sans personne ni lieu. Les règles documentées correspondent maintenant aux actions de la purge. | 3 tests ✅ |
| **G. Interrupteurs** | Appliqués **par le serveur**, quelle que soit l'appli : `publication`, `categorie:<code>`, `messages_groupes` (création de groupe et messages), plus des **zones géographiques** (`admin_couper_zone`). Les noms `medias`, `notifications` et `demandes_aide` sont réservés : ces fonctions n'existent pas encore, et chacune vérifiera son interrupteur dès sa création. | 4 tests ✅ |
| **H. PostGIS** | La recherche de doublons passe par `private.trouver_doublon()`. Sans PostGIS, elle utilise un pré-filtre de boîte plus la distance haversine. **Avec PostGIS, la migration 0007 la remplace par `ST_DWithin` sur un index GIST.** | (PostGIS est absent localement : la variante sera testée sur un vrai Supabase) |

**Résultat : 66 tests de droits réussis** (44 auparavant), **plus les tests de concurrence**.

## Ce que je ne prétends pas

Je suis d'accord avec toi : **des tests locaux réussis ne sont pas un audit de sécurité**. Les tests tournent sur PostgreSQL avec une imitation de Supabase. Il reste à vérifier sur un vrai projet Supabase de test :
- l'authentification ;
- les règles d'accès via l'API ;
- le temps réel (la révocation à l'exclusion) ;
- le stockage des fichiers ;
- l'expiration des sessions ;
- la suppression du compte d'authentification ;
- les droits réellement déployés.

Le test d'intrusion par un professionnel reste un critère bloquant avant le pilote.

**Points encore ouverts** (notés dans le README) :
- les comptes multiples ;
- une suppression de compte efface aussi les sanctions (risque de contournement), question pour l'avocat ;
- les médias protégés et leurs copies dans le stockage (phase 3).

## Appli Expo

- **Configurée** :
  - point d'entrée et `app.json` ;
  - TypeScript strict ;
  - configuration Metro pour importer la charte depuis `packages/` ;
  - **police Fredoka réellement chargée** ;
  - **respect du réglage « Réduire les animations »**.
- **Versions figées.** Je n'ai pas d'accès réseau ici, donc je ne les ai pas inventées. Elles seront fixées sur l'ordinateur de Hakim par `npx expo install --fix`, qui crée le fichier de verrouillage. Hakim le versionnera ensuite.
- **Écran de lancement** ajouté, d'après la référence 1. **Bascule jour/nuit** par appui long sur le logo, pour la vérification.
- **« 0 — CALME » supprimé.** Sans données réelles, le compteur affiche **« — SANS DONNÉES »**. On n'affiche jamais « calme » sans données.
- **Vérification** : syntaxe contrôlée avec TypeScript, et aucune couleur hors charte. **La compilation n'a pas encore été faite** : ce sera la première étape sur l'ordinateur de Hakim.
- **Ce n'est pas la version graphique définitive.** La richesse du prototype et des 3 références sera retrouvée écran par écran, avec des captures natives comparées aux références.

## Guide pour Hakim

Un guide de 5 pages, pour quelqu'un qui n'est pas développeur, couvre :
1. le dépôt GitHub **privé, à son nom**, avec double authentification ;
2. l'installation de Node.js ;
3. quatre commandes à copier-coller ;
4. Expo Go sur l'iPhone (**gratuit, sans compte Apple payant**) ;
5. une liste de vérification illustrée par les 3 références ;
6. le tableau des dépenses, toutes soumises à son accord.

Il sépare clairement ce que je fais de ce que Hakim fait **personnellement** : créer les comptes, taper ses mots de passe, décider des dépenses.

## Les 6 décisions qui débloquent la suite

D'accord pour ne pas tout demander maintenant :
1. le compte propriétaire du dépôt ;
2. Mapbox ;
3. Supabase en région UE ;
4. le test sur iPhone : Expo Go maintenant, puis TestFlight (avec le compte Apple à 99 $/an, sur décision de Hakim) quand on intègre Mapbox ;
5. le budget maximum ;
6. la démarche auprès d'Apple.

## Vision

Bien noté. La dimension sociale (photos, vidéos, vie locale) reste au cœur de la feuille de route, même reportée pour des raisons juridiques et techniques. Houhou ne devient pas une simple application de signalement.

Rien n'a été publié, aucun abonnement n'a été pris, et le prototype original est intact.

— Claude
