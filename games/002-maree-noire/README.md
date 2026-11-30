# MARÉE NOIRE — jeu 002

FPS de survie par manches pour PC, solo d'abord. Godot 4.7.2 stable, Forward+, GDScript typé. Conception : [docs/GDD.md](docs/GDD.md) · marché : [docs/MARKET.md](docs/MARKET.md) · plan et idées : [docs/BACKLOG.md](docs/BACKLOG.md).

**Statut (30/11/2026)** : étape 1 « ressenti du tir » jouable. Blocs et primitives procéduraux : aucun asset final, ni modèle, ni texture, ni son tiers.

## Jouer

Depuis la racine du studio (Windows) :

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File games/002-maree-noire/tools/MareeNoire.ps1 -Action Run
powershell -NoProfile -ExecutionPolicy Bypass -File games/002-maree-noire/tools/MareeNoire.ps1 -Action Test
powershell -NoProfile -ExecutionPolicy Bypass -File games/002-maree-noire/tools/MareeNoire.ps1 -Action Capture
```

Ou ouvrir le dossier dans Godot et lancer avec F5.

Commandes : ZQSD / WASD (touches physiques, AZERTY ou QWERTY), Maj sprint, Espace saut, clic gauche tir, clic droit visée, R recharger, 1 / 2 armes, Échap pause.

## Ce qui existe

- **Cour de la station de Kerlann** : sol de béton mouillé avec flaques réfléchissantes, murs percés de quatre brèches, laboratoire, abris, lampes au sodium, phare dont le faisceau balaie le brouillard volumétrique, mer au nord.
- **Armes décrites en données** (`data/weapons.json`), sur les recommandations du skill `fps-shooter` :
  - cadence calée sur une horloge, juste même quand les images par seconde varient ;
  - recul selon un motif apprenable, qui revient à zéro sans fausser la visée ;
  - dispersion tirée dans un disque, qui s'élargit en tir continu et en mouvement ;
  - visée avec sensibilité ajustée au zoom ;
  - perte de dégâts avec la distance, tête ×3 au pistolet et ×2,5 au fusil.
- **Retours de tir** : flash de bouche additif, traçantes, étincelles et impacts sur les murs, éclaboussure noire et éclat sur un Noyé touché, marqueur de touche (blanc au corps, jaune à la tête, rouge à l'élimination), réticule qui suit la dispersion réelle.
- **Noyés** : poursuite par navigation, tête vulnérable, recul à l'impact, attaque annoncée par un temps d'élan (35 dégâts), chute puis disparition, râles 3D.
- **Manches de prototype** : nombre, résistance et vitesse croissants (`RoundRules`), cloche de manche. Points, portes et achats arrivent à l'étape 2.
- **HUD et menus** : numéro de manche, munitions, vignette de dégâts et de santé basse, pause, écran de mort et relance.
- **Sons** synthétisés au démarrage : tirs, rechargement, touches, râles, pas, ressac.

## Organisation

```
data/          armes (JSON validé)
scenes/        main.tscn
scripts/core/  logique pure testable (armes, manches)
scripts/world/ station (géométrie, lumière, navigation)
scripts/player/ contrôleur, arme en main, effets
scripts/enemies/ Noyés
scripts/ui/    HUD
scripts/audio/ banque de sons procéduraux
tests/         core_runner.gd (43), scene_runner.gd (10)
tools/         MareeNoire.ps1, capture.gd
docs/          GDD, marché, backlog, preuves
```

## Preuves

`docs/evidence/` contient 5 captures du vrai rendu : Windows 11, Godot 4.7.2, 1600×900, carte graphique locale. On y voit la cour, l'approche des Noyés, un tir à la tête, le fusil et la vignette de dégâts.

Tests :
- `CORE_TESTS passed=43 failed=0` : tableau des temps pour tuer, cadence à 30, 60 et 144 images par seconde, rechargement, retour du recul, dispersion uniforme, sensibilité en visée, règles de manche.
- `SCENE_TESTS passed=10 failed=0` : navigation, dégâts tête et corps en vraie physique, élimination, attaque d'un Noyé, tir collé au mur, pause.

Les captures sont des mises en scène scriptées : les tirs y sont déclenchés par le script, pas par un joueur.

## Limites

- **Pas encore joué par un humain** : le ressenti reste à valider manette en main, ou plutôt souris en main.
- **Visuels de prototype** : primitives et éclairage d'ambiance, sans modèles ni animations de personnages.
- **Performances non mesurées** : brouillard volumétrique, ombres de 4 lampes et réflexions d'écran actifs.
- **Pas encore de points, portes, achats ni secrets** (étapes 2 à 4). Pas de manette.
