# MARÉE NOIRE sur Roblox ? Faisabilité (06/12/2026)

## Réponse courte

**Possible, mais comme un second jeu**, pas comme un export : « MARÉE NOIRE : Coop », une adaptation en coopération construite dans Roblox Studio. Roblox ne lit ni Godot ni GDScript. Tout le code est à réécrire en Luau, et le rendu, les menus et l'éclairage sont ceux de Roblox. Ce qui passe tel quel : le concept, la carte (le plan), l'histoire, l'équilibrage et une partie des modèles 3D.

Recommandation : **sortir d'abord le jeu PC sur Steam**, puis lancer l'adaptation Roblox si le jeu PC trouve son public. Les deux visent des joueurs différents.

## Ce qui se réutilise

| Élément | Réutilisable ? | Comment |
|---|---|---|
| Design (manches, portes, armes au mur, établi, quête) | Oui | Le genre « survie par vagues » existe et marche sur Roblox ; les règles sont décrites dans `GDD.md` et `MAP_PLAN.md`. |
| Équilibrage | Oui, vérifiable | `data/rules_reference.json` : manches 1 à 30, prix, récompenses et choix de la cible des Noyés (le joueur debout le plus proche, avec 2 m d'hystérésis), calculés par le jeu. Un portage en Luau devra reproduire exactement ce fichier ; les tests Godot vérifient déjà que le jeu PC y correspond. |
| Textures et modèles Poly Haven (CC0) | Oui, après réduction | Roblox importe le glTF et le FBX, mais limite chaque maillage à environ 20 000 triangles et simplifie au-delà ([Roblox](https://create.roblox.com/docs/en-us/art/modeling/3d-importer.md)). Les rochers photogrammétriques seraient à alléger avec `tools/decimate_rocks.py`. |
| Chalutier, phare (modélisés par script) | Oui | Exportables en glTF depuis Blender ou Godot, puis importés. |
| Sons CC0 et CC-BY | Oui | À téléverser sur Roblox, avec les crédits CC-BY affichés dans le jeu. |
| Code GDScript, scènes, shaders | Non | À réécrire en Luau ; le rendu de Roblox est différent. |
| Animations Quaternius (CC0) | En partie | À reprendre sur les squelettes de Roblox. |

## Ce qui change

- **Classification** : sur Roblox, une violence forte, du sang réaliste ou une peur intense valent le label « Restricted ». Ce label est réservé aux joueurs de 18 ans et plus vérifiés par pièce d'identité, et le créateur doit lui-même avoir 18 ans ou plus ([Roblox](https://create.roblox.com/docs/production/promotion/content-maturity), [DevForum](https://devforum.roblox.com/t/updating-age-requirements-for-experiences-with-‘restricted’-content-maturity-label/3905863)). Il faut donc choisir :
  - **« Moderate »**, avec une violence moins réaliste et sans sang. Le public est bien plus large ; c'est le choix des grands jeux de zombies de Roblox, classés « Mild Violence ».
  - **« Restricted »**, qui garde le ton adulte pour un public réduit. Le label ne peut plus être changé ensuite, et le jeu est bloqué dans certains pays.
- **Coopération d'emblée** : sur Roblox, le multijoueur est natif, et le serveur fait autorité par construction. C'est le modèle de `STANDARDS.md`.
- **Discussion entre joueurs** : depuis 2026, elle passe par le service de chat de Roblox avec contrôle d'âge ; pas de chat maison ([Roblox](https://about.roblox.com/newsroom/2026/01/roblox-age-checks-required-to-chat)).
- **Monétisation** :
  - laissez-passer (achat unique), produits répétables et serveurs privés payants ; le créateur garde 70 % des Robux dépensés dans son jeu ([Roblox](https://create.roblox.com/docs/en-us/production/monetization)) ;
  - conversion en argent réel à 0,0038 $ par Robux gagné, à partir de 30 000 Robux, avec un taux plus élevé pour les joueurs américains de 18 ans et plus ([Roblox](https://create.roblox.com/docs/production/monetization/developer-exchange)) ;
  - mêmes règles que sur Steam : cosmétiques et serveurs privés, pas d'avantage payant, pas de boîte à butin, pas de fausse rareté (Roblox l'interdit aussi).

## Outils et méthode

**Rojo** synchronise des fichiers Luau versionnés avec Studio. **Lune** exécute le Luau hors de Studio, pour les tests et l'intégration continue. **Rokit** fixe les versions de ces outils. La documentation de Roblox cite Rojo 7.6.1 et Lune 0.10.4 ([Roblox](https://create.roblox.com/docs/projects/external-tools)).

Ce qui se prépare dès maintenant dans le jeu PC et servira tel quel : les règles pures de `scripts/core/` (dont `Targeting`, la cible des Noyés en coopération), les identifiants d'entités, les indicateurs sonores (sur Roblox, une interface au-dessus du jeu), le crachin (Roblox a sa propre météo : on reprendrait l'intention, pas le code).

Le principe éprouvé est le même qu'ici : des règles pures, testées sans le moteur (`src/shared`), puis des scripts serveur et client.

Plan, en lots :
1. **Règles en Luau** (manches, économie, munitions) testées sous Lune contre `rules_reference.json`.
2. **Carte en blocs** dans Studio (cour, quai) ; serveur des manches ; apparitions ; tir validé par le serveur.
3. **Portes payantes, armes au mur, établi** ; sauvegarde (DataStores) ; un laissez-passer cosmétique.
4. **Habillage** (modèles importés, éclairage de nuit, sons) ; questionnaire de maturité ; publication privée pour tester entre amis.

Estimation : un lot 1 à 2 jouable entre amis en quelques semaines de travail suivi, à condition d'avoir Studio et un compte Roblox.

## Ce qui bloque aujourd'hui

- **Roblox Studio** n'est pas installé sur la machine, et la publication demande ton compte Roblox.
- **Lune**, pour tester le Luau sans Studio : je n'ai pas pu l'installer moi-même. Télécharger et exécuter un programme demande ton accord explicite (règle de sécurité de la session). Une fois installé, le lot 1 peut se faire et se tester entièrement ici.
- **Décision de ton côté** : faire l'adaptation maintenant ou après la sortie Steam, et choisir entre « Moderate » et « Restricted ».

## Note du 05/12/2026 (lot 6)

Le bourg est construit à partir de quelques blocs réutilisables (maison pleine, salle avec portes, toit en prisme, muret doublé d'une limite). Ces blocs se transposent tels quels en pièces Roblox (Parts et modèles), et le plan chiffré `BOURG_PLAN.md` sert de patron. La quête des croix de cire et la radio sont des données (`WaxCrosses.ABSENTS`, `StoryRadio.MESSAGES`) qu'on pourra copier dans des ModuleScripts.
