# Journal des changements

## 2026-11-30 — Jeu 002 MARÉE NOIRE

- Nouveau jeu `games/002-maree-noire` : FPS de survie par manches (PC), étape 1 « ressenti du tir » jouable, 53 vérifications, captures du vrai rendu.
- Six skills 3D / FPS ajoutés à `.claude/skills/` ; tableau des jeux du studio dans `README.md`.

## 2026-11-30 — SWITCHWORKS Rush, défi du jour

- `games/001-switchworks` : difficulté progressive testée, défaite expliquée, bulles d'aide, défi du jour (détails dans le journal du jeu).

## 2026-11-30 — SWITCHWORKS Rush, chapitre 2 et skills Claude Code

- `games/001-switchworks` : corrections de la première partie, chapitre 2 « Le Port » (ponts-levis, trains éclair), backlog dans `docs/rush/BACKLOG.md`.
- `.claude/skills/` : 18 skills du catalogue retenus par l'audit, lisibles par Claude Code ; `.agents/skills/` inchangé pour Codex.

## 2026-11-30 — SWITCHWORKS Rush

- Refonte du cœur de jeu de `games/001-switchworks` en aiguillage temps réel, avec diagnostic, preuves et limites dans `games/001-switchworks/docs/rush/README.md`.

## 2026-11-14 — Versionnement initial et préproduction SWITCHWORKS

- Premier commit local de la fondation : `9687b0e`, 296 fichiers contrôlés, historique vérifié ; destination privée préparée localement, sans publication distante.
- Archives historiques fournies ensuite : lecture intégrale des 9 PDF (73 pages) et documents associés, conservation des sources et rapprochement paginé avec les décisions du dépôt.
- Préqualification et registre d'hypothèses actualisés, sept références commerciales étudiées, statut TEST/HOLD commercial maintenu.
- Trois directions conceptuelles comparables : Atelier 17 v5, Archipel Postal v3 et Nuit de Service v2 ; prompts, provenance, manifeste, contrôles raster et audit expert.
- Premières variantes conservées mais supersédées après correction de la mécanique et revue de ressemblance concurrentielle ; aucune capture conceptuelle présentée comme rendu du moteur.
- Planche de niveau illustrative 6×6 et brief de tranche native préparés ; aucun gameplay complet, backend, achat, publicité ou nouvelle page HTML.
- Code, tests et preuves du bootstrap conservés ; choix de direction et tests auprès de joueurs encore à réaliser.

## 2026-11-14 — Mise en place opérationnelle du studio

- Initialisation Git locale sur `main`, sans commit ni remote ; règles de fins de ligne explicites et exclusions des outils, caches et paquets générés.
- Installation officielle vérifiée par SHA512 de Godot 4.7.2 stable Standard et de ses modèles correspondants, dans une installation portable propre au studio.
- Réutilisation du JDK, des SDK et de l'image Android existants ; ajout côte à côte des paquets manquants.
- Scripts de préparation, diagnostic, lancement, tests headless, exports Android et émulation isolée.
- Projet minimal de vérification en GDScript typé dans `games/001-switchworks`, sans gameplay ni réalisation graphique complète.
- ADR du socle et recette avec résultats réels, captures et limites ; audit initial conservé comme historique.

## 2026-11-14 — Audit initial de l'environnement

- Audit du routeur, des cinq skills locaux, du YAML, du suivi de contenu, de Git, des secrets et des prérequis Godot Android/iOS.
- Exclusions supplémentaires pour clés et profils mobiles, identifiants d'export Godot et configuration Android locale.
- Documentation des rôles du monorepo et des conventions de nommage ; conservation des dossiers réservés par leurs README.
- Restauration des notices de licence et d'attribution du catalogue tiers.
- Installateur limité au kit complémentaire, avec protection contre une destination identique à la source et conservation des fichiers existants.
- Aucun jeu créé, aucun dépôt Git initialisé, aucun commit ni changement distant.
