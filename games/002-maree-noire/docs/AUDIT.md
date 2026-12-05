# MARÉE NOIRE — audit structurel (05/12/2026, mis à jour avec la quatorzième demande)

But : savoir où en est le jeu par rapport aux règles de `STANDARDS.md`, pour qu'il ne parte pas à la dérive. On refait cet audit à chaque grand lot, avec les mêmes mesures.

## Mesures

| Mesure | Valeur | Repère |
|---|---|---|
| Code du jeu | 58 scripts, 11 744 lignes | — |
| Plus gros fichiers | `station_arena.gd` 697 et `lighthouse.gd` ≈ 640 (du décor) ; `game.gd` 689 (965 au début de l'audit ; +68 avec la vapeur, les croix et la radio : à redécouper), `hud.gd` 580 | ≤ 500 lignes |
| Appels de fonctions privées d'autres classes | 0 (152 au début de l'audit) | 0 |
| Tests | 115 de règles, 275 de scène, plus le contrôle des traductions, sur GitHub Actions | tous verts |
| Performance (RTX 4060 Laptop, Ultra, 16 Noyés) | cour 4,35 ms avec le bourg (4,0 avant), place du bourg 2,93 ms, sous le crachin 4,04 ms ; galerie du phare 6,6 ms | ≤ 8,3 ms |
| Build | Windows et Linux, test de fumée | reproductible |
| Pack exporté | 229 Mo (205 avant le bourg ; textures BPTC 2k, roches photogrammétriques) | à surveiller |
| Données validées à l'entrée | armes, cosmétiques, traductions, touches, sauvegarde, réglages, succès | toutes |
| Règles de référence | `data/rules_reference.json` (manches 1 à 30, prix, récompenses, choix de la cible), vérifié par les tests | tout écart est voulu |

## Tableau de bord

✅ conforme · ⚠️ partiel · ❌ absent

| Domaine | État | Constat |
|---|---|---|
| Boucle de jeu, progression | ✅ | Manches, points, 5 zones, armes, établi, remèdes, quête en 7 étapes, succès. Les lots 4 et 5 n'ont pas encore été joués par un humain. |
| Lisibilité, ambiance | ✅ | Netteté et nuit corrigées, mesurées sur captures. Option Luminosité. |
| Règles séparées et testées | ✅ | `scripts/core/` sans scène ; 101 tests. |
| Propriété des données | ⚠️ | Points centralisés (`earn`/`spend`, journal) ; portes, manches, apparitions et dégâts encore modifiés depuis plusieurs endroits. |
| Découpage du code | ✅ | `Shop` (achats), `RoundDirector` (la nuit), `GameAudio`, `InputSetup`, `Lang` ; plus aucun appel privé croisé. `game.gd` garde les interactions, la sauvegarde et les branchements d'interface (603 lignes, une façade pour le reste). |
| Données validées | ✅ | Armes, cosmétiques (testé avec des données cassées), sauvegarde versionnée. |
| Tests, CI | ✅ | Deux suites en local et sur GitHub Actions. `scene_runner.gd` est long (1 094 lignes) mais fiable. |
| Build reproductible | ✅ | `-Action Export` + test de fumée de l'exécutable. Signature de code et icône à faire. |
| Performance | ✅ | Dans le budget ; mesure sur batterie peu fiable. |
| Manette, Steam Deck | ⚠️ | Manette complète, invites [B], pages en 1280×800, taille du texte. Pas testé sur un vrai Deck ni sous Proton. |
| Langues | ✅ | Français et anglais (`data/i18n/en.json`, 272 messages), langue du système au premier lancement, contrôle automatique en intégration continue. Les panneaux du décor restent en français (choix : le monde est breton) et ne changent qu'au prochain lancement. |
| Accessibilité | ✅ | Champ de vision, mouvements réduits, luminosité, sensibilités, réassignation des touches, taille du texte, réticule (forme, couleur), indicateurs sonores avec direction. Pas de dialogue parlé, donc pas de sous-titres requis. Reste possible : mode daltonien pour les marqueurs de touche (blanc, jaune, rouge). |
| Plateformes, boutique | ✅ | `Platform` isole Steam (succès, DLC, page boutique) ; le jeu tourne sans Steam. |
| Monétisation | ✅ | Apparences cosmétiques gagnées ou en pack DLC ; aucune boîte à butin, monnaie, minuterie ni avantage payant. |
| Réseau | ⚠️ | Liste de joueurs, cible choisie par une règle pure (`Targeting`), identifiants et noms uniques (Noyés, caisses), registre des points, hasard à graine. Restent : entrées en commandes, portes et achats exécutés « par le serveur », un vrai second joueur. |
| Sauvegarde, vie privée | ✅ | Fichiers locaux, aucune donnée envoyée, rien de personnel. |
| Documentation | ✅ | GDD, carte, histoire, techniques, passation, journal, standards, audit. |

