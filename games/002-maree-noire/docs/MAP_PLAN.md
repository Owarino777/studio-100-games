# MARÉE NOIRE — plan complet, de bout en bout

Ce document décrit le jeu fini et l'ordre pour y arriver. Il reprend les **conventions** du genre « survie par manches avec carte qui s'ouvre et quête cachée » (le genre des modes zombies et de Sker Ritual) sans copier aucun jeu : lieu, histoire, ennemis, objets et noms sont propres à MARÉE NOIRE.

## 1. La promesse

> Kerlann, presqu'île bretonne, novembre 1974. La station océanographique a pompé quelque chose au fond de la fosse. À chaque marée, les Noyés remontent. Tenez, ouvrez la station, rallumez-la, et découvrez ce que le phare appelle.

Piliers :
1. **Le tir d'abord** : recul, tête, sons, retour visuel (déjà validé par le propriétaire).
2. **La station se mérite** : chaque porte, chaque remède, chaque arme coûte des points gagnés en jouant.
3. **La marée rythme tout** : manches, zones inondées, quête.
4. **Le secret** : une quête en étapes que l'on découvre en explorant, jamais expliquée en clair.

## 2. La boucle

Manche → points (touches, éliminations, barricades réparées) → dépenses (portes, armes, remèdes, caisse, établi) → manche plus dure. Entre les manches, la « marée basse » laisse 6 s pour respirer et dépenser.

## 3. Les systèmes

| Système | Ce que c'est à Kerlann | Règles | État |
|---|---|---|---|
| Points | primes de la Marine | 10 / touche, 70 / élimination, 110 à la tête | fait |
| Portes | grilles, rideaux de fer, portes étanches | prix croissant 750 → 1 500 ; [E] ; navigation recalculée | fait (Quai) |
| Munitions | boîtes lâchées, caisse de la Marine | adaptatives au stock du joueur | fait |
| **Le courant** | disjoncteur de la salle des machines | coupé au départ : labo dans le noir, remèdes et établi éteints ; [E] le rétablit | lot 1 |
| **Remèdes** | flacons d'apothicaire de la station, à boire | effets permanents jusqu'à la mort, il faut le courant | lot 1 |
| Armes au mur | râteliers peints | arme, ou munitions à moitié prix | fait |
| Barricades | planches que les Noyés arrachent | réparer avec [E] (maintenir) : 10 pts, 200 max par manche | fait |
| Caisse de bord | coffre de marin, arme au hasard | 950 pts ; faisceau de lumière, roulette, 8 s pour prendre ; coule après 4 tirages et remonte dans une zone ouverte | fait |
| Établi de la marée | établi de la salle des machines, il faut le courant | 2 500 pts : dégâts ×1,7, chargeur et réserve ×1,5, nom « Grande Marée » (marée haute : lot 4) | fait |
| Bonus de manche | objets lâchés rares | munitions pleines et « double prime » (fait) ; « tout le monde à genoux » (lot 4) | en partie |
| Pièges | vanne de vapeur, filet électrifié | payants, 30 s, il faut le courant | lot 4 |
| La marée | haute / basse toutes les 3 manches | inonde le Bassin, ouvre la digue du phare | lot 4 |
| Manches spéciales | « nuit de grande marée » | toutes les 5 manches : brouillard épais, Noyés rapides | lot 4 |
| Boss | « le Gardien de la fosse » | manche 10 et final de la quête | lot 5 |

### Remèdes (noms et effets originaux)

| Remède | Effet | Prix | Où |
|---|---|---|---|
| Tonique du Marin | santé 100 → 160 | 2 500 → 1 500 au début (accessible) | salle des cuves (labo) |
| Café de Quart | rechargement 35 % plus rapide | 2 000 → 1 000 | hangar du Quai |
| Sel de Fosse | sprint plus long, santé qui revient plus vite | 1 500 | bassin (lot 4) |
| Rhum de l'Écluse | une seconde chance : se relever une fois | 1 500 | phare (lot 5) |

## 4. Les zones

