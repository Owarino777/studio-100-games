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
| Personnages | Quaternius Universal Base Characters + Universal Animation Library 1 et 2 (CC0) | retexturés « noyés » : peau livide, vêtements de marin et de technicien trempés, algues |
| Armes | modèles CC0 d'époque (M1911, M1 Garand…), texturés en PBR | sur la couche dédiée, avec bras modélisés |
| Sons | Kenney (impacts, interface), Freesound CC0 (océan, vent) ; Sonniss GDC **hors dépôt public** | mixage : tirs secs, réverbération de cour, ressac permanent |

Les sources et licences de chaque fichier sont tenues à jour dans `assets/CREDITS.md`. Les fichiers Sonniss bruts ne doivent jamais entrer dans ce dépôt (public), et aucun asset non commercial n'est accepté.

## Interface (HUD)

- Typographie condensée, sans bordure, en ton papier `#ebe6d6`. Le sodium est réservé aux infos de manche et de points.
- Zéro panneau plein : de légères ombres portées seulement.
- Bas gauche : santé et état ; bas droit : arme et munitions ; haut gauche : manche ; centre : réticule et marqueurs de touche.
- L'information de combat (marqueur de touche, dégâts) reste au centre ; tout le reste sur les bords.

## Son

- Tirs : attaque sèche, corps grave, queue de réverbération courte, avec 3 variantes par arme.
- Noyés : râles humides et bulles, et un cri d'alerte quand ils repèrent le joueur.
- Ambiance : ressac et vent en continu, sirène de brume (début de manche), grincements métalliques au hasard.
