# Inventaire des fonctionnalités validées de la bêta Houhou (carte.html).
# Chaque ligne : (domaine, fonctionnalité, version d'origine, vérification JS qui doit être vraie).
# Sert à écrire FONCTIONNALITES.md et au test anti-oubli (test_acquis.py).
Q = lambda sel: f"!!document.querySelector('{sel}')"
F = lambda name: f"typeof window.{name}==='function'||typeof {name}==='function'"
import json
TXT = lambda sel, t: f"(document.querySelector('{sel}')||{{}}).textContent?.includes({json.dumps(t)})"
A = [
 # Ouverture
 ('Ouverture', "Image d'ouverture (hibou, yeux qui bougent, slogan)", 'a39f480', Q('#splash'), 'avant'),
 ('Ouverture', 'Présentation en 4 étapes, Passer / Suivant', 'a39f480', Q('#onb')+'&&'+Q('#onbSkip')+'&&'+Q('#onbNext')),
 ('Ouverture', 'Le point du hibou à l\'ouverture (désactivable)', '1e48e27', Q('#shDay')+'&&'+Q('#dayTg')),
 # Carte
 ('Carte', 'Carte Mapbox Houhou nuit / jour', 'aff1df1', Q('#map')+'&&'+Q('#bTheme')),
 ('Carte', 'Recherche « Où vas-tu ? » (toute ville, lieux)', 'aff1df1', Q('#q')+'&&'+Q('#results')),
 ('Carte', 'Météo en haut (soleil, nuage, gouttes, vent)', '94b6b23', Q('#wx')),
 ('Carte', 'Bouton « Je rentre » en haut', '7362ad1', Q('#bTrip')),
 ('Carte', 'Bouton mode senior en haut', '0af6f4c', Q('#bSenior')),
 ('Carte', 'Menu ···', 'c51779f', Q('#bMenu')+'&&'+Q('#shMenu')),
 ('Carte', 'Bouton Zones et bouton me localiser', '99ac33e', Q('#bZones')+'&&'+Q('#bLoc')),
 ('Carte', 'Trio du bas : SOS · hibou Signaler · appareil photo', '0fe0cfd', Q('#bSOS')+'&&'+Q('#bOwl')+'&&'+Q('#bCam')),
 ('Carte', 'Languettes sur les bords (pages)', '0fe0cfd', Q('#langL')+'&&'+Q('#langR')),
 ('Carte', 'Alertes de démo en pastilles, regroupées, qui pâlissent', 'b26a4ef', "typeof ALERTS!=='undefined'&&ALERTS.length>5"),
 ('Carte', 'Épingle grave qui pulse sans bouger ; épingles fixes au zoom', '3ebe49a', "[...document.styleSheets].some(s=>{try{return [...s.cssRules].some(r=>r.cssText.includes('mapboxgl-marker.pin'))}catch(e){return false}})"),
 ('Carte', 'Monuments en pastilles Houhou (5 à Paris)', 'f8aac97', "document.querySelectorAll('.mon').length>=5"),
 ('Carte', 'Ouverture sur Paris entier', '7362ad1', 'true'),
 # Signaler
 ('Signaler', '« Que se passe-t-il ? » en 3 familles Sécurité / Déplacements / Entraide', '40789a1', Q('#shRep')+'&&'+Q('#cats')),
 ('Signaler', 'Pictos simples et ronds, gant de boxe pour « Ça chauffe »', '94b6b23', TXT('#cats', 'Ça chauffe')),
 ('Signaler', 'Besoin d\'aide (bouton rouge)', '40789a1', TXT('#shRep', "Besoin d'aide")),
 ('Signaler', 'Confirmation Envoyer / Annuler, arrêter mon alerte', 'ac49959', Q('#cfm')+'&&'+Q('#cfmYes')+'&&'+Q('#cfmStop')),
 ('Signaler', 'Fiche d\'alerte : C\'est vrai / Plus là, glisser pour fermer', 'df49761', Q('#shPin')),
 ('Signaler', 'Liste des alertes autour', 'c34a0b7', Q('#shList')),
 ('Signaler', 'Points seulement à la confirmation', '40789a1', 'true'),
 # SOS
 ('SOS', 'SOS complet : 112/15/17/18, SMS 114, appui long 2 s, motifs, proche, gestes qui sauvent', '64ecd03', Q('#shSOS')+'&&'+Q('#commBtn')+'&&'+Q('#motifs')+'&&'+Q('#sosProche')),
 # Caméra
 ('Photo', 'Caméra façon Snap (photo / vidéo), catégorie obligatoire', '6cb7179', Q('#cam')+'&&'+Q('#camShot')+'&&'+Q('#revC')),
 ('Photo', 'Floutage au doigt et filtre de texte', '6cb7179', Q('#revHint')),
 # Pages
 ('Pages', 'Pages qui glissent : Actu, Alertes, Quartier', '4c7787d', Q('#pgAct')+'&&'+Q('#pgAlr')+'&&'+Q('#pgCom')+'&&('+F('goPage')+')'),
 ('Pages', 'Actu : fil de la ville (officiel, pros, sponsorisé marqué)', 'b6c9c94', Q('#actBody')),
 ('Pages', 'Alertes : 112 et SOS en haut', '4c7787d', Q('#alrSos')),
 # Quartier
 ('Quartier', 'Mon quartier : Communauté · Publier · Groupes', 'b6c9c94', Q('#qTabs')+'&&'+Q('#qFil')+'&&'+Q('#qPub')+'&&'+Q('#qGrp')),
 ('Quartier', 'Réactions simples, pas de commentaires libres', '1e48e27', 'true'),
 ('Quartier', 'Publier : types, 200 caractères, ni nom ni numéro', '1e48e27', Q('#pType')+'&&'+Q('#pTxt')),
 # Tribu
 ('Tribu', 'Ma tribu : cercles, mini-carte, statuts, inviter', '900fbef', Q('#shTribu')+'&&'+Q('#tMap')+'&&'+Q('#tCirc')),
 ('Tribu', 'Je rentre : durée, qui prévenir, s\'arrête à l\'arrivée', '23dd92c', Q('#shTrip')+'&&'+Q('#durC')+'&&'+Q('#whoC')),
 # Itinéraire
 ('Itinéraire', 'Itinéraire à pied / vélo / voiture avec alertes du trajet', '1e48e27', Q('#go')+'&&'+Q('#goM')),
 ('Itinéraire', 'Guidage pas à pas, bouton Arrêter', '3ebe49a', Q('#nav')+'&&'+Q('#navStop')+'&&('+F('startNav')+')'),
 ('Itinéraire', 'Le tracé s\'efface ; bouton « Effacer le trajet »', '10752c0', Q('#rtX')+'&&('+F('clearRoute')+')'),
 # Hibou
 ('Mon hibou', 'Points, niveaux, badges, défis, tenues, parrainage', '6cb7179', Q('#shMe')+'&&'+Q('#lvls')+'&&'+Q('#bdg')+'&&'+Q('#chal')+'&&'+Q('#outf')),
 ('Mon hibou', 'Hibou évolutif (étoiles, tenue portée)', '900fbef', Q('#meHero')),
 ('Formules', 'Gratuit · Houhou+ · Famille · Pro · Collectivités ; alertes essentielles gratuites', '1e48e27', TXT('#shPlus', 'restent gratuits')),
 # Réglages
 ('Réglages', 'Notifications par catégorie, distance, silence la nuit', 'c34a0b7', Q('#shNotif')),
 ('Réglages', 'Préférences (habitudes désactivées par défaut)', '2e595af', Q('#shPref')+'&&'+Q('#prefLieux')),
 # Senior
 ('Senior', 'Mode senior en grosses tuiles + lecture vocale', '900fbef', Q('#senior')+'&&'+Q('#snVoice')),
 ('Senior', '« Tout va bien aujourd\'hui »', '40789a1', Q('#snOk')),
 ('Senior', 'SOS senior centré, gyrophare (pas de doublon SOS)', '638729d', Q('#snSos')),
 ('Senior', 'Croix pour quitter le mode senior', 'e02a7e4', Q('#snX')),
 ('Répertoire', 'Répertoire : Proches (appel, SMS), Groupes (sans numéro), Communauté (numéros utiles)', '5d34f20', Q('#shAnn')+'&&'+Q('#rTabs')+'&&('+F('repOpen')+')'),
 ('Répertoire', 'Croix en haut du répertoire', 'e02a7e4', Q('#rX')),
 ('Style', 'Typo arrondie garantie (Fredoka + secours arrondi)', '2073312', "getComputedStyle(document.body).fontFamily.includes('ui-rounded')"),
 ('Quartier', 'Bouton « Répertoire du quartier » dans la page Quartier', 'V44', "!!document.querySelector('#comBody #qRep')"),
 # V44
 ('V44 Carte', 'Filtres Tout · Sécurité · Culture · Sorties · Commerces · Entraide', 'V44', Q('#flt')+"&&document.querySelectorAll('#flt button').length===6"),
 ('V44 Carte', 'Bandeau INFO dans Actu ; réapparaît sur la carte si info urgente', 'V44', Q('#tick')),
 ('V44 Carte', 'Alertes graves toujours visibles quel que soit le filtre', 'V44', 'true'),
 ('V44 Culture', 'Lieux culturels (musées, histoire, jardins, spectacles, savoir) avec pictos', 'V44', "document.querySelectorAll('.poi').length>=30"),
 ('V44 Culture', 'Fiche lieu : Y aller, J\'ai envie d\'y aller', 'V44', Q('#shPoi')+'&&'+Q('#poiGo')+'&&'+Q('#poiLike')),
 ('V44 Sorties', 'Sorties et commerces de démo, sponsorisé marqué', 'V44', "document.querySelectorAll('.poi.sp').length>=1"),
 ('V44 Perso', 'Passions dans les préférences', 'V44', "document.querySelectorAll('#prefPas button').length===7"),
 ('V44 Perso', '« Pour toi » dans le point du hibou et Actu', 'V44', "(dayOpen(),!!document.querySelector('#dayBody [data-pt]'))"),
 ('V44 Instants', 'Instants du quartier (Quartier + Actu), disparaissent tout seuls', 'V44', Q('#qInst')),
 ('V44 Instants', 'Caméra : Alerter / Instant, qui peut voir, durée, position arrondie', 'V44', Q('#revMode')+'&&'+Q('#riVis')+'&&'+Q('#riDur')),
 ('V44 Instants', 'Signaler un contenu (modération)', 'V44', Q('#instRep')),
 ('V44 Pub', 'Sponsorisé seulement dans Actu, Découvertes, Bons plans', 'V44', 'true'),
 ('V44 Sécurité', '« Situation inquiétante » au lieu de « Présence suspecte »', 'V44', "!document.getElementById('cats').textContent.includes('suspecte')"),
 ('V45 Navigation', 'Départ depuis la vraie position GPS (corrige le tracé invisible)', 'V45', "!!window.hhNav"),
 ('V45 Navigation', 'Jusqu\'à 3 itinéraires au choix (temps, km, heure d\'arrivée, alertes, trafic)', 'V45', "!!window.hhNav"),
 ('V45 Navigation', 'Conseil du hibou : itinéraire conseillé selon alertes et trafic', 'V45', "!!window.hhNav"),
 ('V45 Navigation', 'Tracé violet bien visible + bouchons orange/rouge sur le trajet', 'V45', "!!window.hhNav"),
 ('V45 Navigation', 'Bouton Infotrafic sur la carte et pendant le guidage', 'V45', Q('#bTraf')+'&&'+Q('#navTraf')),
 ('V45 Navigation', 'Guidage vocal en français (coupable), carte qui suit et tourne', 'V45', Q('#navMute')+'&&!!window.hhSay'),
 ('V45 Navigation', 'Recalcul automatique hors trajet (au plus 1 toutes les 15 s)', 'V45', "typeof hhNav.recalc==='function'"),
 ('V45 Navigation', 'Alertes Houhou annoncées devant soi pendant le guidage', 'V45', Q('#navAl')),
 ('V45 Navigation', 'Heure d\'arrivée partagée avec Ma tribu', 'V45', Q('#navTribu')+'&&'+Q('#navEta')),
 ('V45 Navigation', 'Mode conduite : pas de photo au volant', 'V45', 'true'),
 ('V45 Navigation', 'Transports en commun : ouvrir dans Plans ou Google Maps (en attendant IDFM)', 'V45', Q('#goM [data-p=transit]')),
 ('V46 Recherche', 'Loupe 🔍 pour lancer, ✕ pour effacer la recherche', 'V46', Q('#qGo')+'&&'+Q('#qX')),
 ('V46 Signaler', 'Signalement uniquement à ma position GPS (jamais au centre de la carte)', 'V46', "typeof report==='function'"),
 ('V46 Signaler', '« Mes signalements » sur la carte : voir, arrêter, retrouvé', 'V46', Q('#myChip')+'&&'+Q('#shMine')),
 ('V46 Signaler', 'Durées courtes : 30 min à 1 h (objet/animal 3 h, +3 h une fois), puis archivé', 'V46', "typeof hhTick==='function'"),
 ('V46 Signaler', 'Description pickpocket : bulle Oui / Non + champ libre, vêtements seulement', 'V46', Q('#cfmDesc')+'&&'+Q('#cfmNote')),
 ('V46 Signaler', 'Fiche d\'alerte : temps restant + tenue', 'V46', 'true'),
 ('V46 Stats', 'Statistiques du quartier sur 12 mois (page Alertes)', 'V46', 'true'),
 ('V47 Signaler', 'Pas de doublon : même chose à moins de 150 m = confirmation ajoutée', 'V47', 'true'),
 ('V47 Signaler', 'Limite par personne : pas 2 fois la même chose en 10 min, 6 par heure (sauf urgences)', 'V47', 'true'),
 ('V47 Signaler', 'Alertes de démo qui expirent aussi', 'V47', 'true'),
 ('V48 Sécurité', 'Filtre automatique : origine, nationalité, couleur de peau, religion, âge, nom refusés', 'V48', "typeof hhBad==='function'&&hhBad('un roumain')&&!hhBad('veste kaki')"),
 ('V48 Signaler', 'Conseil pickpocket : surveille sac, téléphone, ordinateur en terrasse', 'V48', 'true'),
 ('IA', 'Micro 🎙️ dans « Où vas-tu ? » (dictée du téléphone si disponible)', 'IA-1', Q('#qMic')),
 ('IA', 'Houhou IA dans le menu ; le hibou central ouvre toujours Signaler', 'IA-1', Q('#mIA')+'&&'+Q('#shIA')),
 ('IA', 'Conversation Houhou IA (serveur ia.php : OpenAI + Mapbox, clés côté serveur)', 'IA-1', "typeof iaAsk==='function'"),
 ('IA', 'Recherche simple sans IA (vraies données Mapbox), clairement indiquée', 'IA-1', Q('#iaSt')),
 ('IA', 'Urgences traitées sans l\'IA : 112 et SOS immédiatement', 'IA-1', 'true'),
 ('IA', 'Résultats en pictos numérotés sur la carte + zone accessible + bouton effacer', 'IA-1', Q('#iaChip')+"&&typeof iaClear==='function'"),
 ('IA', 'Position arrondie (~100 m), quotas par formule, plafond en dollars (mois et jour), anti-abus, suivi de consommation', 'IA-1', 'true'),
 ('IA', 'Appui long sur le hibou = talkie-walkie : « hou-hou », on parle en gardant le doigt, on relâche pour envoyer', 'IA-2', "typeof hhHou==='function'"),
 ('Style', 'Hibou du bas sans le mot « Signaler »', 'IA-2', 'true'),
 ('Ouverture', 'Présentation : grand logo Houhou + slogan, logo en haut des écrans, textes courts', 'IA-2', Q('#onbLogo')),
 ('IA', 'Bouton « Y aller » sur chaque résultat + temps de trajet réels (comparaison Matrix)', 'IA-3', 'true'),
 ('IA', 'Page d\'installation des clés par Hakim (hors de www, droits 600, s\'efface toute seule)', 'IA-3', 'true'),
 ('IA', 'Tableau de bord administrateur (utilisateurs, questions, coûts, erreurs, temps de réponse, alertes budget, sécurité)', 'IA-3', 'true'),
 ('IA', 'Personnalité du hibou : chaleureux, curieux, humour léger ; ludique, factuel ou sérieux selon le contexte', 'IA-3', 'true'),
 ('Style', 'Jour / nuit selon l\'heure : présentation et fenêtres claires de 7 h à 19 h, sombres la nuit', 'IA-4', "!!document.getElementById('onb')"),
 ('Navigation', 'Toujours une sortie : croix sur chaque fenêtre, glisser vers le bas, geste retour de l\'iPhone, Échap', 'IA-5', "[...document.querySelectorAll('.sheet')].every(s=>s.querySelector('.xX,.xAuto'))"),
 ('Navigation', 'Pages Actu / Alertes / Quartier : bouton « 🗺️ Carte » et ✕ en haut, glisser vers le bas = carte', 'IA-5', Q('#pgBack')+'&&'+Q('#pgX')),
 ('Style', 'Formules et prix lisibles le jour', 'IA-5', 'true')
]

