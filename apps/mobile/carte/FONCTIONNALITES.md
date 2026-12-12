# Houhou bêta — inventaire des fonctionnalités (IA-5)

Source unique : `acquis.py`. Avant chaque version : `tests/test_acquis.py` (tout est encore là) , `tests/test_navigation.py` et `tests/test_signalements.py`, `tests/test_ia.py`, `tests/test_hibou.py`, `tests/ia_serveur/test_serveur.sh` (ça marche vraiment).

## Les 4 statuts

1. **Interface réalisée** : l'écran existe, mais rien ne se passe vraiment derrière.
2. **Simulée** : ça réagit comme en vrai, avec des données d'exemple ; rien n'est envoyé à d'autres personnes.
3. **Réellement opérationnelle** : fonctionne pour de vrai sur le téléphone.
4. **Testée et validée** : un test automatique de fonctionnement passe ET Hakim l'a confirmée sur son iPhone.

## Bilan

- 1 · Interface réalisée : **5**
- 2 · Simulée : **30**
- 3 · Réellement opérationnelle : **69**
- 4 · Testée et validée : **0**

Total : **104**.

## Essais iPhone pour passer au statut 4 (navigation)

1. Autoriser la position, chercher un lieu, choisir Voiture : le trajet part bien de ma position.
2. Plusieurs itinéraires s'affichent ; toucher l'autre change le tracé violet.
3. Démarrer : le tracé violet reste visible, la carte suit et tourne.
4. La voix annonce les virages ; 🔊 la coupe et la remet.
5. Prendre volontairement une autre rue : « Nouvel itinéraire » en moins de 30 s.
6. 🚦 Trafic : les bouchons apparaissent en orange et rouge.
7. ⏹ Arrêter : le tracé disparaît.
8. Transports : « Ouvrir dans Plans » ouvre le trajet en métro/bus.

## Détail

