# Charte graphique Houhou — v1, définitive et verrouillée (9 décembre 2026)

Références maîtresses (font foi) : `ref-1-lancement.png`, `ref-3-nuit.png`, `ref-2-jour.png`.
Copie permanente : canvas « Houhou – Page d'accueil, pistes », page « Charte officielle (verrouillée) ».
Brief d'origine : `brief-charte.txt`.

## Règles non négociables
Logo, mascotte, slogan et palette inchangés. On garde les immeubles et leurs fenêtres éclairées, les halos, les ombres, les dégradés, les arbres, les monuments et les chemins en pointillés. Les boutons sont bombés, jamais génériques. Pas d'appli minimaliste, on ne repart pas de zéro, et on ne réinterprète pas les visuels.

## Jetons (repris dans la bêta, bloc CSS « CHARTE HOUHOU v1 », et dans l'appli Expo, `theme.ts`)
| Rôle | Jour | Nuit |
|---|---|---|
| Fond | #FBF3E4 | #1E1A3E |
| Terre / carte | #FFFCF6 | #25214D |
| Rues | #FFFFFF | #383166 |
| Seine | #86DAF0 (bord #BDEEF8) | #2E66C2 (bord #1F3F86) |
| Parcs | #CFEAAE, arbres #6DBA4A | #2B5A4E, arbres #3E7A5E |
| Radar | #F7C548 + halo | #F2B54A + halo plus fort |
| Texte | #2E1A4A | #FFFFFF |
| Texte secondaire | #6F5C8F | #B9B2E6 |
| Arrondissements | #8A86E8 | #B5AEFC |
| Boutons | blanc, ombre #E9DCC6 | verre #463E82 → #332C66, contour #6B61B8 lumineux |
| Bandeau INFO | #4A2C78 → #3A2163 | #332C66, contour #4F4696 |
| Immeubles | #CBBFE6, fenêtres #FFE2A6 | #2A2452, fenêtres #F7C255 |
| Lancement | toujours nuit : #140B3C → #1B1253 → #2A1C72, halo #5B3FD0, anneaux #C1AEFE | |

Communs : hibou en dégradé #6EA8FA → #4A7FEA → #2A4FCB, bec #F7C548 · SOS #F04556 → #C81F33 · pastille bêta et INFO #FFE066 → #F5C232 · anneau caméra #4A85E6.
Typo : Fredoka (épaisse, arrondie). « houhou » en minuscules au lancement.

## Animations autorisées (discrètes)
Clignement des yeux, regard gauche-droite, sourcils, lévitation et anneaux, repères qui pulsent, fenêtres qui s'allument à la tombée de la nuit, transition douce jour/nuit, petites variations météo. Tout est coupé si le téléphone demande moins d'animations.

## Carte précise (appli Expo)
Mapbox (style personnalisé dans Mapbox Studio, avec ces couleurs) ou Google Maps (style JSON), avec les couches qui apparaissent au zoom : villes, communes, arrondissements, quartiers, avenues, rues, bâtiments, commerces, numéros, métro, monuments, parcs, passages piétons, pistes cyclables.
Par-dessus, les calques Houhou ne bougent pas : radar, repères, zones, monuments illustrés, immeubles, mascotte.
La carte s'intègre à Houhou, jamais l'inverse : pas de carte standard.
Note : la bêta hébergée ne peut pas charger de tuiles de carte (accès internet bloqué), donc ça se fera dans l'appli Expo.
