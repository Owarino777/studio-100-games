# MARÉE NOIRE — passation (état au 01/12/2026)

À lire pour reprendre le travail dans une nouvelle session.

## Où en est le jeu

- Lots 1 à 3 de `MAP_PLAN.md` faits : Cour, Quai, Laboratoire ; courant ; remèdes ; barricades ; 4 armes, armes au mur, caisse de bord (qui change de place) ; établi « Grande Marée » ; double prime ; quête secrète étapes 1 (courant) et 2 (radios I labo, II cour, III quai → phare rouge).
- Départ au pistolet seul ; fusil au mur de la Cour (600).
- Tests : `CORE_TESTS passed=84`, `SCENE_TESTS passed=92` (`tools/MareeNoire.ps1 -Action Test`).
- Captures du vrai rendu : `tools/MareeNoire.ps1 -Action Capture` ; armes : `tools/capture_weapons.gd` ; performance : `tools/benchmark.gd [-- lab]` (fenêtre au premier plan).

## À valider en jouant (pas encore fait par le propriétaire)

Départ au pistolet, prix, rythme des barricades (~6,5 s par brèche), plafond de réparation (200 / manche), lisibilité des radios.

## Prochain lot (4)

Le Bassin de marée (porte depuis le Quai, 1 250), la marée haute / basse toutes les 3 manches, pièges payants, manches de grande marée (toutes les 5), quête étapes 3 (fiole du Noyé marqué) et 4 (établi à marée haute → digue du phare).

## Règles de travail

- Petits commits logiques poussés sur `claude/nice-thompson-ng3klv` ; CHANGELOG, BACKLOG, README et TECHNIQUES à jour à chaque lot.
- Assets gratuits seulement (CC0 de préférence, CC-BY crédité) ; dépôt public : jamais de fichiers non redistribuables ; téléchargements d'abord dans `imports/` (ignoré par git) ; petits objets en textures 512 px.
- Scripts Python d'édition avec accents : les écrire dans un fichier (le heredoc de Git Bash abîme l'UTF-8).
