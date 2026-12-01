# MARÉE NOIRE — plan en cours et backlog

Règle : une idée sort de ce fichier dès qu'elle est intégrée (elle passe alors dans `CHANGELOG.md` et `README.md`).

## En cours : passe « direction artistique » (suite)

Fait : menus et rejeu, qualité et plafond d'images, matériaux et accessoires Poly Haven, bible artistique.

Fait aussi : Noyés animés (Quaternius), HUD complet, vrais coups de feu et voix, écran Crédits, limites de carte, morts en ragdoll, 4 tenues d'époque, changement d'arme à la molette, munitions lâchées par les Noyés, armes d'époque modélisées avec mécanismes.

Fait aussi (01/12) : retour au menu principal, carte des commandes (pause, écran Commandes, Tab en jeu), coups de feu calés sur le tir, plus de « cloche » aux touches, points, grille payante et zone 2 (le Quai). Plan des zones : `MAP_PLAN.md`.

Fait aussi (01/12, lot 1 de `MAP_PLAN.md`) : zone 3 le Laboratoire, disjoncteur (étape 1 de la quête), remèdes Tonique du Marin et Café de Quart.

Fait aussi (01/12, lot 2) : barricades arrachées et réparées, fusil de chasse, pistolet-mitrailleur, inventaire à deux armes (départ au pistolet), armes au mur, caisse de bord.

Fait aussi (01/12, lot 3) : simulation de l'économie sur 5 manches (test), « double prime », caisse qui coule et remonte ailleurs, établi de la marée, radios (quête, étape 2).

À valider en jeu (le propriétaire n'a pas encore joué ces lots) : départ au pistolet seul, prix, rythme des barricades (environ 6,5 s pour dégager une brèche), plafond de 200 points de réparation par manche.

Limites connues : le pistolet-mitrailleur réutilise le son du fusil joué plus aigu ; les prix affichés sur les panneaux (caisse, établi, armes au mur) sont écrits à la création, à reconstruire si un prix change en cours de partie.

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