## Risques, du plus grave au moins grave

1. **Pas de partie humaine sur les lots 4 et 5.** Des systèmes entiers (phare, Gardien, brume, succès, Vestiaire, manette, langues) ne sont validés que par les tests.
2. **Un seul joueur dans le code.** Plus on attend, plus il y a d'endroits à reprendre.
3. **Tout nouveau texte doit entrer dans `en.json`** (le contrôle en CI le rappelle).

## Feuille de route

**Phase A — assainir** (avant tout nouveau contenu) :
Faite le 06/12/2026 : `Shop`, `RoundDirector`, API publique du décor, français et anglais, réassignation des touches, taille du texte.

**Phase B — préparer le réseau** :
5. ~~Une liste de joueurs (`players`) ; les Noyés choisissent leur cible ; un identifiant stable par entité.~~ Fait (treizième demande). Restent les ramassages et la caméra, encore liés au joueur local.
6. Les entrées du joueur deviennent des commandes (mouvement, tir, interaction), exécutées par la simulation au lieu d'être lues directement au clavier.
7. Prototype de coopération à 2 en local (deux instances), hôte faisant autorité, Noyés et portes répliqués par `MultiplayerSynchronizer` et `MultiplayerSpawner`.

**Phase C — sortie** :
8. Page Steamworks (décision et frais du propriétaire), GodotSteam, succès et pack de soutien branchés, icônes des succès.
9. Test sur Steam Deck et sous Proton, capsule, bande-annonce montrant le jeu dès les 5 premières secondes, captures du vrai jeu.

## Fait avec la quatorzième demande (05/12/2026)

- Carte ×4 (lot 6) en quatre fichiers de zone et des constructeurs partagés ; surface mesurée par `MapArea` et vérifiée par un test.
- Les recalculs de navigation passent en file : une porte ouverte pendant un calcul était ignorée.
- Dette : `game.gd` repasse à 689 lignes (vapeur, croix, radio). Prochain découpage : un `SideQuests` (croix, radio) et les pièges (vanne, vapeur) dans un `Traps`.

## Fait avec la treizième demande (05/12/2026)

- Liste de joueurs, règle `Targeting`, identifiants stables (phase B, étape 5).
- Indicateurs sonores, réticule personnalisable.
- Crachin, SMAA, débandage, mesurés.

## Fait le 06/12/2026

- `RoundDirector` sorti de `game.gd` (735 → 603 lignes avec la façade).
- Français et anglais, réglage Langue, contrôle des traductions en CI, outil de captures par langue.
- Réassignation des touches (échange en cas de conflit, réinitialisation), taille du texte.
- Les tests n'écrivent plus jamais le fichier de réglages du joueur.
- `data/rules_reference.json` : le contrat des règles pour tout portage (Roblox : `ROBLOX.md`).

## Fait le 05/12/2026 à la suite de cet audit

- Exports Windows et Linux reproductibles, avec test de fumée.
- Tests sur GitHub Actions.
- Couche `Platform`, apparences d'armes (Vestiaire) et pack de soutien prévu en DLC.
- Manette complète, invites adaptées, champ de vision, mouvements réduits, pages en 1280×800.
- Points centralisés et journalisés (`Player.earn`, `Player.spend`).
- Plus aucun appel à une fonction privée d'une autre classe (152 avant).
- `game.gd` découpé : `Shop`, `GameAudio`, `InputSetup` (965 → 735 lignes).