| Thème | Fonctionnalité | Statut | Précision | Origine |
|---|---|---|---|---|
| Ouverture | Image d'ouverture (hibou, yeux qui bougent, slogan) | 3 |  | a39f480 |
| Ouverture | Présentation en 4 étapes, Passer / Suivant | 3 |  | a39f480 |
| Ouverture | Le point du hibou à l'ouverture (désactivable) | 2 | météo et alertes réelles ; transports, sorties, tribu = exemples | 1e48e27 |
| Ouverture | Présentation : grand logo Houhou + slogan, logo en haut des écrans, textes courts | 3 |  | IA-2 |
| Carte | Carte Mapbox Houhou nuit / jour | 3 |  | aff1df1 |
| Carte | Recherche « Où vas-tu ? » (toute ville, lieux) | 3 |  | aff1df1 |
| Carte | Météo en haut (soleil, nuage, gouttes, vent) | 3 |  | 94b6b23 |
| Carte | Bouton « Je rentre » en haut | 3 |  | 7362ad1 |
| Carte | Bouton mode senior en haut | 3 |  | 0af6f4c |
| Carte | Menu ··· | 3 |  | c51779f |
| Carte | Bouton Zones et bouton me localiser | 3 | localisation réelle ; zones calculées sur les alertes de démo | 99ac33e |
| Carte | Trio du bas : SOS · hibou Signaler · appareil photo | 3 |  | 0fe0cfd |
| Carte | Languettes sur les bords (pages) | 3 |  | 0fe0cfd |
| Carte | Alertes de démo en pastilles, regroupées, qui pâlissent | 2 | alertes de démo | b26a4ef |
| Carte | Épingle grave qui pulse sans bouger ; épingles fixes au zoom | 3 |  | 3ebe49a |
| Carte | Monuments en pastilles Houhou (5 à Paris) | 3 |  | f8aac97 |
| Carte | Ouverture sur Paris entier | 3 |  | 7362ad1 |
| Carte | Filtres Tout · Sécurité · Culture · Sorties · Commerces · Entraide | 3 |  | V44 |
| Carte | Bandeau INFO dans Actu ; réapparaît sur la carte si info urgente | 3 |  | V44 |
| Carte | Alertes graves toujours visibles quel que soit le filtre | 3 |  | V44 |
| Signaler | « Que se passe-t-il ? » en 3 familles Sécurité / Déplacements / Entraide | 2 | le signalement reste sur le téléphone | 40789a1 |
| Signaler | Pictos simples et ronds, gant de boxe pour « Ça chauffe » | 3 |  | 94b6b23 |
| Signaler | Besoin d'aide (bouton rouge) | 2 |  | 40789a1 |
| Signaler | Confirmation Envoyer / Annuler, arrêter mon alerte | 2 |  | ac49959 |
| Signaler | Fiche d'alerte : C'est vrai / Plus là, glisser pour fermer | 2 |  | df49761 |
| Signaler | Liste des alertes autour | 2 |  | c34a0b7 |
| Signaler | Points seulement à la confirmation | 2 |  | 40789a1 |
| SOS | SOS complet : 112/15/17/18, SMS 114, appui long 2 s, motifs, proche, gestes qui sauvent | 2 | appels 112/15/17/18 et SMS 114 réels ; alerte à la communauté simulée | 64ecd03 |
| Photo | Caméra façon Snap (photo / vidéo), catégorie obligatoire | 3 | photo/vidéo réelles, restent sur le téléphone | 6cb7179 |
| Photo | Floutage au doigt et filtre de texte | 3 |  | 6cb7179 |
| Pages | Pages qui glissent : Actu, Alertes, Quartier | 3 |  | 4c7787d |
| Pages | Actu : fil de la ville (officiel, pros, sponsorisé marqué) | 2 | « À la une » réel (actu.php) ; fil de la ville = exemples | b6c9c94 |
| Pages | Alertes : 112 et SOS en haut | 3 |  | 4c7787d |
| Quartier | Mon quartier : Communauté · Publier · Groupes | 2 |  | b6c9c94 |
| Quartier | Réactions simples, pas de commentaires libres | 2 |  | 1e48e27 |
| Quartier | Publier : types, 200 caractères, ni nom ni numéro | 2 | publication locale seulement | 1e48e27 |
| Quartier | Bouton « Répertoire du quartier » dans la page Quartier | 3 |  | V44 |
| Tribu | Ma tribu : cercles, mini-carte, statuts, inviter | 2 | positions et statuts fictifs | 900fbef |
| Tribu | Je rentre : durée, qui prévenir, s'arrête à l'arrivée | 2 | rien n'est envoyé aux proches | 23dd92c |
| Itinéraire | Itinéraire à pied / vélo / voiture avec alertes du trajet | 3 | trajets Mapbox réels au départ du GPS ; alertes du trajet = démo | 1e48e27 |
| Itinéraire | Guidage pas à pas, bouton Arrêter | 3 | remplacé par le guidage V45 | 3ebe49a |
| Itinéraire | Le tracé s'efface ; bouton « Effacer le trajet » | 3 |  | 10752c0 |
| Mon hibou | Points, niveaux, badges, défis, tenues, parrainage | 2 |  | 6cb7179 |
| Mon hibou | Hibou évolutif (étoiles, tenue portée) | 2 |  | 900fbef |
| Formules | Gratuit · Houhou+ · Famille · Pro · Collectivités ; alertes essentielles gratuites | 1 | paiement inactif | 1e48e27 |
| Réglages | Notifications par catégorie, distance, silence la nuit | 1 | pas encore de notifications envoyées | c34a0b7 |
| Réglages | Préférences (habitudes désactivées par défaut) | 2 | réglages enregistrés, effet limité | 2e595af |
| Senior | Mode senior en grosses tuiles + lecture vocale | 3 | lecture vocale réelle | 900fbef |
| Senior | « Tout va bien aujourd'hui » | 2 |  | 40789a1 |
| Senior | SOS senior centré, gyrophare (pas de doublon SOS) | 3 | appelle vraiment les secours | 638729d |
| Senior | Croix pour quitter le mode senior | 3 |  | e02a7e4 |
| Répertoire | Répertoire : Proches (appel, SMS), Groupes (sans numéro), Communauté (numéros utiles) | 3 | Proches : appels et SMS réels ; Groupes et voisins = exemples | 5d34f20 |
| Répertoire | Croix en haut du répertoire | 3 |  | e02a7e4 |
| Style | Typo arrondie garantie (Fredoka + secours arrondi) | 3 |  | 2073312 |
| Style | Hibou du bas sans le mot « Signaler » | 3 |  | IA-2 |
| Style | Jour / nuit selon l'heure : présentation et fenêtres claires de 7 h à 19 h, sombres la nuit | 3 |  | IA-4 |
| Style | Formules et prix lisibles le jour | 3 |  | IA-5 |
| Culture | Lieux culturels (musées, histoire, jardins, spectacles, savoir) avec pictos | 3 | lieux réels saisis à la main | V44 |
| Culture | Fiche lieu : Y aller, J'ai envie d'y aller | 3 | Y aller = vrai trajet | V44 |
| Sorties | Sorties et commerces de démo, sponsorisé marqué | 1 | exemples | V44 |
| Perso | Passions dans les préférences | 3 |  | V44 |
| Perso | « Pour toi » dans le point du hibou et Actu | 3 |  | V44 |
| Instants | Instants du quartier (Quartier + Actu), disparaissent tout seuls | 2 | instants de démo, rien n'est publié | V44 |
| Instants | Caméra : Alerter / Instant, qui peut voir, durée, position arrondie | 2 | caméra réelle, rien n'est publié | V44 |
| Instants | Signaler un contenu (modération) | 2 |  | V44 |
| Pub | Sponsorisé seulement dans Actu, Découvertes, Bons plans | 1 | emplacements prévus, pas de régie pub | V44 |
| Sécurité | « Situation inquiétante » au lieu de « Présence suspecte » | 3 |  | V44 |
| Navigation | Départ depuis la vraie position GPS (corrige le tracé invisible) | 3 |  | V45 |
| Navigation | Jusqu'à 3 itinéraires au choix (temps, km, heure d'arrivée, alertes, trafic) | 3 |  | V45 |
| Navigation | Conseil du hibou : itinéraire conseillé selon alertes et trafic | 3 |  | V45 |
| Navigation | Tracé violet bien visible + bouchons orange/rouge sur le trajet | 3 |  | V45 |
| Navigation | Bouton Infotrafic sur la carte et pendant le guidage | 3 |  | V45 |
| Navigation | Guidage vocal en français (coupable), carte qui suit et tourne | 3 | voix de l'iPhone | V45 |
| Navigation | Recalcul automatique hors trajet (au plus 1 toutes les 15 s) | 3 |  | V45 |
| Navigation | Alertes Houhou annoncées devant soi pendant le guidage | 3 |  | V45 |
| Navigation | Heure d'arrivée partagée avec Ma tribu | 2 | rien n'est encore envoyé | V45 |
| Navigation | Mode conduite : pas de photo au volant | 3 |  | V45 |
| Navigation | Transports en commun : ouvrir dans Plans ou Google Maps (en attendant IDFM) | 3 | renvoie vers Plans ou Google Maps | V45 |
| Navigation | Toujours une sortie : croix sur chaque fenêtre, glisser vers le bas, geste retour de l'iPhone, Échap | 3 |  | IA-5 |
| Navigation | Pages Actu / Alertes / Quartier : bouton « 🗺️ Carte » et ✕ en haut, glisser vers le bas = carte | 3 |  | IA-5 |
| V46 Recherche | Loupe 🔍 pour lancer, ✕ pour effacer la recherche | 3 |  | V46 |
| V46 Signaler | Signalement uniquement à ma position GPS (jamais au centre de la carte) | 3 | position réelle ; envoi aux voisins simulé | V46 |
| V46 Signaler | « Mes signalements » sur la carte : voir, arrêter, retrouvé | 3 |  | V46 |
| V46 Signaler | Durées courtes : 30 min à 1 h (objet/animal 3 h, +3 h une fois), puis archivé | 3 |  | V46 |
| V46 Signaler | Description pickpocket : bulle Oui / Non + champ libre, vêtements seulement | 3 |  | V46 |
| V46 Signaler | Fiche d'alerte : temps restant + tenue | 3 |  | V46 |
| V46 Stats | Statistiques du quartier sur 12 mois (page Alertes) | 2 | chiffres d'exemple + mes archives | V46 |
| V47 Signaler | Pas de doublon : même chose à moins de 150 m = confirmation ajoutée | 3 | sur le téléphone ; regroupement serveur à faire | V47 |
| V47 Signaler | Limite par personne : pas 2 fois la même chose en 10 min, 6 par heure (sauf urgences) | 3 | sur le téléphone ; limite serveur à faire | V47 |
| V47 Signaler | Alertes de démo qui expirent aussi | 2 |  | V47 |
| V48 Sécurité | Filtre automatique : origine, nationalité, couleur de peau, religion, âge, nom refusés | 3 |  | V48 |
| V48 Signaler | Conseil pickpocket : surveille sac, téléphone, ordinateur en terrasse | 3 |  | V48 |
| IA | Micro 🎙️ dans « Où vas-tu ? » (dictée du téléphone si disponible) | 3 |  | IA-1 |
| IA | Houhou IA dans le menu ; le hibou central ouvre toujours Signaler | 3 |  | IA-1 |
| IA | Conversation Houhou IA (serveur ia.php : OpenAI + Mapbox, clés côté serveur) | 1 | serveur prêt et testé contre des simulations ; en attente des clés OpenAI et Mapbox serveur | IA-1 |
| IA | Recherche simple sans IA (vraies données Mapbox), clairement indiquée | 3 | recherche Mapbox réelle, sans compréhension fine | IA-1 |
| IA | Urgences traitées sans l'IA : 112 et SOS immédiatement | 3 |  | IA-1 |
| IA | Résultats en pictos numérotés sur la carte + zone accessible + bouton effacer | 3 |  | IA-1 |
| IA | Position arrondie (~100 m), quotas par formule, plafond en dollars (mois et jour), anti-abus, suivi de consommation | 2 | testé contre de faux services (13/13) ; réel après installation des clés | IA-1 |
| IA | Appui long sur le hibou = talkie-walkie : « hou-hou », on parle en gardant le doigt, on relâche pour envoyer | 3 | son créé par l'appli ; écoute si la dictée existe, sinon clavier | IA-2 |
| IA | Bouton « Y aller » sur chaque résultat + temps de trajet réels (comparaison Matrix) | 2 | testé contre de faux services (13/13) ; réel après installation des clés | IA-3 |
| IA | Page d'installation des clés par Hakim (hors de www, droits 600, s'efface toute seule) | 2 | testé contre de faux services (13/13) ; réel après installation des clés | IA-3 |
| IA | Tableau de bord administrateur (utilisateurs, questions, coûts, erreurs, temps de réponse, alertes budget, sécurité) | 2 | testé contre de faux services (13/13) ; réel après installation des clés | IA-3 |
| IA | Personnalité du hibou : chaleureux, curieux, humour léger ; ludique, factuel ou sérieux selon le contexte | 2 | testé contre de faux services (13/13) ; réel après installation des clés | IA-3 |

## Règles permanentes

- Les secours d'abord ; jamais d'incitation à intervenir dans une situation violente.
- Alertes essentielles et SOS gratuits pour toujours.
- Aucun point pour s'approcher d'un danger, pour une demande d'aide ou une alerte grave ; points seulement après confirmation.
- Pas de publicité dans les alertes, le SOS, le guidage, le mode senior ni le répertoire ; toujours marquée « Sponsorisé ».
- Signalements sur des situations ou des lieux, jamais sur des personnes identifiables.
- Partage de position temporaire et volontaire ; position arrondie pour les contenus publics.
- Pas de photo ni de publication au volant.
- Recalculs limités (1 toutes les 15 s) pour maîtriser les coûts Mapbox.
- Signalements courts (30 min à 1 h, 6 h maximum pour un objet ou un animal) ; regroupés s'ils sont au même endroit ; limités par personne ; seuls des compteurs anonymes sont archivés.
- Typo arrondie (Fredoka) partout.
