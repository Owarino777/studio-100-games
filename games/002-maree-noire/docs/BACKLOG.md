# MARÉE NOIRE — plan en cours et backlog

Règle : une idée sort de ce fichier dès qu'elle est intégrée (elle passe alors dans `CHANGELOG.md` et `README.md`).

## Retours de la huitième partie (01/12/2026) — traités

Fait : menus regroupés (Options, Extras), rien d'utilisable depuis le toit ou l'escalier, page du mécanicien déplacée, rechargement porté par la main, audit d'époque de tous les modèles (10 remplacés ou retirés), tests isolés de la sauvegarde du joueur.

Reste :
1. Les postes radio, l'établi et la caisse de bord sont encore des assemblages de blocs : remplacer par `vintage_radio_transceiver` (Poly Haven, CC0) et des modèles d'atelier.
2. Animations capturées (Noyés, bras) : Mixamo exige un compte Adobe et ses fichiers ne peuvent pas aller dans un dépôt public ; sources libres à évaluer : Quaternius (déjà utilisé, CC0), Sketchfab CC0/CC-BY (compte et jeton API du propriétaire).
3. Bassin de marée (lot 4) : plan vu de dessus (boucles, goulots, repères, hauteurs, deux sorties), greybox jouée, puis habillage.

## Retours de la septième partie (01/12/2026) — traités

Fait : page flottante, consigne de départ, cloches réelles, réparation au tapotement, HUD sans cases, sons réels, sauvegarde et reprise, historique, côte et relief, toit accessible, histoire écrite.

Reste de cette demande (« aller encore plus loin ») :
1. **Zone 4, le Bassin de marée** (lot 4) : écluse, passerelles en bois (`modular_wooden_pier`), niveau bas inondé à marée haute ; c'est l'agrandissement de carte promis.
2. **Plus de hauteur partout** : chemin de ronde sur l'enceinte du fort, quai à deux niveaux, labo avec mezzanine.
3. **Modèles réels à la place des assemblages restants** : chalutier (aucun modèle libre d'époque trouvé, à modéliser dans Blender), phare (tour, galerie, lanterne), armes sculptées.
4. **Sons restants** : rechargements, impacts, grille, planches, caisse de bord (Commons ne propose rien de propre ; OpenGameArt refuse les téléchargements automatiques, à récupérer à la main).
5. Pages de quête réécrites pour coller à `STORY.md` (le fort, la Fosse) et une page d'intro trouvée au départ.

## En cours : passe « direction artistique » (suite)

Fait : menus et rejeu, qualité et plafond d'images, matériaux et accessoires Poly Haven, bible artistique.

Fait aussi : Noyés animés (Quaternius), HUD complet, vrais coups de feu et voix, écran Crédits, limites de carte, morts en ragdoll, 4 tenues d'époque, changement d'arme à la molette, munitions lâchées par les Noyés, armes d'époque modélisées avec mécanismes.

Fait aussi (01/12) : retour au menu principal, carte des commandes (pause, écran Commandes, Tab en jeu), coups de feu calés sur le tir, plus de « cloche » aux touches, points, grille payante et zone 2 (le Quai). Plan des zones : `MAP_PLAN.md`.

Fait aussi (01/12, lot 1 de `MAP_PLAN.md`) : zone 3 le Laboratoire, disjoncteur (étape 1 de la quête), remèdes Tonique du Marin et Café de Quart.

Fait aussi (01/12, lot 2) : barricades arrachées et réparées, fusil de chasse, pistolet-mitrailleur, inventaire à deux armes (départ au pistolet), armes au mur, caisse de bord.

Fait aussi (01/12, lot 3) : simulation de l'économie sur 5 manches (test), « double prime », caisse qui coule et remonte ailleurs, établi de la marée, radios (quête, étape 2).

Retours de la sixième partie (lots 2 et 3 joués, manche 7 atteinte) : équilibrage jugé bon ; pas stridents (remplacés par des enregistrements) ; quête finie en 5 minutes (refaite en 7 étapes avec indices) ; apparitions « entre deux pièces » (désormais aux bords, cachées, à 12 m au moins) ; arme qui traversait les objets (repli près des murs) ; mains carrées et rendu « Roblox » (vrais bras à doigts, pièces chanfreinées) ; HUD et game design à approfondir (direction typographique 1974).

Limites connues : le pistolet-mitrailleur réutilise le son du fusil joué plus aigu ; les prix affichés sur les panneaux (caisse, établi, armes au mur) sont écrits à la création, à reconstruire si un prix change en cours de partie.

Pistes de qualité ensuite : modèles d'armes sculptés (au lieu d'assemblages), animations de rechargement des bras, visages des Noyés, sons dédiés au pistolet-mitrailleur.

