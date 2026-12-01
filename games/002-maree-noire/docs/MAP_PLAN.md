# MARÉE NOIRE — plan de la carte

La station de Kerlann s'ouvre zone par zone : chaque porte achetée avec des points agrandit le terrain, ajoute des chemins pour les Noyés et rapproche le joueur de la quête secrète. C'est la boucle des modes « survie par manches » : l'espace est la récompense et la décision (« j'ouvre maintenant ou je garde mes points ? »).

## Zones

| # | Zone | Accès | Ambiance | Rôle | État |
|---|---|---|---|---|---|
| 1 | **La Cour** | départ | béton mouillé, lampes au sodium, labo fermé | apprendre, premières manches | fait |
| 2 | **Le Quai** | grille de fer, 750 pts | quai de pêche, chalutier amarré, feu rouge de port, échelles d'où sortent les Noyés | plus d'espace pour tourner, Noyés venus de la mer | fait |
| 3 | **Le Laboratoire** | porte blindée depuis la Cour, 1 000 pts | intérieur clinique cyan, paillasses, cuves, salle des machines | couloirs serrés, **remettre le courant** (boîtier du Quai) | à faire |
| 4 | **Le Bassin de marée** | depuis le Quai, 1 250 pts | bassin à écluse, passerelles, algues | **la marée** : zones inondées à marée haute, passages ouverts à marée basse | à faire |
| 5 | **Le Phare** | chemin de digue depuis le Bassin, 1 500 pts | escalier en spirale, lanterne | final de la quête secrète | à faire |

Chaque zone doit avoir :
- une **silhouette reconnaissable** de loin (le chalutier, le phare, la cheminée du labo) pour s'orienter ;
- **deux sorties au moins**, pour ne jamais coincer le joueur ;
- des **couverts** et des **voies de fuite** pour tourner autour des Noyés ;
- un **point d'apparition « logique »** (la mer, les égouts, les cuves) ;
- des **limites crédibles** (mer, murs, grilles) doublées d'une collision « joueur » (`TECHNIQUES.md`).

## Règles de construction

- Les accessoires viennent de Poly Haven (CC0), textures réduites à 512 px pour les petits objets ; les éléments uniques (bateau, grues) sont assemblés dans Godot pour ne pas alourdir le jeu.
- Chaque zone est un fichier (`scripts/world/quay_zone.gd`, puis `lab_zone.gd`, etc.) qui se branche sur `StationArena`.
- La navigation est recalculée à l'ouverture d'une porte (en arrière-plan).
- Budget : moins de 10 Mo d'assets par zone ; pas plus de 3 lampes avec ombres visibles en même temps.
- Tests par zone : porte fermée qui bloque, ouverture payante, limites qui tiennent, chemins des Noyés.

## Prochaines étapes

1. Le Laboratoire : porte de la Cour, intérieur, boîtier électrique du Quai qui rallume la station (première étape de la quête).
2. Armes au mur (craie sur le béton, achat avec [E]) et barricades à réparer.
3. Le Bassin et la marée.
