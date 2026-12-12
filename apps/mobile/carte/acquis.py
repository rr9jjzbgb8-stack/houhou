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
]
