# MARÉE NOIRE — passation (état au 02/12/2026, lot 4 fait, lot 5 commencé)

À lire pour reprendre le travail dans une nouvelle session.

## Où en est le jeu

- Lot 5 commencé : la Digue et la terrasse du phare, le Rhum de l'Écluse, le Gardien de la Fosse (boss toutes les 10 manches). Reste : intérieur du phare, final de la quête à la lanterne.
- Lot 4 fait (voir CHANGELOG du 02/12) : Bassin de marée (plan dans `BASSIN_PLAN.md`), vanne de chasse, Sel de Fosse, marée dans la fosse, nuits de brume, Lame de fond, chemin de ronde, chalutier (Blender) et phare, sons réels restants. Pas encore joué par le propriétaire.
- Huitième partie traitée (voir CHANGELOG) : menus regroupés, rien d'utilisable depuis le toit, rechargement à la main, décor d'époque vérifié.
- Septième partie traitée : page flottante, consigne de départ, cloche et autres sons réels, réparation au tapotement, HUD sans cases, sauvegarde et reprise, historique, côte et relief, toit accessible.
- Histoire de référence : `docs/STORY.md` (le fort de Kerlann, la station de 1961, la Fosse, le gendarme maritime).
- Tests : `CORE_TESTS passed=96`, `SCENE_TESTS passed=170` (`tools/MareeNoire.ps1 -Action Test`).
- Captures du vrai rendu : `-Action Capture` (toutes les zones, le Gardien) ; `tools/capture_guardian.gd` pour le boss seul ; points de vue libres : `tools/capture_view.gd -- <dossier> nom:x,y,z:cx,cy,cz` ; performance : `tools/benchmark.gd` (fenêtre au premier plan).
- Assets : `python tools/fetch_polyhaven.py --list|--models|--textures` (API Poly Haven) ; rochers lourds : sources dans `build/asset_sources/` (PH_ROOT), puis `tools/decimate_rocks.py` dans Blender 5.3 (installé sur ce poste).

## À valider en jouant

Voir `BACKLOG.md`, « Après le lot 4 » : le Bassin, la fosse inondée, la vanne, le Sel de Fosse, les nuits de brume, la Lame de fond, le chemin de ronde.

## Prochain lot

Fin du lot 5 de `MAP_PLAN.md` : l'intérieur du phare (escalier jusqu'à la lanterne), le final de la quête déplacé à la lanterne, succès Steam. Liste complète : `BACKLOG.md`.

## Règles de travail

- Les lancements par `tools/MareeNoire.ps1` (tests, captures, jeu) partagent le dossier de données `tools/.local/godot/4.7.2/editor_data/runtime-user/` : c'est là qu'est la vraie sauvegarde du propriétaire. Les tests et outils passent `save_enabled = false`, ce qui coupe aussi « Continuer » au menu.
- Modèles faits maison : scripts Blender dans `tools/` (`model_trawler.py`), lancés en ligne de commande ; le .glb est commité, le script aussi.
- Avant de poser un modèle : regarder sa vignette Poly Haven et vérifier l'époque (règle « Objets » de `STORY.md`).

- Petits commits logiques poussés sur `claude/nice-thompson-ng3klv` ; CHANGELOG, BACKLOG, README et TECHNIQUES à jour à chaque lot.
- Assets gratuits seulement (CC0 de préférence, CC-BY crédité en jeu) ; dépôt public : jamais de fichiers non redistribuables ; téléchargements d'abord dans `imports/` ou `build/` (ignorés par git) ; petits objets en textures 512 px ; pas de contournement des sites qui bloquent les robots.
- Scripts Python d'édition avec accents : les écrire dans un fichier (le heredoc de Git Bash abîme l'UTF-8 et casse sur les guillemets).
