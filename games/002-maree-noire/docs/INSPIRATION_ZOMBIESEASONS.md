# Ce que MARÉE NOIRE reprend de ZombieSeasons

ZombieSeasons est le projet Unreal Engine du propriétaire ([dépôt](https://github.com/Owarino777/ZombieSeasons), analysé en lecture seule le 30/11/2026). On n'en reprend que les **idées écrites par le propriétaire**. Aucun asset n'est repris : le dépôt n'a pas de licence, et ses contenus sont au format Unreal ou viennent de packs à usage restreint.

## Idées reprises

- **Carte « Black Tide »** (`Content/Python/ZM_Black_Tide_design.md`) : quartier côtier contaminé par une présence abyssale. Sa structure en zones guide le futur découpage de Kerlann :
  - une cour de départ ;
  - des lieux de soin et de marché ;
  - une centrale des marées où l'on remet le courant ;
  - un laboratoire souterrain ;
  - une chambre secrète.
- **Quête secrète** : 3 fusibles cachés, puis remise du courant, puis 4 sceaux, puis une porte secrète, puis le final. À transposer en 1974 : fusibles, régulateur de marée, quatre balises du phare.
- **Marqueurs de niveau** à reprendre comme groupes Godot : `Door`, `EnemySpawn`, `WallWeapon`, `Perk`, `MysteryBoxLocation`, `Fuse`, `PowerSwitch`, `RitualSeal`, `SecretDoor`, `FinalInteraction`.
- **Palette** bleu nuit, sodium, cyan clinique, rouge d'urgence, violet abyssal (reprise dans `ART_BIBLE.md`).
- **Règles de niveau** :
  - chaque arène a au moins 2 sorties et permet de tourner en rond face à la horde ;
  - les ennemis apparaissent hors de la vue du joueur ;
  - aucun objectif dans un cul-de-sac.
- **Règles de récit** :
  - chaque bâtiment a un usage avant, une transformation pendant et un rôle actuel ;
  - des traces d'entraide plutôt que des cadavres ;
  - les indices restent lisibles sans le son ;
  - un thème : « des machines qui exécutent des ordres dont le contexte a disparu ».
- **Méthode d'art** :
  - 60 à 70 % du centre libre, un point focal principal et un secondaire ;
  - l'humidité seulement là où l'eau s'accumule ;
  - toute lumière a une source visible ;
  - le test des 30 secondes de bande-annonce.

## Leçons retenues de ce qui a bloqué

- **Ambition démesurée** : une carte de 1,8 km en 4 saisons a fini par se réduire à une seule école. MARÉE NOIRE garde donc une seule carte, agrandie zone par zone.
- **Carte générée par des scripts de primitives, puis des scripts de réparation.** Ici on construit avec de vrais assets, on vérifie par des captures du vrai rendu, et les tests empêchent les chevauchements.
- **Effort parti dans des inventaires plutôt que dans la carte.** Ici, les assets sont choisis par familles cohérentes et intégrés aussitôt.
