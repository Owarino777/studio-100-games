# MARÉE NOIRE — techniques retenues (à faire / à éviter)

Sources consultées le 30/11/2026 : [Valve — Clip](https://developer.valvesoftware.com/wiki/Clip_texture), [Game Developer — Invisible walls and player limits](https://www.gamedeveloper.com/design/invisible-walls-and-player-limits), [Wikipedia — Invisible wall](https://www.wikipedia.org/wiki/Invisible_wall), [Godot — Optimizing 3D performance](https://docs.godotengine.org/en/4.7/tutorials/performance/optimizing_3d_performance.html), skills `fps-shooter`, `level-design`, `performance-optimization`.

## Limites de carte

- **À faire** : une limite visible et crédible (mur, barricade, eau, falaise) ; une zone visible mais inaccessible au-delà (la mer, le phare) pour que l'horizon ne trahisse pas la fin du monde.
- **À faire** : un bloqueur invisible seulement en renfort, derrière quelque chose de visible ; ici, collision « joueur » derrière les barricades. Plus un filet de sécurité qui replace le joueur s'il tombe (les « kill barriers » de Halo).
- **À éviter** : un mur invisible là où l'espace paraît ouvert ; un bloqueur qui casse la navigation des ennemis (Valve met en garde contre le *Player Clip* pour les limites : ici la navigation ignore volontairement la couche joueur).
- **Vérifié par test** : le joueur sprinte contre chaque brèche et reste dedans, les Noyés entrent, un joueur qui tombe est replacé.

## Performance

- Plafond d'images par seconde par défaut (60) : au-delà de l'écran, on ne fait que chauffer et vider la batterie.
- Préréglages : le brouillard volumétrique, les reflets et l'occlusion ambiante d'écran, les ombres des lampes, l'antialiasing et la résolution 3D baissent ensemble.
- Ombres des lampes en double paraboloïde (un rendu au lieu de six) ; distance d'ombre de la lune limitée.
- Réutiliser maillages et matériaux identiques : instanciation automatique en Forward+, effets mis en cache.
- **À venir** si la carte grandit : nœuds d'occlusion (`OccluderInstance3D`), plages de visibilité (HLOD), LOD à l'import, MultiMesh pour les petits accessoires répétés.
- **Mesurer avant d'optimiser** : `tools/benchmark.gd`.

## Poids du jeu

- Textures 1K, pas plus, tant qu'aucun gros plan ne l'exige ; compression VRAM par défaut.
- Sons en OGG mono, raccourcis : 88 Ko pour toutes les voix et tous les tirs.
- Personnages : ne garder que les animations utilisées (`tools/bake_drowned.gd` : 448 Ko au lieu de 15 Mo).
- Les sources lourdes restent hors du dépôt (`imports/`, `build/asset_sources/`).
- Budget actuel : `assets/` = 23 Mo, essentiellement les textures Poly Haven.

## Assets

- CC0 en priorité ; CC-BY accepté avec attribution dans l'écran Crédits du jeu ; jamais de « non commercial ».
- Lire le fichier de licence **dans l'archive** : il peut contredire la page web, et c'est alors la licence la plus stricte qui s'applique.
- Rejeter un asset qui casse la cohérence, même gratuit (ex. le fusil low-poly testé puis écarté).
