<?php
// MODÈLE — à copier en « ia-config.php » (de préférence dans un dossier « houhou-secrets »
// placé À CÔTÉ de « www », pas dedans). Hakim colle lui-même ses clés : ne jamais les envoyer à personne.
return [
  'openai_cle'          => 'COLLE_ICI_TA_CLE_OPENAI',
  'mapbox_cle'          => 'COLLE_ICI_UN_JETON_MAPBOX_RESERVE_AU_SERVEUR',
  'modele_simple'       => 'gpt-5.4-nano',  // questions simples, le moins cher
  'modele_fort'         => 'gpt-5.4-mini',  // circuits, comparaisons
  'quota_jour_appareil' => 30,              // questions par appareil et par jour
  'plafond_jour_global' => 2000,            // plafond total par jour (maîtrise des coûts)
];
