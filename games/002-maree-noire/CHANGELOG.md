# MARÉE NOIRE — journal du jeu

## 2026-12-01 — Morts en ragdoll, tenues des Noyés, changement d'arme

- Mort des Noyés « figée » : cause trouvée (les animations de mort et d'impact visaient un autre squelette et ne jouaient pas) ; remplacée par une mort physique qui garde l'élan et la poussée de la balle, puis le corps s'enfonce.
- 4 tenues de 1974 (ciré et suroît, bleu de chauffe, marinière, pull et bonnet), accrocs, algues, bottes, visage creusé ; un seul matériau partagé.
- Changement d'arme : molette, touche rapide (A en AZERTY, Q en QWERTY), liste des armes avec leurs touches, rappel des commandes au titre et en pause.
- Tests de scène : 35 (effondrement, ragdoll d'un seul tenant, molette, touche rapide).

## 2026-11-30 — Limites de carte, Noyés animés, HUD et sons

- Chute dans le vide corrigée : barricades visibles et collision réservée au joueur aux brèches, filet de sécurité ; test vérifié en échec sans la barricade.
- Noyés animés : mannequin et 7 animations Quaternius (CC0) extraits en 448 Ko ; matériau « noyé » ; zone de tir à la tête qui suit l'os animé.
- HUD : barre de santé, munitions, invites contextuelles, anneau de rechargement, direction des coups reçus.
- Vrais coups de feu (CC-BY 3.0, crédités) et 6 voix de Noyé (CC0), 88 Ko au total ; écran Crédits.
- Fusil CC0 testé puis écarté ; documentation des techniques retenues.

## 2026-11-30 — Rejeu, performances et début de direction artistique

- Menus titre, pause et mort à boutons ; « Rejouer » relance directement ; Échap ne quitte plus le jeu.
- Préréglages Basse à Ultra, plafond d'images par seconde (60 par défaut), compteur F3, réglages sauvegardés ; mesure sur RTX 4060 Laptop.
- Textures et accessoires CC0 Poly Haven ; flaques seulement là où l'eau s'accumule ; lampe cyan au laboratoire.
- Corrigés : menus collés en haut à gauche, voile sombre qui couvrait le jeu, manche qui traversait la caméra, flash trop gros.
- Bible artistique et inspiration ZombieSeasons ; 16 tests de scène.

## 2026-11-30 — Étape 1 : ressenti du tir

- Concept original (station océanographique bretonne, 1974, les Noyés), repérage de marché sourcé, GDD d'une page.
- Projet Godot 4.7.2 Forward+ autonome dans `games/002-maree-noire`.
- Armes en données avec cadence sur horloge, recul en décalage, dispersion en disque, visée, perte de dégâts à distance, multiplicateurs de tête.
- Contrôleur FPS (champ de vision horizontal de 90°, sprint, saut, balancement), arme en main éclairée sur sa propre couche, avec mains.
- Noyés avec navigation, temps d'élan avant l'attaque, recul à l'impact, chute.
- Cour de la station : sol mouillé réfléchissant, lampes au sodium, phare dans le brouillard volumétrique.
- HUD : réticule dynamique, marqueurs de touche, munitions, vignettes ; pause et mort.
- Sons procéduraux ; manches de prototype.
- Tests : 43 sur la logique, 10 en scène ; 5 captures du vrai rendu.
