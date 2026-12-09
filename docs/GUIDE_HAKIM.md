# Guide pour Hakim : voir Houhou sur ton iPhone

**Durée :** environ 1 heure, la première fois. **Coût : 0 €.**

**Il te faut :**

- un ordinateur (Mac ou PC Windows) ;
- ton iPhone ;
- les deux branchés **sur le même Wi-Fi**.

**Ce que tu vas obtenir :** la vraie appli Houhou qui tourne sur ton iPhone dans l'appli gratuite **Expo Go**. Tu verras l'écran de lancement, l'accueil, le hibou animé, les immeubles, le jour et la nuit.

Ce n'est pas encore l'appli finale. Il n'y a pas encore de serveur ni de vraie carte : c'est pour vérifier le dessin et la fluidité.

> **Règle d'or :** tu tapes toujours tes mots de passe **toi-même**, sur le site officiel. Tu ne les envoies jamais à Claude, à ChatGPT, ni à personne. Si un code de vérification s'affiche, il est pour toi seul.

---

## Qui fait quoi

| Étape | Claude (déjà fait ou à faire) | Toi (personnellement) |
|---|---|---|
| Le code, la base de données, les tests | ✅ Fait (66 tests de sécurité et des tests de concurrence réussis) | — |
| Le guide, les corrections | ✅ Fait | — |
| 1. Mettre le projet sous ton contrôle (GitHub) | Je t'explique | **Créer ton compte et déposer le projet** |
| 2. Installer les outils sur l'ordinateur | Je t'explique | **Installer 2 logiciels gratuits** |
| 3. Première compilation | Je corrige les erreurs si besoin | **Copier 4 commandes** |
| 4. Voir Houhou sur l'iPhone | — | **Installer Expo Go et scanner un QR code** |
| 5. Vérifier | Je corrige selon tes captures | **Cocher la liste et m'envoyer des captures** |
| Toute dépense | Je te préviens avant | **Tu décides** |

---

## Étape 1 — Mettre le projet sous ton contrôle (GitHub, gratuit)

GitHub est un coffre-fort pour le code : il garde toutes les versions, et **c'est toi le propriétaire**.

1. Sur l'ordinateur, va sur **github.com** et clique sur **Sign up**. Utilise une adresse e-mail à toi. Plus tard, ce sera une adresse au nom de Houhou.
2. Active la **double authentification** : photo de profil (en haut à droite), puis **Settings**, puis **Password and authentication**, puis **Enable two-factor authentication**. Choisis une appli d'authentification (par exemple l'app Mots de passe de l'iPhone).
    - **Note les codes de secours sur papier** et range-les chez toi.
3. Installe **GitHub Desktop** (gratuit) depuis **desktop.github.com**, puis connecte-toi avec ton compte.
4. Décompresse le fichier **« Houhou - Projet phase 0 (v2).zip »**. Tu obtiens un dossier **houhou**.
5. Dans GitHub Desktop :
    - menu **File**, puis **Add local repository**, puis choisis le dossier **houhou** ;
    - clique sur **Publish repository** ;
    - ⚠️ **laisse cochée la case « Keep this code private »** (code privé) ;
    - valide.
6. C'est fait : le projet est à toi, en privé.

Plus tard, je te guiderai pour protéger la branche principale.

---

## Étape 2 — Installer les outils sur l'ordinateur (gratuit)

1. Va sur **nodejs.org** et télécharge la version marquée **LTS**. Installe-la en cliquant sur « Suivant » jusqu'au bout.
2. Ouvre le **Terminal** :
    - **Mac** : appuie sur Cmd + Espace, tape « Terminal », puis Entrée.
    - **PC Windows** : touche Windows, tape « PowerShell », puis Entrée.
3. Pour vérifier l'installation, tape `node -v` puis Entrée. Un numéro doit s'afficher (par exemple v22…). Sinon, envoie-moi une capture.

---

## Étape 3 — Première compilation (copier-coller 4 commandes)

1. Dans le Terminal, tape `cd ` (avec un espace après). Puis **glisse le dossier `houhou/apps/mobile`** dans la fenêtre du Terminal et appuie sur Entrée.
2. Copie-colle ces commandes **une par une**, en appuyant sur Entrée après chacune et en attendant la fin :

```
npm install
npx expo install --fix
npx expo start
```

- La 1re télécharge les modules. Ça prend quelques minutes, c'est normal.
- La 2e choisit **automatiquement les bonnes versions** et crée le fichier de verrouillage.
- La 3e lance Houhou. **Un QR code apparaît** dans le Terminal.

