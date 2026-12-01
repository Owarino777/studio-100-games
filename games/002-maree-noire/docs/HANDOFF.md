# MARÉE NOIRE — passation (état au 01/12/2026, après la huitième partie)

À lire pour reprendre le travail dans une nouvelle session.

## Où en est le jeu

- Huitième partie traitée (voir CHANGELOG) : menus regroupés, rien d'utilisable depuis le toit, rechargement à la main, décor d'époque vérifié.
- Septième partie traitée : page flottante, consigne de départ, cloche et autres sons réels, réparation au tapotement, HUD sans cases, sauvegarde et reprise, historique, côte et relief, toit accessible.
- Histoire de référence : `docs/STORY.md` (le fort de Kerlann, la station de 1961, la Fosse, le gendarme maritime).
- Tests : `CORE_TESTS passed=92`, `SCENE_TESTS passed=132` (`tools/MareeNoire.ps1 -Action Test`).
- Captures du vrai rendu : `-Action Capture` ; points de vue libres : `tools/capture_view.gd -- <dossier> nom:x,y,z:cx,cy,cz` ; performance : `tools/benchmark.gd` (fenêtre au premier plan).
- Assets : `python tools/fetch_polyhaven.py --list|--models|--textures` (API Poly Haven) ; rochers lourds : sources dans `build/asset_sources/` (PH_ROOT), puis `tools/decimate_rocks.py` dans Blender 5.3 (installé sur ce poste).

## À valider en jouant

Consigne (claire ? trop bavarde ?), toit (trop fort ou piège ?), volume de la cloche et de la corne de brume, « Continuer » après fermeture de la fenêtre, lisibilité du HUD sans cases.

## Prochain lot

Lot 4 de `MAP_PLAN.md` : le Bassin de marée (agrandissement promis), avec passerelles et niveau bas, puis chemin de ronde sur l'enceinte. Ensuite : chalutier et phare modélisés (Blender), sons de rechargement, pages de quête alignées sur `STORY.md`. Liste complète : `BACKLOG.md`.

## Règles de travail

- Les lancements par `tools/MareeNoire.ps1` (tests, captures, jeu) partagent le dossier de données `tools/.local/godot/4.7.2/editor_data/runtime-user/` : c'est là qu'est la vraie sauvegarde du propriétaire. Les tests et outils passent `save_enabled = false`, ce qui coupe aussi « Continuer » au menu.
- Avant de poser un modèle : regarder sa vignette Poly Haven et vérifier l'époque (règle « Objets » de `STORY.md`).

- Petits commits logiques poussés sur `claude/nice-thompson-ng3klv` ; CHANGELOG, BACKLOG, README et TECHNIQUES à jour à chaque lot.
- Assets gratuits seulement (CC0 de préférence, CC-BY crédité en jeu) ; dépôt public : jamais de fichiers non redistribuables ; téléchargements d'abord dans `imports/` ou `build/` (ignorés par git) ; petits objets en textures 512 px ; pas de contournement des sites qui bloquent les robots.
- Scripts Python d'édition avec accents : les écrire dans un fichier (le heredoc de Git Bash abîme l'UTF-8 et casse sur les guillemets).
