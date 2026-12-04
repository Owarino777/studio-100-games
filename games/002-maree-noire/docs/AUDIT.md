# MARÉE NOIRE — audit structurel (05/12/2026)

But : savoir où en est le jeu par rapport aux règles de `STANDARDS.md`, pour qu'il ne parte pas à la dérive. On refait cet audit à chaque grand lot, avec les mêmes mesures.

## Mesures

| Mesure | Valeur | Repère |
|---|---|---|
| Code du jeu | 50 scripts, ≈ 9 600 lignes | — |
| Plus gros fichier | `game.gd`, 735 lignes (965 au début de l'audit) | ≤ 500 lignes |
| Appels de fonctions privées d'autres classes | 0 (152 au début de l'audit) | 0 |
| Tests | 101 de règles, 209 de scène, sur GitHub Actions | tous verts |
| Performance (RTX 4060 Laptop, Ultra, 16 Noyés) | cour 5,7 ms ; galerie du phare 6,6 ms | ≤ 8,3 ms |
| Build | Windows et Linux, test de fumée | reproductible |
| Pack exporté | 205 Mo (textures BPTC 2k, roches photogrammétriques) | à surveiller |
| Données validées à l'entrée | armes, cosmétiques, sauvegarde, réglages, succès | toutes |

## Tableau de bord

✅ conforme · ⚠️ partiel · ❌ absent

| Domaine | État | Constat |
|---|---|---|
| Boucle de jeu, progression | ✅ | Manches, points, 5 zones, armes, établi, remèdes, quête en 7 étapes, succès. Les lots 4 et 5 n'ont pas encore été joués par un humain. |
| Lisibilité, ambiance | ✅ | Netteté et nuit corrigées, mesurées sur captures. Option Luminosité. |
| Règles séparées et testées | ✅ | `scripts/core/` sans scène ; 101 tests. |
| Propriété des données | ⚠️ | Points centralisés (`earn`/`spend`, journal) ; portes, manches, apparitions et dégâts encore modifiés depuis plusieurs endroits. |
| Découpage du code | ⚠️ | Achats sortis dans `Shop`, sons dans `GameAudio`, commandes dans `InputSetup` ; plus aucun appel privé croisé. Reste dans `game.gd` : manches et apparitions, interactions, sauvegarde, branchements d'interface. |
| Données validées | ✅ | Armes, cosmétiques (testé avec des données cassées), sauvegarde versionnée. |
| Tests, CI | ✅ | Deux suites en local et sur GitHub Actions. `scene_runner.gd` est long (1 094 lignes) mais fiable. |
| Build reproductible | ✅ | `-Action Export` + test de fumée de l'exécutable. Signature de code et icône à faire. |
| Performance | ✅ | Dans le budget ; mesure sur batterie peu fiable. |
| Manette, Steam Deck | ⚠️ | Manette complète, invites [B], pages en 1280×800. Pas testé sur un vrai Deck ni sous Proton. Taille de texte non réglable. |
| Langues | ❌ | Tout le texte est en français, écrit en dur dans le code. |
| Accessibilité | ⚠️ | Champ de vision, mouvements réduits, luminosité, sensibilités : faits. Réassignation des touches, taille du texte, indications sonores visuelles : absents. Le jeu n'a pas de dialogue parlé, donc pas de sous-titres requis. |
| Plateformes, boutique | ✅ | `Platform` isole Steam (succès, DLC, page boutique) ; le jeu tourne sans Steam. |
| Monétisation | ✅ | Apparences cosmétiques gagnées ou en pack DLC ; aucune boîte à butin, monnaie, minuterie ni avantage payant. |
| Réseau | ❌ | Un seul joueur partout (les Noyés ciblent `player`, les points sont sur le joueur, les entités n'ont pas d'identifiant). Base posée : registre des points, hasard à graine pour le jeu. |
| Sauvegarde, vie privée | ✅ | Fichiers locaux, aucune donnée envoyée, rien de personnel. |
| Documentation | ✅ | GDD, carte, histoire, techniques, passation, journal, standards, audit. |

## Risques, du plus grave au moins grave

1. **`game.gd` encore gros** (735 lignes). Les manches et les apparitions doivent en sortir (`RoundDirector`) avant le réseau, puisqu'un serveur doit pouvoir faire tourner les règles sans l'interface.
2. **Pas de traduction possible.** Plus on ajoute de texte en dur, plus la reprise est longue ; c'est bloquant pour la page Steam.
3. **Un seul joueur dans le code.** Plus on attend, plus il y a d'endroits à reprendre.
4. **Pas de partie humaine sur les lots 4 et 5.** Des systèmes entiers (phare, Gardien, brume, succès) ne sont validés que par les tests.

## Feuille de route

**Phase A — assainir** (avant tout nouveau contenu) :
1. ~~`Shop`~~ (fait). Sortir de `game.gd` un `RoundDirector` (manches, apparitions, brume, Gardien, vague finale).
2. ~~API publique du bâtisseur de décor~~ (fait : `arena.box()`, `QuayZone.model()`…).
3. Faire passer tous les textes par `tr()` avec une table française, puis anglaise.
4. Ajouter la réassignation des touches et la taille du texte.

**Phase B — préparer le réseau** :
5. Une liste de joueurs (`players`) à la place de `player` ; les Noyés choisissent leur cible ; un identifiant stable par entité.
6. Les entrées du joueur deviennent des commandes (mouvement, tir, interaction), exécutées par la simulation au lieu d'être lues directement au clavier.
7. Prototype de coopération à 2 en local (deux instances), hôte faisant autorité, Noyés et portes répliqués par `MultiplayerSynchronizer` et `MultiplayerSpawner`.

**Phase C — sortie** :
8. Page Steamworks (décision et frais du propriétaire), GodotSteam, succès et pack de soutien branchés, icônes des succès.
9. Test sur Steam Deck et sous Proton, capsule, bande-annonce montrant le jeu dès les 5 premières secondes, captures du vrai jeu.

## Fait le 05/12/2026 à la suite de cet audit

- Exports Windows et Linux reproductibles, avec test de fumée.
- Tests sur GitHub Actions.
- Couche `Platform`, apparences d'armes (Vestiaire) et pack de soutien prévu en DLC.
- Manette complète, invites adaptées, champ de vision, mouvements réduits, pages en 1280×800.
- Points centralisés et journalisés (`Player.earn`, `Player.spend`).
- Plus aucun appel à une fonction privée d'une autre classe (152 avant).
- `game.gd` découpé : `Shop`, `GameAudio`, `InputSetup` (965 → 735 lignes).
