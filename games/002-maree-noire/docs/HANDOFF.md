# MARÉE NOIRE — passation (état au 01/12/2026)

À lire pour reprendre le travail dans une nouvelle session.

## Où en est le jeu

- Sixième partie traitée : pas enregistrés, repli de l'arme, apparitions aux bords, vrais bras, armes chanfreinées, HUD 1974, quête longue en 7 étapes (voir CHANGELOG).
- Lots 1 à 3 de `MAP_PLAN.md` faits : Cour, Quai, Laboratoire ; courant ; remèdes ; barricades ; 4 armes, armes au mur, caisse de bord (qui change de place) ; établi « Grande Marée » ; double prime ; quête secrète étapes 1 (courant) et 2 (radios I labo, II cour, III quai → phare rouge).
- Départ au pistolet seul ; fusil au mur de la Cour (600).
- Tests : `CORE_TESTS passed=85`, `SCENE_TESTS passed=110` (`tools/MareeNoire.ps1 -Action Test`).
- Captures du vrai rendu : `tools/MareeNoire.ps1 -Action Capture` ; armes : `tools/capture_weapons.gd` ; performance : `tools/benchmark.gd [-- lab]` (fenêtre au premier plan).

## À valider en jouant

Durée et difficulté de la quête (énigmes trop dures ou trop faciles ?), lisibilité des pages, position de l'éclat du toit, prise en main des nouveaux bras.

## Prochain lot (4)

Le Bassin de marée (porte depuis le Quai, 1 250), la marée qui inonde réellement des passages (la « grande marée » existe déjà comme rythme de quête, toutes les 3 manches), pièges payants, puis lot 5 : le Phare jouable et le Gardien de la fosse. Qualité : modèles d'armes sculptés, animations de rechargement des bras, visages des Noyés.

## Règles de travail

- Petits commits logiques poussés sur `claude/nice-thompson-ng3klv` ; CHANGELOG, BACKLOG, README et TECHNIQUES à jour à chaque lot.
- Assets gratuits seulement (CC0 de préférence, CC-BY crédité) ; dépôt public : jamais de fichiers non redistribuables ; téléchargements d'abord dans `imports/` (ignoré par git) ; petits objets en textures 512 px.
- Scripts Python d'édition avec accents : les écrire dans un fichier (le heredoc de Git Bash abîme l'UTF-8).
