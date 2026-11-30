# SWITCHWORKS Rush — aiguillage postal en temps réel

Branche : `claude/nice-thompson-ng3klv`. Moteur : Godot 4.7.2 stable, GDScript typé, rendu Compatibility. Scène principale : `scenes/rush.tscn` (F5 dans l'éditeur). Les anciennes tranches restent intactes et testées.

**Statut (30/11/2026)** : Rush est la direction retenue par le propriétaire après sa première partie, et remplace le puzzle de rotation. Plan en cours et idées : [BACKLOG.md](BACKLOG.md).

## 1. Pourquoi cette refonte

| Constat sur la version précédente | Effet |
|---|---|
| ~1 100 fichiers, 113 Mo de docs/preuves, 9 PDF de cadrage, pour **un seul niveau 6×6** | Le processus a consommé l'effort avant que le jeu soit amusant. |
| Boucle « tourner des tuiles puis Expédier » | Puzzle statique à solution unique : ni tension, ni rejouabilité. |
| Rendu beige sur beige, peu de mouvement, sons coupés | Aucune envie, aucun plaisir immédiat. |

## 2. Le jeu

Promesse : *« Des colis de couleur partent du dépôt : basculez les leviers à temps pour que chacun rejoigne l'île de sa couleur. »*

- **Boucle de 1 à 2 minutes**, compréhension en moins de 10 secondes (tutoriel contextuel à la tournée 1).
- **Lisibilité** : anneau de la couleur du train qui approche autour du levier concerné ; file « Suivants » qui avance vers le dépôt, le prochain colis collé au dépôt avec un anneau jusqu'au départ.
- **Erreur pardonnable** : 3 cœurs ; une erreur casse la série.
- **Récompense** : score avec multiplicateur de série, confettis, notes ascendantes, bandeau « Série x5 ! » puis « Parfait ! x10 », 1 à 3 étoiles.
- **Défaite qui apprend** : l'écran de fin nomme la dernière erreur (« le colis lagon est parti vers l'île corail »).
- **Difficulté progressive** : chaque tournée est au plus 25 % plus exigeante que la précédente (indice de pression testé), et le Port repart plus doux que la fin de l'Archipel.
- **Bulles d'aide** au premier pont (Port 1) et aux premiers trains éclair (Port 3).
- **Chapitre 1 — Archipel** (10 tournées) : 2 → 5 couleurs, 1 → 5 leviers ; quais jumeaux (deux îles d'une même couleur) aux tournées 6, 8 et 10.
- **Chapitre 2 — Le Port** (10 tournées, ouvert à 15 étoiles) :
  - **Pont-levis** : se lève et se baisse selon un cycle visible (feu rouge/vert, anneau de décompte, barrière rayée). Les trains attendent devant puis repartent groupés, et les décisions aux leviers suivants arrivent en rafale.
  - **Trains éclair** : 1,5 × plus rapides, 2 × plus de points, annoncés par un éclair dans la file. Ils rattrapent les trains lents et doivent attendre derrière eux.
  - Les trains ne se traversent plus : chacun s'arrête derrière celui de devant, feu arrière clignotant. Le dépôt retient le départ si sa sortie est occupée.
- **Service continu** (ouvert après la tournée 5) : mode infini qui accélère jusqu'à +90 %, avec record.
- **Défi du jour** (ouvert après la tournée 5) : service continu sur un réseau tiré de la date, trains éclair compris ; même partie pour tous ce jour-là, record par jour, sans serveur.
- **Ambiance** : musique procédurale en boucle (provisoire, validée comme telle), trains qui entrent dans les bureaux de poste.

Ce qui est propre au jeu : l'univers postal (îles, quais, wagons de colis kraft), l'anneau d'approche coloré, la file de colis, le codage couleur **doublé d'une forme**, les ponts-levis à cycle visible. **La différenciation commerciale n'est pas prouvée** : router des véhicules colorés par aiguillages est une convention connue du genre.

## 3. Direction artistique

Tout est dessiné de façon procédurale dans le moteur : aucun asset image ou son tiers.

- **Archipel** : lagon en dégradé animé, îles de sable et d'herbe, voiliers, ponts de bois, rails acier, maisons postales aux toits de couleur.
- **Le Port** : eau de rade plus sombre, quais en pierre avec bittes d'amarrage et conteneurs, bouées, barges, quai pavé au dépôt, ponts-levis en acier.
- **Aucun chevauchement** : l'emprise de chaque quai ou île est calculée par niveau (0,3 case d'eau avec un quai voisin, 0,4 avec une voie qui ne lui appartient pas) ; un test le vérifie sur les 21 niveaux et le défi du jour, ainsi que les ponts (0,4 case d'eau avec un quai) et leurs feux (hors des voies, loin des leviers).
- Palette des colis : corail `#ff6b57`, lagon `#14b8a6`, soleil `#ffb020`, prune `#9b6bf2`, azur `#3b9cff`. Police Nunito Sans (OFL), poids 800-950.

## 4. Architecture

| Fichier | Rôle |
|---|---|
| `data/rush_levels.json` | 21 niveaux (graphe dépôt → leviers → stations, ponts sur les voies), validés au chargement |
| `scripts/rush/rush_level.gd` | Parsing, validation (arbre, couleurs, grille, chapitres, ponts), géométrie des voies, itinéraires, cycles des ponts |
| `scripts/rush/rush_sim.gd` | Simulation déterministe (trains, espacement, ponts, éclairs, leviers, score, cœurs, mode infini, autopilote) |
| `scripts/rush/rush_board.gd` | Rendu en 3 couches (eau / voies en cache / acteurs), décors par chapitre, effets, toucher |
| `scripts/rush/rush_game.gd` | Menu à onglets avec démo vivante, ligne d'info, HUD, pause, résultats, déblocages |
| `scripts/rush/rush_audio.gd`, `rush_save.gd`, `rush_palette.gd` | Sons et musique procéduraux, sauvegarde versionnée atomique, thème |
| `tests/rush_runner.gd` | 780 vérifications |
| `tools/rush_capture.gd`, `tools/rush_video.gd`, `tools/Rush.ps1` | Captures et vidéo du vrai build ; commandes Windows |

Accessibilité : formes doublant les couleurs, cibles tactiles ≥ 34 px logiques, leviers aussi au clavier (touches 1 à 5, Échap/P pour la pause), option « Animations réduites » (sans tremblement, fumée, clignotement ni vibration), sons et musique séparés, pause automatique en perte de focus, aucune information portée seulement par une infobulle. Aucune conformité RGAA n'est revendiquée.

## 5. Commandes (Windows, depuis la racine du studio)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File games/001-switchworks/tools/Rush.ps1 -Action Run
powershell -NoProfile -ExecutionPolicy Bypass -File games/001-switchworks/tools/Rush.ps1 -Action Test
powershell -NoProfile -ExecutionPolicy Bypass -File games/001-switchworks/tools/Rush.ps1 -Action Capture -Resolution 720x1560
powershell -NoProfile -ExecutionPolicy Bypass -File games/001-switchworks/tools/Rush.ps1 -Action ExportAndroid
```

`Capture` écrit dans `artifacts/rush/captures/` (ignoré par Git) avec une sauvegarde de test séparée.

### Jouer sur iPhone (Safari, même Wi-Fi)

`Rush.ps1 -Action ExportWeb` produit `build/web-rush/` (Web mono-thread, sans en-têtes COOP/COEP). Le serveur du studio n'expose le réseau local qu'en HTTPS avec mot de passe :

```powershell
python games/001-switchworks/tools/prepare_web_tls.py --lan-ip <IP du PC>
python games/001-switchworks/tools/serve_web_test.py --root games/001-switchworks/build/web-rush --host 0.0.0.0 --cert <cert> --key <clé> --password-file <secret>
```

Sur l'iPhone : `https://<IP du PC>:8765`, accepter le certificat local, utilisateur `studio`. Ouvrir le port uniquement le temps du test.

## 6. Preuves (vrai build, pas de maquette)

Captures du 30/11/2026 : Godot 4.7.2 stable officiel, Windows 11, scène `res://scenes/rush.tscn`.

- `evidence/captures-720x1560/` (viewport logique 360×780) et `evidence/captures-360x640/` (fenêtre 720×1280, viewport 360×640) : menu, tutoriel, livraison, tournée 5, erreur, pause, résultats, mode infini, quais jumeaux, série x5, menu du Port, file devant un pont levé, trains éclair, bulle d'aide du Port 1, défi du jour, défaite expliquée.
- `evidence/gameplay-450x800.mp4` : vidéo de la **deuxième passe** (Linux, rendu logiciel), antérieure aux corrections de la première partie et au chapitre 2.
- `evidence/checks/rush_runner.log` : `RUSH_TESTS passed=780 failed=0`.

Ce que les tests couvrent :
- **Données** : 13 cas invalides rejetés, courbe de difficulté (marches de 0,85 à 1,25, reprise plus douce par chapitre), raccord des voies, au moins 1,2 s entre le dépôt et le premier levier et 0,8 s entre deux leviers.
- **Jeu** : victoire 3 étoiles de chaque tournée en jeu parfait, durée 20-120 s, défaite si le joueur ne fait rien, déterminisme, quais jumeaux, une seule livraison par train.
- **Chapitre 2** : arrêt au pont levé et file derrière, vitesse, points et annonce des trains éclair, aucun train qui en traverse un autre sur les 21 niveaux.
- **Progression et sauvegarde** : défi du jour (même date = même partie, variété sur un mois, survie en jeu parfait), mode infini, sauvegarde (défauts, corruption, falsification), déblocages par victoire et par étoiles.
- **Interface** à 360×640, 412×915 et 768×1024 : placement, toucher, onglets, ligne d'info, pause, résultats, panneau de défaite qui tient dans l'écran.

## 7. Limites connues

- **Pas encore testé sur téléphone réel** : le propriétaire a un iPhone ; la version Web est exportée et vérifiée localement (démarrage, service), pas encore jouée dans Safari. Pas d'app iOS native sans Mac.
- Deux sessions humaines sur PC (souris), avant la nouvelle courbe ; le Port n'a été joué que par l'autopilote, qui prouve la faisabilité, pas le confort.
- Les rafales après un pont sur les ports 9 et 10 sont peut-être trop serrées pour un humain.
- Les tournées 9-10 et les ports réutilisent les réseaux des tournées précédentes avec d'autres couleurs, vitesses et ponts.
- Performances non mesurées sur un Android d'entrée de gamme.
- Scores et étoiles locaux ; aucun classement, achat ou publicité.

## 8. Décisions à prendre

1. Jouer le chapitre 2 et dire si les ponts-levis et les trains éclair sont amusants, lisibles et assez différents.
2. Autoriser l'ouverture temporaire du serveur Web sur le Wi-Fi pour jouer dans Safari sur iPhone.
3. Choisir la prochaine mécanique dans [BACKLOG.md](BACKLOG.md) : ferry, aiguillage à trois voies ou personnalisation.