Reste, dans l'ordre (détail dans `MAP_PLAN.md`) :
1. **Lot 4** : le Bassin de marée, la marée (haute / basse), pièges, manches de grande marée, quête étapes 3 et 4.
2. **Armes, suite** : sons de rechargement synchronisés sur le chargeur, fumée à la bouche, inspection de l'arme, armoire à munitions payante à l'étape 2.
3. **Sons restants** : rechargement, impacts, pas sur béton, ressac réel (Freesound CC0 « Ocean Waves and Wind »).

## Retours de la première partie (30/11/2026)

- Recul très bien, tirs à la tête très bien ; sons « pas ouf » (en partie remplacés) ; joueur bloqué pour rejouer (corrigé) ; demande de performances, d'un HUD complet, de réalisme et de cohérence (en cours).
- Deuxième partie : chute dans le vide en sortant par une brèche (corrigé, voir `TECHNIQUES.md`).
- Troisième partie : Noyés appréciés ; animation de mort qui semble figée (cause trouvée : les animations de mort visaient un autre squelette ; remplacées par un ragdoll) ; apparence enrichie (tenues) ; plus aucune sortie de carte ; changement d'arme difficile à trouver (molette, touche rapide, liste à l'écran).
- Quatrième partie : mort en ragdoll appréciée ; les Noyés tombaient à chaque tir à la tête (corrigé : simple secousse) ; tenues « parfaites » ; demandes : récupérer des munitions (fait), armes plus belles (fait).
- Cinquième partie : retour au menu impossible (fait), touches introuvables en jeu (fait), « cloche » aiguë aux tirs (fait : c'étaient les sons de touche), décalage des coups de feu (fait : 232 et 347 ms de bruit avant la détonation), suite de la carte avec portes (zone 2 faite), question Steam / Roblox (`PUBLISHING.md`).
- Idées notées : visages plus marqués (texture ou modèle de tête), Noyés qui rampent après une perte de jambe, son de chute du corps.

## Étape 2 — boucle de survie

- Points : touche, élimination, bonus de tir à la tête.
- Barricades aux brèches : les Noyés les arrachent planche par planche, le joueur les répare (points).
- Portes payantes qui ouvrent de nouvelles zones (le laboratoire, le quai, le phare).
- Écran de fin de partie avec statistiques.

## Étape 3 — économie

- Armes au mur ; caisse de bord (arme aléatoire) ; remèdes (vitesse de rechargement, santé, endurance) ; amélioration d'arme.
- Troisième et quatrième armes (fusil à pompe, fusil de précision).

## Étape 4 — secrets et marée

- Quête cachée en plusieurs étapes : fréquences radio, régulateur de marée, phare.
- Marée qui change la carte toutes les N manches.

## Idées

- Noyé « sirène » qui crie et attire la horde ; Noyé « scaphandrier » blindé (tête protégée).
- Animations de personnages et vrais modèles (assets libres de droits unifiés par l'éclairage).
- Coop en ligne, plus tard seulement.
- Réglages : champ de vision, sensibilité, qualité graphique, touches.