3. Si une question s'affiche : réponds **Y** (oui) pour installer ce qui manque.
4. S'il demande de se connecter à Expo : tape `npx expo login`, puis **ton** identifiant Expo et **ton** mot de passe. C'est le compte « kimoune » que tu as déjà.

---

## Étape 4 — Voir Houhou sur l'iPhone (gratuit)

1. Sur l'iPhone, installe **Expo Go** depuis l'App Store. C'est gratuit.
2. Ouvre l'appli **Appareil photo** et **vise le QR code** affiché dans le Terminal. Touche la bannière « Ouvrir dans Expo Go ».
3. Houhou se lance. La première fois, ça prend environ 30 secondes.
4. Si Expo Go demande de se connecter, utilise le **même compte Expo** qu'à l'étape 3.

**En cas de problème :**

- vérifie que l'ordinateur et l'iPhone sont **sur le même Wi-Fi** ;
- sinon, fais une capture de l'écran d'erreur et envoie-la-moi. Je corrige.

---

## Étape 5 — Vérifier (et m'envoyer des captures)

Compare avec les 3 images officielles, qui sont dans `houhou/docs/charte/`.

| ✓ | À vérifier |
|---|---|
| ☐ | **Lancement** : fond violet profond, hibou bleu en dégradé avec son anneau, « houhou » en blanc, slogan, immeubles éclairés, repères de couleur |
| ☐ | **Logo** : « Houhou » en police ronde et épaisse (Fredoka), pastille jaune « bêta » |
| ☐ | **Hibou** : il flotte doucement et regarde à gauche et à droite |
| ☐ | **Immeubles** en bas de l'écran d'accueil |
| ☐ | **Jour / nuit** : un **appui long sur « Houhou »** bascule entre les deux. Le passage est aussi automatique à 20 h et à 7 h. |
| ☐ | **Proportions** des boutons : SOS, menu, recherche, compteur, caméra, hibou |
| ☐ | **Compteur** : il affiche « — SANS DONNÉES », et jamais « calme » tant qu'aucune vraie donnée n'arrive |
| ☐ | **SOS** : le toucher propose d'appeler le 112. **Annule l'appel !** |
| ☐ | **Signaler** : le hibou ouvre la liste des catégories (sans aucune catégorie « crime ») |
| ☐ | **Fluidité** : rien ne saccade |
| ☐ | **Accessibilité** : dans Réglages, Accessibilité, Mouvement, active « Réduire les animations ». Le hibou doit s'arrêter. Essaie aussi un **texte plus grand**. |

Fais **une capture de chaque écran**, de jour et de nuit, et envoie-les-moi.

**À savoir :** ce premier écran est volontairement simple. La richesse du prototype arrivera écran par écran, avec les mêmes règles : la carte détaillée, le menu, la recherche, la caméra, les bonnes nouvelles, les groupes, et plus tard les photos et vidéos.

---

## Les dépenses : rien sans ton accord

| Quoi | Prix | Quand | Obligatoire ? |
|---|---|---|---|
| GitHub (privé), Node.js, GitHub Desktop, Expo Go | **0 €** | Maintenant | — |
| **Apple Developer** | **99 $ par an** | Quand on passera à la carte Mapbox et à une vraie version de test sur iPhone (TestFlight) | Oui, pour publier un jour sur l'App Store |
| Google Play | 25 $, une seule fois | Pour Android | Plus tard |
| Supabase (serveur) | 0 € pour tester, puis 25 $/mois pour le pilote | Phase 1–2 | Oui, pour le pilote |
| Mapbox (carte) | 0 $ jusqu'à 25 000 utilisateurs par mois | Phase 1 | — |
| Avocat, audit de sécurité | sur devis | Avant le pilote | **Oui**, indispensables |

**Chaque dépense te sera présentée avant, avec son montant. Tu dis oui ou non.**

---

## Les décisions qui débloquent la suite (6 seulement)

1. **Le compte propriétaire du code** : ton compte GitHub (étape 1). Je recommande ton compte maintenant, puis une organisation au nom de la société quand elle existera.
2. **La carte : Mapbox.** C'est ma recommandation, validée par ChatGPT.
3. **Le serveur : Supabase**, en Europe. Recommandé.
4. **La méthode de test sur iPhone** : Expo Go maintenant (gratuit), puis TestFlight avec le compte Apple à 99 $/an quand on intègre la carte.
5. **Le budget maximum** : je propose 5 000 € hors avocat jusqu'à la fin de la phase 1.
6. **Apple** : envoyer le courrier préparé, après relecture par l'avocat, et demander un rendez-vous App Review.