| # | Zone | Accès | Contenu | Lot |
|---|---|---|---|---|
| 1 | **La Cour** | départ | 4 brèches, labo central fermé, premières armes au mur | fait |
| 2 | **Le Quai** | grille de fer, 750 | chalutier, échelles d'où sortent les Noyés, boîtier électrique, Café de Quart | fait (remède : lot 1) |
| 3 | **Le Laboratoire** | rideau de fer depuis la Cour, 1 000 | salle des cuves (Noyés en formol, Tonique du Marin), salle des machines (disjoncteur), Noyés qui sortent des cuves brisées | fait (lot 1) |
| 4 | **Le Bassin de marée** | portes étanches depuis le Quai et la Cour, 1 250 | fosse, cale, passerelle, écluse, maison de l'éclusier ; fosse inondée à la grande marée ; vanne de chasse ; Sel de Fosse (`BASSIN_PLAN.md`) | fait (lot 4) |
| 6 | **Le Bourg** | Porte du fort au sud de la Cour, 1 000 | glacis, rue de la Cale, venelles, place du calvaire, Café du Port (Lambig de l'Aïeul) | fait (lot 6, `BOURG_PLAN.md`) |
| 7 | **L'Enclos** | porte triomphale ou grille de la venelle, 1 250 | chapelle, cimetière des disparus, ossuaire (croix de cire) | fait (lot 6) |
| 8 | **La Conserverie** | rideau sur la place ou portail du chemin creux, 1 250 | hall, piège à vapeur, cale sur l'anse | fait (lot 6) |
| 9 | **L'Abri du canot** | grille du glacis ou de la venelle, 1 000 | canot de sauvetage, cale vers la mer | fait (lot 6) |
| 5 | **La Digue et le Phare** | grille dans le mur de mer du Bassin, 1 500 | chaussée, terrasse autour du phare, maison du gardien, Rhum de l'Écluse ; escalier de 105 marches, lanterne, galerie, final de la quête | fait (02/12/2026) |

Règles de chaque zone : silhouette repérable de loin, deux sorties au moins, couverts et boucles pour tourner autour des Noyés, apparitions logiques (mer, cuves, égouts), limites crédibles doublées d'une collision « joueur », moins de 10 Mo d'assets, au plus 3 lampes avec ombres visibles en même temps.

## 5. La quête secrète « Ce que le phare appelle » (faite, version longue)

Six pages tapées à la machine, épinglées dans la station, donnent des indices sans donner la réponse ; elles se lisent avec [E] et restent dans le carnet (menu pause).

1. **Le courant** : réarmer le disjoncteur (rapport du chef mécanicien).
2. **Les trois fréquences** : allumer les postes dans l'ordre d'une énigme du journal radio (« ceux qui dorment, ceux qui veillent, ceux que la mer rend ») ; à la craie, seulement des signes. Le phare répond en rouge.
3. **Le Noyé marqué** : yeux rouges, plus coriace, une fois par manche ; tué loin de l'eau il revient ; tué sur le quai, il laisse une fiole (carnet du gardien).
4. **La grande marée** : toutes les 3 manches, la cloche sonne trois fois ; l'établi n'accepte la fiole qu'à ce moment (notes du Dr Kerhervé).
5. **Les trois éclats** : un à abattre sur le toit du hangar aux filets, un dans « le casier qui compte les cuves encore debout », un là où le phare, arrêté, montre du doigt (lettre déchirée).
6. **La lanterne du phare** : monter la lentille de secours sur son socle, en haut des 105 marches (consigne du port, livre de quart), déclenche une vague finale de 24 Noyés dont la moitié escalade la tour jusqu'à la galerie.
7. **Fin** : écran « Le phare s'éteint » avec temps et statistiques ; la partie peut continuer.

Suite prévue (lot 5) : le Phare jouable, le Gardien de la fosse, et des variantes de quête d'une partie à l'autre.

## 6. Direction artistique et son

- Bible : `ART_BIBLE.md` (sodium chaud dehors, cyan clinique dedans, rouge de secours sans courant).
- Accessoires Poly Haven CC0 (textures 512 px pour les petits objets) ; pièces uniques (bateau, cuves, générateur) assemblées dans Godot.
- Son : chaque zone a son fond (ressac sur le Quai, bourdonnement électrique au labo, gouttes au bassin) ; musique de manche discrète ; aucun son aigu pur.

## 7. Technique

- Une zone = un fichier (`quay_zone.gd`, `lab_zone.gd`, …) branché sur `StationArena`.
- Les effets de jeu (remèdes, courant, quête) passent par un état de partie central (`MareeGame`), testable sans rendu.
- Tests par zone : porte fermée, ouverture payante, limites, chemins des Noyés ; par système : prix, effets, prérequis (courant).
- Performance : plafond 60 i/s par défaut, mesure à chaque zone (`tools/benchmark.gd`).

## 8. Ordre de réalisation

| Lot | Contenu | Jalon |
|---|---|---|
| 1 | Laboratoire, courant, Tonique du Marin, Café de Quart | fait |
| 2 | Armes au mur, barricades à réparer, fusil de chasse, pistolet-mitrailleur, caisse de bord | fait — tranche verticale |
| 3 | Établi de la marée, radios (quête 2), double prime, caisse qui change de place | fait |
| 3 bis | Côte autour du fort, enceinte en granite, habillage, toit accessible, sons réels, sauvegarde | fait (septième partie) |
| 4 | Bassin, marée, piège (vanne de chasse), manches spéciales (nuits de brume), Lame de fond, chemin de ronde, chalutier et phare modélisés | fait (02/12/2026) |
| 5 | Digue et Phare, Gardien de la Fosse, intérieur du phare, final à la lanterne (faits) ; succès Steam | fait ; accès anticipé Steam (`PUBLISHING.md`) |
| 6 | Le bourg (4 zones, carte ×4), Lambig, vapeur, croix de cire, radio de Brest | fait (05/12/2026) ; à jouer |
