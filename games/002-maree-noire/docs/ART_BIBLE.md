# MARÉE NOIRE — bible artistique et sonore

## Intention

**Réalisme stylisé nocturne** : vrais matériaux, aussi réalistes que possible (béton, métal rouillé, eau), dans un brouillard dense et sous un éclairage dirigé. Le brouillard et la lumière unifient des assets d'origines différentes. La règle : ce qui n'est pas éclairé ne compte pas.

Test d'acceptation, repris de votre bible ZombieSeasons : *« 30 secondes dans une bande-annonce Steam sans mention “en cours de développement” ? »*

## Palette (reprise et adaptée de « Black Tide », ZombieSeasons)

| Rôle | Couleur | Usage |
|---|---|---|
| Nuit | bleu nuit `#0b1320` → brume `#56667a` | ciel, brouillard, ombres |
| Sodium | orange `#ff9e4d` | lampadaires : guident le chemin et marquent les zones sûres |
| Clinique | cyan `#5fd0c4` | laboratoire, écrans, yeux des Noyés |
| Urgence | rouge `#ff4040` | alarmes, portes verrouillées, santé basse |
| Abyssal | violet `#6c4bd8` | réservé aux secrets et au final |

Chaque zone a une couleur dominante et une silhouette propre. Toute lumière locale a une source visible (lampe, écran, feu).

## Règles de composition (reprises de votre spec de cour ZombieSeasons)

- 60 à 70 % de l'espace central reste libre pour tourner en rond face à la horde ; chaque arène a au moins 2 sorties.
- Un point focal principal (le phare), un secondaire (le laboratoire).
- L'humidité se concentre aux drains, aux pieds de murs et dans les flaques : jamais un sol uniformément brillant.
- Les Noyés apparaissent hors de la vue du joueur ; aucun objectif en cul-de-sac.
- Chaque bâtiment a un usage avant la crise, une transformation pendant, et un rôle actuel (récit environnemental).
- Les indices critiques sont lisibles sans le son, avec un pictogramme en plus de la couleur.

## Familles d'assets (CC0 en priorité)

| Famille | Source | Traitement |
|---|---|---|
| Sols et murs | Textures Poly Haven / ambientCG (béton abîmé, béton mouillé, tôle rouillée) | PBR 1K, triplanaire, carte de rugosité pour les flaques |
| Accessoires | Modèles Poly Haven industriels (barils, barrières, grillage, projecteurs, bouée, tuyaux) | glTF 1K, éclairés par le sodium |
| Ciel | HDRI Poly Haven nocturne couvert | ambiance et reflets uniquement, assombri par le brouillard |
| Personnages | Corps et vêtements MakeHuman (CC0, CC BY 4.0) assemblés par `tools/model_drowned.py` ; animations Quaternius Universal Animation Library 1 et 2 (CC0) reciblées | vrais corps humains en vêtements d'époque (pull de pêcheur, salopette cirée, bleu de chauffe, pull torsadé, casquette) ; shader « noyé » par-dessus leurs textures : peau livide et marbrée, tissu trempé depuis les pieds, algues |
| Armes | modèles CC0 d'époque (M1911, M1 Garand…), texturés en PBR | sur la couche dédiée, avec bras modélisés |
| Sons | Kenney (impacts, interface), Freesound CC0 (océan, vent) ; Sonniss GDC **hors dépôt public** | mixage : tirs secs, réverbération de cour, ressac permanent |

Les sources et licences de chaque fichier sont tenues à jour dans `assets/CREDITS.md`. Les fichiers Sonniss bruts ne doivent jamais entrer dans ce dépôt (public), et aucun asset non commercial n'est accepté.

## Personnages (dix-neuvième demande)

