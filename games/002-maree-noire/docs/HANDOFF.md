# MARÉE NOIRE — passation (état au 06/12/2026, lot 6 fait, dix-huit demandes)

À lire pour reprendre le travail dans une nouvelle session.

## Où en est le jeu

- Neuvième retour traité : netteté (mipmaps, filtrage, 2k, brouillard). Lot 5 fait : la Digue, le Rhum, le Gardien, l'intérieur du phare (escalier, lanterne, galerie) et le final de la quête à la lanterne.
- Lot 4 fait (voir CHANGELOG du 02/12) : Bassin de marée (plan dans `BASSIN_PLAN.md`), vanne de chasse, Sel de Fosse, marée dans la fosse, nuits de brume, Lame de fond, chemin de ronde, chalutier (Blender) et phare, sons réels restants. Pas encore joué par le propriétaire.
- Huitième partie traitée (voir CHANGELOG) : menus regroupés, rien d'utilisable depuis le toit, rechargement à la main, décor d'époque vérifié.
- Septième partie traitée : page flottante, consigne de départ, cloche et autres sons réels, réparation au tapotement, HUD sans cases, sauvegarde et reprise, historique, côte et relief, toit accessible.
- Histoire de référence : `docs/STORY.md` (le fort de Kerlann, la station de 1961, la Fosse, le gendarme maritime).
- Dixième retour traité : nuit moins sombre (lune, ambiance, hublots allumés, option Luminosité), 23 succès prêts pour Steam (`docs/PUBLISHING.md`), chalutier texturé.
- Onzième demande (05/12) : règles du projet `docs/STANDARDS.md`, audit `docs/AUDIT.md` (à relire avant tout lot), monétisation `docs/MONETIZATION.md` ; exports et CI ; Vestiaire ; manette ; `Shop`, `GameAudio`, `InputSetup`.
- Douzième demande (06/12) : `RoundDirector`, anglais (`data/i18n/en.json` ; tout nouveau texte y entre, `tools/i18n_check.py`), touches, taille du texte, `data/rules_reference.json` (regénérer avec `tools/export_rules.gd` après un changement d'équilibrage voulu), étude Roblox `docs/ROBLOX.md`.
- Treizième demande (05/12) : crachin des nuits de brume (`Drizzle`, sol mouillé, pluie réelle), SMAA et débandage, Options > Interface (réticule, indicateurs sonores par le groupe `sound_cues`), `game.players` et `Targeting` (cible des Noyés), `game.register` (identifiants). Pour figer un Noyé dans un test : `hold()`.
- Quatorzième demande (05/12) : carte ×4 (lot 6, `BOURG_PLAN.md` : `BourgZone`, `EnclosZone`, `CanneryZone`, `AbriZone`, constructeurs partagés `BourgZone.house/room/roof/field_wall`), surface mesurée par `MapArea` (test : ≥ 4 × 2 059 m²), barricade logique (marteau, `Barricade.play_nailing`), Lambig (`Player.max_weapons`), vapeur (`CanneryZone.vent`), croix de cire (`WaxCrosses`, `Player.blessed`), radio (`StoryRadio`), réflexion `GAMEPLAY.md`, histoire `STORY.md`. Après une porte, la navigation se recalcule en environ une seconde ; les recalculs passent en file (`StationArena.baking`) et les tests attendent avec `_rebaked()`.
- Quinzième demande (05/12) : décor du bourg `BourgDressing` (évacuation, veille des gendarmes, mer dans les rues, vie du bourg ; feux `Brazier`), bras en textures cuir et laine (`ArmsRig`, relief par dérivées), sons par action (`GameAudio.play_one`, `PaidDoor.sound`), musique `MusicDirector` (bus Musique, humeurs), Options > Son, cinématique `IntroFilm` (vue libre `capture_view.gd -- <dossier> film`, et `hands` pour les bras). Personnage hors champ : Job Le Bihan (`STORY.md`).
- Quinzième demande, suite (05/12) : décor des trois autres zones (`EnclosDressing`, `CanneryDressing`, `AbriDressing` sur les outils partagés `BourgDressing.helper/put/piece/poster/scatter`), coques lofées `BoatHull`, embrasures des salles dans `arena.doorways` (groupe `dressing` testé contre elles), chaîne qualité `docs/QUALITY.md` (pilote `tests/bot_tour.gd` avec `--fixed-fps 60`, `Telemetry` et `BugReport` dont les dossiers sont redirigés par les tests, `BuildInfo`).
- Seizième demande (06/12) : quête `JobQuest` (`scripts/quest/job_quest.gd`, branchée dans `MareeGame` comme `crosses` : `interaction`, `update`, `to_dict`/`restore`, `journal`), `Brazier.set_lit` et groupes `fires`/`lanterns`, `Drowned.fire_slow`, son `ignite`, succès `JOB`, vue `capture_view.gd -- <dossier> job`.
- Dix-septième demande (06/12) : quête `ReliefQuest` (`scripts/quest/relief_quest.gd`, branchée comme `job`), la plate de Job (`JobQuest._build_punt`, `_sail`, `moor_now`, `row_home`, `home_now`), `JobQuest.open_book` (livre lisible) et `JobQuest.hesitate` (feux qui ralentissent), porte du gardien `Lighthouse.keeper_door`, succès `RELIEF`, vue `capture_view.gd -- <dossier> job releve`. Les rochers de la côte n'ont pas de collision : un bateau ou un objet posé près d'eux se vérifie avec `_aground` dans `tests/scene_runner.gd`.
- Dix-huitième demande (06/12) : `Drowned.can_strike` (hauteur et ligne de vue avant chaque coup), signal `Drowned.stuck` traité par `RoundDirector._on_drowned_stuck` (entrée cachée, événement `stuck` du journal), collisions joueur au-dessus de l'enceinte (`StationArena.OVER_WALL`) et sur les rambardes (`Dressing`), béton vieilli `Weathering.concrete()` (matériau `block`). La physique tourne à 120 images par seconde : compter les attentes des tests en conséquence.
- Dix-neuvième demande (06/12, en cours) : saut de qualité visuelle. Fait : `docs/ASSET_RESEARCH.md` (recherche, licences, téléchargements à faire par le propriétaire), Noyés MakeHuman (`tools/model_drowned.py` → `assets/makehuman/`, puis `tools/bake_drowned.gd` pour les animations ; regénérer les deux après tout changement de corps ou de vêtement), captures `tools/capture_drowned.gd`. Le squelette s'appelle `Rig/Skeleton3D`, os en minuscules (`head`, `pelvis`). Sources MakeHuman dans `build/asset_sources/makehuman/` : **ne pas les retélécharger** (le site bloque les robots qui le font en boucle). L'add-on MPFB n'a pas été exécuté (refusé par l'outil) : le script fait l'ajustement lui-même. Reste : bras, armes, décors, plan de niveau (voir `BACKLOG.md`).
- Tests : `CORE_TESTS passed=115`, `SCENE_TESTS passed=385`, `BOT_TOUR passed=22` ; aussi sur GitHub Actions (`.github/workflows/maree-noire.yml`). (`tools/MareeNoire.ps1 -Action Test`).
- Build : `-Action Export` (Windows et Linux, test de fumée).
- Captures du vrai rendu : `-Action Capture` (toutes les zones, le Gardien) ; `tools/capture_guardian.gd` pour le boss seul ; points de vue libres : `tools/capture_view.gd -- <dossier> nom:x,y,z:cx,cy,cz` ; performance : `tools/benchmark.gd` (fenêtre au premier plan, sur secteur ; `-- lab` ou `-- phare` pour d'autres scènes).
- Assets : `python tools/fetch_polyhaven.py --list|--models|--textures` (API Poly Haven) ; rochers lourds : sources dans `build/asset_sources/` (PH_ROOT), puis `tools/decimate_rocks.py` dans Blender 5.3 (installé sur ce poste).

## À valider en jouant

Voir `BACKLOG.md`, « Après le lot 4 » : le Bassin, la fosse inondée, la vanne, le Sel de Fosse, les nuits de brume, la Lame de fond, le chemin de ronde.

## Prochain lot

Retours de jeu sur le bourg (questions dans `BACKLOG.md`), puis phase B de `docs/AUDIT.md` (commandes d'entrée, puis prototype de coopération ; la liste de joueurs est faite) ; décisions du propriétaire : Steamworks, Roblox (Lune, Studio), démo itch.io. Liste complète : `BACKLOG.md`.

## Règles de travail

- Les lancements par `tools/MareeNoire.ps1` (tests, captures, jeu) partagent le dossier de données `tools/.local/godot/4.7.2/editor_data/runtime-user/` : c'est là qu'est la vraie sauvegarde du propriétaire. Les tests et outils passent `save_enabled = false`, ce qui coupe aussi « Continuer » au menu.
- Modèles faits maison : scripts Blender dans `tools/` (`model_trawler.py`), lancés en ligne de commande ; le .glb est commité, le script aussi.
- Avant de poser un modèle : regarder sa vignette Poly Haven et vérifier l'époque (règle « Objets » de `STORY.md`).

- Petits commits logiques poussés sur `claude/nice-thompson-ng3klv` ; CHANGELOG, BACKLOG, README et TECHNIQUES à jour à chaque lot.
- Assets gratuits seulement (CC0 de préférence, CC-BY crédité en jeu) ; dépôt public : jamais de fichiers non redistribuables ; téléchargements d'abord dans `imports/` ou `build/` (ignorés par git) ; petits objets en textures 512 px ; pas de contournement des sites qui bloquent les robots.
- Scripts Python d'édition avec accents : les écrire dans un fichier (le heredoc de Git Bash abîme l'UTF-8 et casse sur les guillemets).
