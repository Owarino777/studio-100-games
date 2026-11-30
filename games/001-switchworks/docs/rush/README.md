# SWITCHWORKS Rush — refonte du cœur de jeu (2026-11-30)

Branche : `claude/nice-thompson-ng3klv`. Moteur : Godot 4.7.2 stable, GDScript typé, rendu Compatibility. Scène principale : `scenes/rush.tscn` (F5 dans l'éditeur). Les anciennes tranches restent intactes et testées.

## 1. Diagnostic de l'existant

| Constat | Effet |
|---|---|
| ~1 100 fichiers, 113 Mo de docs/preuves, 9 PDF de cadrage, pour **un seul niveau 6×6** après deux semaines | Le processus (gates, recettes, journaux) a consommé l'effort avant que le jeu soit amusant. |
| Boucle « tourner des tuiles puis Expédier » | Puzzle statique à solution unique : aucune tension, aucune décision sous pression, aucune rejouabilité. Le « pas intéressant » est structurel, pas cosmétique. |
| Rendu moteur beige sur beige, faible contraste, peu de mouvement | Écart important entre les concept arts et le vrai jeu ; lisibilité correcte mais aucune envie. |
| Pas de « juice » : sons coupés par défaut, pas de particules ni de réaction des objets | Les actions du joueur ne produisent pas de plaisir immédiat. |

## 2. Proposition : de puzzle statique à aiguillage en temps réel

Promesse : *« Des colis de couleur partent du dépôt : basculez les leviers à temps pour que chacun rejoigne l'île de sa couleur. »*

- **Boucle de 1 à 2 minutes** : les trains arrivent en continu, on tape les leviers au bon moment. Compréhension en moins de 10 secondes (tutoriel contextuel au niveau 1, où le levier pointe volontairement du mauvais côté).
- **Pression lisible** : anneau de la couleur du train qui approche autour du levier concerné, file « Suivants » au dépôt pour anticiper.
- **Erreur pardonnable** : 3 cœurs ; une erreur casse la série mais ne termine pas tout de suite la partie.
- **Récompense** : score avec multiplicateur de série, confettis, notes ascendantes (pentatonique) selon la série, 1 à 3 étoiles.
- **Progression** : 10 tournées (2 → 5 couleurs, 1 → 5 leviers, vitesse croissante) présentées en grille, puis **Service continu** (mode infini ouvert après la tournée 5, qui accélère jusqu'à +90 % et garde un record).
- **Quais jumeaux** (tournées 6, 8 et 10) : deux îles partagent une couleur ; le joueur choisit la route la plus commode.
- **Ambiance** : musique procédurale en boucle (104 BPM) qui monte légèrement dans les aigus quand le mode infini accélère, bandeau « Série x5 ! » tous les 5 colis réussis, trains qui entrent dans le bureau de poste au lieu de disparaître.

Conventions de genre utilisées : router des véhicules colorés par aiguillages existe déjà dans les jeux d'entraînement cérébral et de casse-tête ferroviaire. Ce qui est propre à SWITCHWORKS Rush : l'univers d'archipel postal (îles, ponts, voiliers, wagons de colis kraft), l'anneau d'approche coloré, la file de colis visible, le codage couleur **doublé d'une forme** (rond, triangle, carré, losange, étoile) et l'accélération du mode infini. **La différenciation commerciale n'est pas prouvée** : elle demande des tests joueurs.

## 3. Direction artistique « Archipel en effervescence »

Lagon profond en dégradé animé, îles en sable chaud et herbe, ponts en bois avec ombres portées, rails acier, maisons postales aux toits de couleur. Palette des colis saturée et distinguable : corail `#ff6b57`, lagon `#14b8a6`, soleil `#ffb020`, prune `#9b6bf2`, azur `#3b9cff`. Police Nunito Sans (OFL, déjà dans le dépôt), poids 800-950. Tout est dessiné de façon procédurale dans le moteur : aucun asset image tiers, aucun son tiers (sons synthétisés au démarrage).

## 4. Architecture

| Fichier | Rôle |
|---|---|
| `data/rush_levels.json` | 11 niveaux (graphe dépôt → leviers → stations), validés au chargement |
| `scripts/rush/rush_level.gd` | Parsing, validation (topologie en arbre, couleurs, grille), géométrie des voies arrondies, itinéraires |
| `scripts/rush/rush_sim.gd` | Simulation déterministe pure (trains, leviers, score, cœurs, mode infini, autopilote de démo) |
| `scripts/rush/rush_board.gd` | Rendu en 3 couches (eau animée / voies en cache / acteurs), effets, toucher |
| `scripts/rush/rush_game.gd` | Menu avec démo vivante, HUD, pause, résultats, déblocages, cycle de vie mobile |
| `scripts/rush/rush_audio.gd`, `rush_save.gd`, `rush_palette.gd` | Sons et musique procéduraux, sauvegarde versionnée atomique, thème |
| `tests/rush_runner.gd` | 356 vérifications |
| `tools/rush_capture.gd`, `tools/rush_video.gd`, `tools/Rush.ps1` | Captures et vidéo du vrai build ; commandes Windows |

Accessibilité : formes doublant les couleurs, cibles tactiles ≥ 34 px logiques (rayon de capture 0,95 case), leviers aussi activables au clavier (touches 1 à 4, Échap/P pour la pause), option « Mouvement réduit » (pas de tremblement, de fumée ni de vibration), sons et musique désactivables séparément, pause automatique quand l'application perd le focus. Aucune conformité RGAA n'est revendiquée.

## 5. Commandes

Windows, depuis la racine du studio :

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File games/001-switchworks/tools/Rush.ps1 -Action Run
powershell -NoProfile -ExecutionPolicy Bypass -File games/001-switchworks/tools/Rush.ps1 -Action Test
powershell -NoProfile -ExecutionPolicy Bypass -File games/001-switchworks/tools/Rush.ps1 -Action ExportAndroid
```

Commandes Godot exécutées ici (Linux, depuis `games/001-switchworks`) :

```bash
godot --headless --path . --audio-driver Dummy --script res://tests/rush_runner.gd
xvfb-run -a godot --path . --resolution 720x1560 --audio-driver Dummy --script res://tools/rush_capture.gd -- docs/rush/evidence/captures-720x1560
xvfb-run -a godot --path . --fixed-fps 30 --audio-driver Dummy --write-movie rush.avi --script res://tools/rush_video.gd
```

## 6. Preuves (vrai build, pas de maquette)

Godot 4.7.2 stable officiel, Linux x86_64, Xvfb, OpenGL 4.5 Mesa llvmpipe (rendu logiciel), scène `res://scenes/rush.tscn`.

- `evidence/captures-720x1560/` (viewport logique 360×780, format 19,5:9) et `evidence/captures-360x640/` (360×640, petit écran) : menu, tutoriel, livraison, niveau 5, erreur, pause, résultats, mode infini, quais jumeaux (niveau 6), série x5 (niveau 10).
- `evidence/gameplay-450x800.mp4` : 36 s enregistrées par le Movie Maker de Godot (les niveaux 5 et 10 sont joués par l'autopilote de démonstration, pas par un humain).
- `evidence/checks/` : `RUSH_TESTS passed=356 failed=0` (code 0) ; contrôle négatif `--force-failure` → `failed=1`, code 1 ; journaux de capture et de vidéo.
- Non-régression : `test_runner` 36/36, `slice_gameplay_runner` 137/137, `slice_ui_runner` 471/471, `polish_state_runner` 1758/1758, `postal_ui_runner` 1304/1304, `littoral_composition_runner` 1107/1107.

Ce que les tests couvrent : validation des données (8 cas invalides rejetés), raccord des voies aux leviers, victoire 3 étoiles de chaque niveau en jeu parfait, durée de session 20-120 s, défaite si le joueur ne fait rien, déterminisme, verrouillage des leviers après la partie, aperçu de file exact, quais jumeaux, entrée des trains en gare (une seule livraison par train), mode infini (survie 150 s, accélération, déblocage après la tournée 5), sauvegarde (défauts, record conservé, fichier corrompu ou falsifié), et UI à 360×640, 412×915, 768×1024 (placement, toucher, pause, résultats, retour menu).

## 7. Limites connues

- **Non testé sur téléphone réel** ni sur iOS ; export APK **non exécuté** ici (pas de SDK Android dans ce conteneur). `Rush.ps1` n'a pas été exécuté (pas de PowerShell ici).
- Sons et musique synthétisés **non écoutés** (pilote audio factice) ; le mixage et la musique restent à juger à l'oreille.
- Les tournées 9 et 10 reprennent en miroir les réseaux des tournées 7 et 8, avec d'autres couleurs et une vitesse supérieure.
- Performances mesurées seulement en rendu logiciel ; à profiler sur un Android d'entrée de gamme.
- L'autopilote prouve que les niveaux sont résolubles, pas qu'ils sont justes pour un humain : l'équilibrage (vitesses, intervalles) attend des tests joueurs.
- Scores et étoiles restent locaux ; aucun classement, achat ou publicité, donc pas de validation serveur nécessaire à ce stade.

## 8. Décisions à prendre

1. Jouer 5 minutes (PC puis téléphone) et décider si Rush devient la direction de SWITCHWORKS à la place du puzzle de rotation.
2. Si oui : test avec 5 joueurs (compréhension sans aide, niveau abandonné, envie de rejouer).
3. Contenu suivant : 2-3 mécaniques nouvelles (trains express plus rapides, deux dépôts, pont-levis temporisé), choisies d'après ces tests.