- **Ce qu'on vise** : la crédibilité des cartes Zombies de BO3 et de Sker Ritual (des gens reconnaissables, morts, dans leurs vêtements de travail), pas des monstres.
- **Qui sont les Noyés** : les gens de Kerlann en novembre 1974. Pêcheurs (pull de pêcheur, salopette cirée jaune, bottes, bonnet), mécaniciens de la station (bleu de chauffe), matelots (pull torsadé, pantalon de laine), gens du bourg (pull, casquette). Ni plastique, ni logo, ni marque : toute marque moderne trouvée sur une texture est effacée.
- **Lecture en 3 secondes** : silhouette humaine voûtée, tête basse, couleurs de vêtements différentes d'un Noyé à l'autre ; peau grise, yeux pâles lumineux visibles dans le noir.
- **Règles de fabrication** : un vêtement ne traverse ni la peau ni un autre vêtement (couches rangées, vérifiées en rendu posé et en jeu) ; textures 1K ; même squelette pour tous.

## Interface (HUD)

- Typographie condensée, sans bordure, en ton papier `#ebe6d6`. Le sodium est réservé aux infos de manche et de points.
- Zéro panneau plein : de légères ombres portées seulement.
- Bas gauche : santé et état ; bas droit : arme et munitions ; haut gauche : manche ; centre : réticule et marqueurs de touche.
- L'information de combat (marqueur de touche, dégâts) reste au centre ; tout le reste sur les bords.

## Le bourg (quinzième demande)

- **Ce qu'on vise** : la densité et la lecture des cartes Zombies de Black Ops 3 (chaque recoin raconte quelque chose, des flaques de lumière chaude dans une nuit bleue, des feux, de la brume basse), sans rien en recopier : un bourg breton de 1974, granit, chaux, ardoise.
- **Trois histoires par les objets** : l'évacuation (valises, voiture bâchée, terrasse renversée), la veille (barrage des gendarmes, sacs de sable contre la marée), la mer dans les rues (traînées mouillées, goémon, filets, flaques). Plus la vie du bourg (fils, gouttières, linge, affiches, réclames peintes fictives).
- **Lumière** : sodium des réverbères et feu orangé des fûts contre le bleu de lune ; les lanternes du calvaire, petites et nombreuses, attirent l'œil vers le centre de la boucle.
- **Règles** : rien dans une porte, une entrée de ruelle, l'approche d'une barricade ou la boucle du calvaire (test) ; les petits objets ne gênent pas les pieds (pas de collision) ; les gros servent de couvert ; chaque objet a une raison d'être là.
- **Matières faites en code** : toile de jute tissée (sacs), filets taillés en losanges, traînées mouillées (décalques qui brillent).

## Les trois zones (quinzième demande, suite)

- **Une histoire par zone**, racontée par les objets : l'Enclos (les morts que la mer a gardés, la Toussaint passée, les absents sortis de leurs tombes vides), la Conserverie (la dernière équipe de 1971, les sardinières, la machine arrêtée), l'Abri du canot (l'équipage appelé le 13 qui n'est jamais venu, la mémoire des sauvetages, la tempête).
- **Détails d'époque vérifiés** : chrysanthèmes de novembre, ex-voto marin suspendu dans la nef (tradition des chapelles de marins), coiffes et tabliers des sardinières, cônes de tempête au mât des signaux, canot pointu aux deux bouts.
- **Les dates se vérifient** : un jour de la semaine se calcule (le 14 novembre 1974 était un jeudi).

## Son

- Tirs : attaque sèche, corps grave, queue de réverbération courte, avec 3 variantes par arme.
- Noyés : râles humides et bulles, et un cri d'alerte quand ils repèrent le joueur.
- Ambiance : ressac et vent en continu, sirène de brume (début de manche), grincements métalliques au hasard.
- **Chaque action a le son de ce qu'on fait** (quinzième demande) : on boit, on arme, une porte de bois grince, un télégraphe de navire sonne l'établi, une page se tourne pour un succès. Pas de son « de jeu » (carillons, boîte à musique) pour une action physique.
- **Musique** : sous les effets, jamais devant ; une humeur calme et une tendue, fondus de 3 s, une fin. Volumes réglables (général, musique).