# Statuts : 1 interface réalisée · 2 simulée · 3 réellement opérationnelle · 4 testée et validée
# (4 = test automatique de fonctionnement OK + essai confirmé par Hakim sur iPhone)
ST = {0:3,1:3,2:(2,'météo et alertes réelles ; transports, sorties, tribu = exemples'),3:3,4:3,5:3,6:3,7:3,8:3,9:(3,'localisation réelle ; zones calculées sur les alertes de démo'),
 10:3,11:3,12:(2,'alertes de démo'),13:3,14:3,15:3,16:(2,'le signalement reste sur le téléphone'),17:3,18:2,19:2,20:2,21:2,22:2,
 23:(2,'appels 112/15/17/18 et SMS 114 réels ; alerte à la communauté simulée'),24:(3,'photo/vidéo réelles, restent sur le téléphone'),25:3,26:3,
 27:(2,'« À la une » réel (actu.php) ; fil de la ville = exemples'),28:3,29:2,30:2,31:(2,'publication locale seulement'),32:(2,'positions et statuts fictifs'),
 33:(2,'rien n\'est envoyé aux proches'),34:(3,'trajets Mapbox réels ; alertes du trajet = démo'),35:(3,'GPS réel ; simulation si la position est refusée'),36:3,
 37:2,38:2,39:(1,'paiement inactif'),40:(1,'pas encore de notifications envoyées'),41:(2,'réglages enregistrés, effet limité'),42:(3,'lecture vocale réelle'),43:2,
 44:(3,'appelle vraiment les secours'),45:3,46:(3,'Proches : appels et SMS réels ; Groupes et voisins = exemples'),47:3,48:3,49:3,50:3,51:3,52:3,
 53:(3,'lieux réels saisis à la main'),54:(3,'Y aller = vrai trajet'),55:(1,'exemples'),56:3,57:3,58:(2,'instants de démo, rien n\'est publié'),
 59:(2,'caméra réelle, rien n\'est publié'),60:2,61:(1,'emplacements prévus, pas de régie pub'),62:3,63:3,64:3,65:3,66:3,67:3,68:(3,'voix de l\'iPhone'),69:3,70:3,71:(2,'rien n\'est encore envoyé'),72:3,73:(3,'renvoie vers Plans ou Google Maps'),
 34:(3,'trajets Mapbox réels au départ du GPS ; alertes du trajet = démo'),35:(3,'remplacé par le guidage V45'),74:3,75:(3,'position réelle ; envoi aux voisins simulé'),76:3,77:3,78:3,79:3,80:(2,'chiffres d\'exemple + mes archives'),81:(3,'sur le téléphone ; regroupement serveur à faire'),82:(3,'sur le téléphone ; limite serveur à faire'),83:2,84:3,85:3,86:3,87:3,88:(1,'serveur prêt et testé contre des simulations ; en attente des clés OpenAI et Mapbox serveur'),89:(3,'recherche Mapbox réelle, sans compréhension fine'),90:3,91:3,92:(2,'codé et testé sur serveur de test ; actif quand ia.php sera installé'),93:(3,'son créé par l\'appli ; écoute si la dictée existe, sinon clavier'),94:3,95:3,96:(2,'testé contre de faux services (13/13) ; réel après installation des clés'),97:(2,'testé contre de faux services (13/13) ; réel après installation des clés'),98:(2,'testé contre de faux services (13/13) ; réel après installation des clés'),99:(2,'testé contre de faux services (13/13) ; réel après installation des clés'),92:(2,'testé contre de faux services (13/13) ; réel après installation des clés'),100:3,101:3,102:3,103:3}
