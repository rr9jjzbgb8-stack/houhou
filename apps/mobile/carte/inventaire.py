# Génère FONCTIONNALITES.md à partir de acquis.py
from collections import OrderedDict
from acquis import A,ST
NOM={1:'1 · Interface réalisée',2:'2 · Simulée',3:'3 · Réellement opérationnelle',4:'4 · Testée et validée'}
st=lambda i:(ST[i],'') if isinstance(ST[i],int) else ST[i]
cnt={k:0 for k in NOM}
for i in range(len(A)):cnt[st(i)[0]]+=1
L=['# Houhou bêta — inventaire des fonctionnalités (IA-3)','',
'Source unique : `acquis.py`. Avant chaque version : `tests/test_acquis.py` (tout est encore là) , `tests/test_navigation.py` et `tests/test_signalements.py`, `tests/test_ia.py`, `tests/test_hibou.py`, `tests/ia_serveur/test_serveur.sh` (ça marche vraiment).','',
'## Les 4 statuts','',
"1. **Interface réalisée** : l'écran existe, mais rien ne se passe vraiment derrière.",
"2. **Simulée** : ça réagit comme en vrai, avec des données d'exemple ; rien n'est envoyé à d'autres personnes.",
'3. **Réellement opérationnelle** : fonctionne pour de vrai sur le téléphone.',
"4. **Testée et validée** : un test automatique de fonctionnement passe ET Hakim l'a confirmée sur son iPhone.",'','## Bilan','']
for k in NOM:L.append(f'- {NOM[k]} : **{cnt[k]}**')
L+=['',f'Total : **{len(A)}**.','',
'## Essais iPhone pour passer au statut 4 (navigation)','',
'1. Autoriser la position, chercher un lieu, choisir Voiture : le trajet part bien de ma position.',
'2. Plusieurs itinéraires s\'affichent ; toucher l\'autre change le tracé violet.',
'3. Démarrer : le tracé violet reste visible, la carte suit et tourne.',
'4. La voix annonce les virages ; 🔊 la coupe et la remet.',
"5. Prendre volontairement une autre rue : « Nouvel itinéraire » en moins de 30 s.",
'6. 🚦 Trafic : les bouchons apparaissent en orange et rouge.',
'7. ⏹ Arrêter : le tracé disparaît.',
'8. Transports : « Ouvrir dans Plans » ouvre le trajet en métro/bus.','']
g=OrderedDict()
for i,a in enumerate(A):g.setdefault(a[0].replace('V44 ','').replace('V45 ',''),[]).append(i)
L+=['## Détail','','| Thème | Fonctionnalité | Statut | Précision | Origine |','|---|---|---|---|---|']
for d,ids in g.items():
    for i in ids:
        s,n=st(i);L.append(f'| {d} | {A[i][1]} | {s} | {n} | {A[i][2]} |')
L+=['','## Règles permanentes','']
for r in ["Les secours d'abord ; jamais d'incitation à intervenir dans une situation violente.","Alertes essentielles et SOS gratuits pour toujours.","Aucun point pour s'approcher d'un danger, pour une demande d'aide ou une alerte grave ; points seulement après confirmation.","Pas de publicité dans les alertes, le SOS, le guidage, le mode senior ni le répertoire ; toujours marquée « Sponsorisé ».","Signalements sur des situations ou des lieux, jamais sur des personnes identifiables.","Partage de position temporaire et volontaire ; position arrondie pour les contenus publics.","Pas de photo ni de publication au volant.","Recalculs limités (1 toutes les 15 s) pour maîtriser les coûts Mapbox.","Signalements courts (30 min à 1 h, 6 h maximum pour un objet ou un animal) ; regroupés s'ils sont au même endroit ; limités par personne ; seuls des compteurs anonymes sont archivés.","Typo arrondie (Fredoka) partout."]:
    L.append('- '+r)
open('FONCTIONNALITES.md','w',encoding='utf-8').write('\n'.join(L)+'\n');print(cnt)
