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
- Personnages : ne garder que les animations utilisées (`tools/bake_drowned.gd` : 10 clips, 295 Ko au lieu de 15 Mo de sources) ; textures des Noyés partagées entre tenues (`assets/makehuman/textures/`, glTF à textures séparées).
- Les sources lourdes restent hors du dépôt (`imports/`, `build/asset_sources/`).
- Budget actuel : `assets/` = 23 Mo, essentiellement les textures Poly Haven.

## Personnages

- **Corps et vêtements MakeHuman sans l'add-on** (`tools/model_drowned.py`) : position d'un sommet de vêtement = w0·v0 + w1·v1 + w2·v2 + décalage (d0·sx, d1·sy, d2·sz), où sx, sy, sz sont un écart mesuré sur le corps divisé par la valeur de référence du `.mhclo` (axes natifs de l'OBJ, Y en haut, décimètres). Les poids d'un vêtement se mélangent de la même façon depuis les trois sommets du corps.
- **À faire** : après avoir retiré des faces, renuméroter les sommets **et** leurs poids ensemble (un tee-shirt retiré seul a fait exploser la salopette en pointes).
- **À faire** : ranger les couches de l'intérieur vers l'extérieur et repousser sous chaque vêtement ce qui le traverse un peu (6 mm) ; la peau juste dessous prend les poids du vêtement (elle bouge avec lui). **À éviter** : repousser le cou contre un col ouvert (il se froisse) ou la tête sous un bonnet (le front se creuse).
- **À éviter** : les JPEG écrits par Blender 5.3 : Godot 4.7 les refuse (« Error loading image »). Blender écrit un PNG, ffmpeg fait le JPEG.
- **Reciblage** (`tools/bake_drowned.gd`) : rotation globale cible = rotation globale source × inverse(repos source) × alignement × repos cible ; l'alignement tourne bras, jambes et doigts de la cible pour que leur direction de repos égale celle de la source (T-pose contre A-pose) ; le tronc n'est pas aligné. Les hanches suivent, à l'échelle de la hauteur du bassin.
- **À vérifier sur chaque modèle** : un rendu Blender posé (bras, jambe, cou, tête tournés) puis des captures du vrai jeu, cou et poignets en gros plan.

- **Mort physique (ragdoll)** plutôt qu'une animation unique : le corps garde son élan, reçoit la poussée de la balle sur la partie touchée et s'effondre selon le sol. 11 os physiques, créés seulement à la mort (un Noyé vivant ne coûte rien de plus), sur une couche « cadavre » qui ne touche que le décor ; puis le corps cesse de collisionner et s'enfonce avant d'être libéré.
- **Vérifier qu'une animation s'applique vraiment** : une animation importée d'un autre squelette ne joue rien, sans erreur visible (`tools/list_anims.gd` liste ce qui est extrait ; l'avertissement « couldn't resolve track » le signale).
- **Vêtements peints sur la pose de repos** : la position de repos de chaque sommet est stockée dans le maillage (`CUSTOM0`) ; sinon les zones (pantalon, manches) glissent quand le corps bouge ou tombe.
- **Un seul matériau pour tous les Noyés**, tenues passées par `instance uniform` : un shader compilé une fois, pas un matériau par ennemi.

## Armes à la première personne

Références : les vues à la première personne appréciées des jeux de tir récents (mécanismes visibles, rechargement lisible, visée sur les vrais organes de visée).

- **Échelle réelle**, origine à la détente ; la visée place la ligne de mire au centre de l'écran (`ads_offset`), sans réglage à l'œil.
- **Mécanismes** : culasse ou verrou qui recule à chaque tir et reste ouvert quand le chargeur est vide ; chargeur qui sort et revient ; arme qui pivote pour montrer le puits ; douilles éjectées (10 au plus, sans physique).
- **Éclairage d'appoint faible** sur la couche de l'arme : trop fort, il blanchit le cuir sombre et les manches (constaté en capture).
- **Matériaux** : acier bronzé et phosphaté, noyer au grain procédural ; aucune texture à télécharger.

## Son

- **Le son part avec le tir** : vérifier qu'un enregistrement commence sur la détonation. Les fichiers d'origine avaient 232 ms (pistolet) et 347 ms (fusil) de bruit avant le coup, d'où un décalage audible.
- **Pas de note pure aiguë** pour confirmer une touche : elle s'entend comme une cloche. Impact sourd et grave à la place, vérifié par test (fréquence de passage par zéro).

## Systèmes de survie

- **Barricades** : la planche n'a pas de collision ; c'est le Noyé qui s'arrête dans une zone devant la brèche (côté extérieur) et arrache une planche toutes les 1,3 s. Simple, sans recalcul de navigation, et testable.
- **Fusil à plombs** : chaque plomb est un rayon, mais la prime, le compte d'éliminations et le son sont donnés une fois par Noyé et par tir, sinon le fusil de chasse « farme » les points.
- **Réparations plafonnées** par manche (200 points), comme les modes du genre, pour éviter de laisser entrer un Noyé exprès.
- **Caisse de bord** : le résultat est tiré au début (hors armes en main), la roulette n'est qu'un spectacle qui ralentit vers lui.

## Équilibrage

- **Simuler avant de jouer** : `tests/core_runner.gd` calcule 5 manches au seul pistolet (pire cas). Résultat : 690 points après la manche 1, 1 810 après la 2, 5 540 après la 4. Le départ ne bloque jamais (fusil, Quai, labo et un remède à temps) et la manche 3 ne permet pas de tout acheter : il faut choisir.

## Rendu

- **Marquer un objet sans le délaver** : une surcouche de matériau (« material overlay ») additive a teinté toute l'arme améliorée en turquoise, même sans brouillard. Une petite lumière qui n'éclaire que la couche de l'arme et deux filets lumineux donnent l'effet sans toucher aux matériaux.
- **Mesures de performance** : une fenêtre en arrière-plan ou un écran verrouillé brident Windows (60 i/s pile, ou une image toutes les quelques secondes) ; refaire la mesure fenêtre au premier plan.

## Première personne

- **Bras réels plutôt que des blocs** : un mannequin à doigts figé dans une pose de tir à deux mains, vu depuis ses propres yeux, tête et jambes repliées. L'arme est posée dans le poing droit ; pour les armes longues, IK à deux os sur le bras gauche, épaule avancée hors écran si le garde-main est hors de portée (comme les rigs du genre), main tournée sous le garde-main, doigts refermés.
- **Couleurs dans un shader** : les constantes sont linéaires, pas sRGB ; un brun « 0,075 » écrit en dur sort beige. Utiliser des valeurs linéaires (ou des uniformes `source_color`).
- **Arêtes chanfreinées** (2-3 mm) sur toutes les pièces des armes : la lumière accroche les bords, l'arme ne lit plus comme des cubes.
- **Arme qui ne traverse pas les murs** : un rayon court devant la caméra ; à moins de 0,95 m, l'arme se replie contre la poitrine, canon relevé.

## Apparitions

- Seulement aux **bords de la carte** (derrière les murs, échelles du quai, chemin de falaise derrière le labo), jamais dans une pièce ; parmi les points cachés de la vue du joueur et à 12 m au moins, on prend un des plus proches pour garder la pression sur la zone active.

## HUD

- Références consultées : [York University 2018](https://www.yorku.ca/mack/ec2018.html) et [GEM 2015](https://www.csit.carleton.ca/~rteather/pdfs/GEM2015_HUDs.pdf) (santé plus lisible en HUD, munitions mieux en double : HUD et arme), [Game Developer, minimalisme et immersion](https://gamedeveloper.com/design/opinion-quot-minimalism-and-immersion-quot-).
- Direction : machine à écrire pour les mots, pochoir pour les grands chiffres, bon de prime en papier, dégradés sombres dans les coins au lieu de cadres.

## Récompenses

- **Munitions adaptatives** (comme les objets de Resident Evil) : la chance de boîte monte quand le joueur est à court, reste faible quand il est plein ; une boîte inutile reste au sol pour plus tard.

## Assets

- CC0 en priorité ; CC-BY accepté avec attribution dans l'écran Crédits du jeu ; jamais de « non commercial ».
- Lire le fichier de licence **dans l'archive** : il peut contredire la page web, et c'est alors la licence la plus stricte qui s'applique.
- Rejeter un asset qui casse la cohérence, même gratuit (ex. le fusil low-poly testé puis écarté).

## Septième partie

- **HUD lisible sans cadres** : contour fin sombre plus « ombre de contour » large et transparente autour de chaque glyphe (Label : `outline_size`, `shadow_outline_size`). Les dégradés rectangulaires des coins se voyaient comme des cases.
- **Action maintenue** : un délai qui continue de tourner quand on relâche la touche ; sinon le tapotement contourne le rythme.
- **Sauvegarde** : écrire dans un fichier temporaire puis renommer (jamais de fichier à moitié écrit) ; numéro de version ; tout est validé à la lecture (arme inconnue, nombres absurdes : la sauvegarde est refusée, pas de plantage). Reprise au début de la manche, comme un point de contrôle.
- **Rochers photogrammétriques** : 15 à 45 Mo et des centaines de milliers de triangles chacun. Décimés dans Blender en ligne de commande (`tools/decimate_rocks.py`) à 20 000 triangles, textures 512 px : 0,6 Mo par pièce, silhouettes conservées. Sources hors dépôt (`build/asset_sources/`).
- **Pièges d'import** : un .glb exporté par Blender perdait sa texture de couleur, et les JPEG ressortaient `valid=false` dans le cache d'import. Export en glTF séparé, JPEG ré-encodés par ffmpeg, puis suppression des `.import` pour forcer un import propre.
- **Escalier praticable par les Noyés** : une seule rampe de collision inclinée (36°, sous la pente maximale de 45° du contrôleur et de la navigation) porte le joueur et le maillage de navigation ; les marches ne sont que visuelles.
- **Sons** : Wikimedia Commons (API ouverte, licences lisibles) a de vrais enregistrements de musées techniques (« Work With Sounds », CC BY 4.0). OpenGameArt refuse les téléchargements automatiques : ne pas contourner, récupérer à la main.

## Lot 4 (le Bassin)

- **Méthode de carte** : plan vu de dessus d'abord (`BASSIN_PLAN.md`), puis blocs testés (chemins de navigation vers chaque niveau, montée et descente du joueur), puis habillage. Une passerelle ou un passage de 1,2 m est trop étroit pour la navigation (rayon d'agent 0,5 m, cellules de 0,25 m) : 1,8 m.
- **Fosse sous le niveau de la mer** : la mer est un plan à −1,2 m qui couvre toute la baie ; sous une fosse sèche à −2,2 m elle la remplirait. La mer est découpée en quatre rectangles autour de la fosse ; la houle est calculée en coordonnées monde, les raccords ne se voient pas. Côté mer, les portes extérieures de l'écluse « retiennent » l'eau, comme dans une vraie écluse.
- **Eau qui monte** : un plan qui reprend le matériau de la mer, déplacé en hauteur ; « dans l'eau » se calcule (dans la fosse et sous le niveau), sans volume physique.
- **Apparitions d'une zone fermée** : filtrées tant que ses portes sont fermées, sinon les Noyés attendraient derrière une porte.
- **Modèle par script Blender** (`tools/model_trawler.py`) : coque construite en couples (largeur, quille, tonture en fonction de la position), faces assemblées en bmesh, matériau choisi par face (sous ou au-dessus de la flottaison), export glTF. Aucun modèle libre d'un chalutier breton n'existait.
- **Mesurer avant d'accuser** : le relevé de performance avait doublé ; le même relevé sur le commit précédent (arbre de travail séparé) a montré que la machine elle-même était plus lente ce soir-là. Le Bassin coûte environ 0,25 ms.

## Lot 5 (début)

- **Boss par variante** : le Gardien est un Noyé dont on agrandit le visuel, les formes de collision (rayons et positions, jamais un `scale` sur une forme), la portée et les dégâts ; son casque est accroché à l'os de la tête comme les chapeaux.
- **Une boucle autour d'un repère** : vérifier qu'on peut faire le tour (chemin de navigation vers trois côtés du phare). Le premier tracé de la terrasse coupait le sud de la tour et mettait la maison du gardien en travers du passage ; et il manquait 60 cm de sol sous la grille (le mur de mer est plus épais que le quai) : le test de chemin l'a montré.

## Netteté et intérieur du phare

- **Textures 3D** : chargées par `load()` depuis le code, elles ne passent pas par la détection 3D de l'éditeur et restaient en images 2D sans mipmaps (fourmillement, flou en mouvement). Régler les `.import` : `mipmaps/generate=true`, `compress/mode=2` (VRAM, BPTC en haute qualité), `compress/normal_map=1` pour les cartes de relief ; filtrage anisotrope 16x dans `project.godot`. Résultat mesuré : la cour en Ultra passe de 7,3 à 5,7 ms par image.
- **Le brouillard volumétrique** trop dense aplatit tout (l'image paraît floue) ; un bloom même faible voile toute l'image.
- **Murs creux générés** : tubes (extérieur et intérieur) par `SurfaceTool`, en laissant ouvertes les cases de la porte ; les angles des bords de la porte sont ajoutés à la liste des segments pour une découpe nette. Les faces avant de Godot tournent dans le sens horaire.
- **Escalier en colimaçon** : les marches sont visuelles ; le sol est une seule forme concave (rampe hélicoïdale) sous les marches. Pour la navigation, les triangles doivent être orientés comme des faces avant vues d'en haut, sinon ils ne sont pas marchables.
- **Navigation d'une hélice** : le découpage par défaut (watershed) abandonne les régions qui se superposent à elles-mêmes ; le découpage en couches (`SAMPLE_PARTITION_LAYERS`) les garde, mais deux polygones voisins peuvent rester décalés en hauteur (0,5 m) et donc non reliés : des `NavigationLink3D` toutes les 4 marches gardent la montée continue. Le test vérifie le chemin complet de la terrasse au palier et à la galerie.
- **Largeurs minimales pour les Noyés** (rayon 0,5 m, cellules de 0,25 m) : 2 m de marche, 2 m de porte, une galerie de plus de 2 m. À 1,5 m, la navigation se coupe.

## Lumière de nuit, succès, textures d'un objet qui bouge

- **Nuit lisible** : mesurer la luminosité moyenne des captures (ffmpeg en 64×36 gris) plutôt qu'à l'œil ; viser 25 à 40 sur 255 pour les vues de jeu. Une lampe visible doit éclairer (une ampoule émissive derrière la grille et une `OmniLight3D` sans ombre). Une option de luminosité multiplie l'exposition du tonemapping, standard des jeux sombres.
- **Succès** : un seul catalogue (noms d'API Steam), débloqué dans le jeu et transmis à Steam seulement si l'extension est présente (`Engine.has_singleton`) ; aucune dépendance obligatoire. Les tests et outils n'écrivent jamais le fichier du joueur (`persist = save_enabled`).
- **Textures sur un modèle sans UV** : remplacer les matériaux par leur nom après chargement, en triplanaire ; dans l'espace de l'objet (`uv1_world_triplanar = false`) s'il bouge, sinon la texture glisse. Choisir des textures dont le sens des lames convient à la face (bordés de coque dans la longueur).
- **Inscription sur une coque courbe** : calculer la largeur de la coque à l'endroit voulu depuis le script de modélisation, et tourner le `Label3D` selon l'évasement ; `double_sided = false` pour ne pas la lire en miroir à travers la coque.

## Langues, touches, règles de référence

- **Traduire sans réécrire** : le texte français sert de clé. Les `Label` et `Button` traduisent seuls un texte qui est exactement une clé ; une phrase assemblée passe par `Lang.t("…%d…") % valeur` **avant** le formatage, et un texte passé en majuscules se traduit avant `to_upper()`. La langue de secours du projet doit être le français, sinon Godot retombe sur l'anglais quand il n'y a pas de table française. Lire `atr(button.text)` pour tester le texte affiché (`text` rend la clé).
- **Contrôle** : `python tools/i18n_check.py` liste les textes non traduits et les clés périmées (échec en intégration continue sur une clé périmée). Les noms de touches donnés par le système sont en anglais : les touches courantes ont un nom français, traduit comme le reste.
- **Touches** : codées `k:<code physique>` ou `m:<bouton>` (AZERTY et QWERTY pareils), validées à la lecture ; on ne remplace que les événements clavier et souris d'une action, la manette et la molette restent.
- **Tests et fichiers du joueur** : les suites partagent le dossier utilisateur du jeu ; `GameSettings.file`, la sauvegarde et les succès pointent ailleurs pendant les tests.
- **Règles de référence** : `tools/export_rules.gd` écrit ce que calculent les règles ; un test compare. Changer l'équilibrage = modifier la règle, régénérer, faire le commit des deux.

## Crachin, interface, cibles des Noyés

- **Pluie qui respecte les toits** : `GPUParticles3D` en coordonnées du monde, émis dans une boîte au-dessus de la caméra et décalé contre le vent ; `GPUParticlesCollisionHeightField3D` qui suit la caméra (`follow_camera_enabled`) et ne se recalcule que quand elle bouge ; les gouttes disparaissent au contact (`COLLISION_HIDE_ON_CONTACT`). Le masque exclut la couche des bras et de l'arme, sinon le joueur s'abrite sous sa propre main. Gouttes : boîtes très fines alignées sur leur vitesse (`particle_flag_align_y`), visibles sous tous les angles sans shader. `amount_ratio` fait monter et descendre l'averse sans recréer les particules.
- **Sol mouillé** : multiplier la rugosité (le scalaire multiplie la texture) par 0,3 et foncer la couleur (× 0,72) ; avec les réflexions en espace écran, les lampes se reflètent. Seuls les matériaux du dehors se mouillent : le sol de la cour a son propre matériau (`yard`), distinct de celui du labo.
- **Son de pluie à l'abri** : un rayon vers le ciel toutes les 0,4 s ; sous un toit, −9 dB.
- **SMAA et débandage** (Godot 4.5+) : `Viewport.screen_space_aa = SMAA` quand le MSAA est coupé, `use_debanding` partout ; coût non mesurable sur la machine de référence.
- **Indicateurs sonores** : tout ce qui joue un son important appelle le groupe `sound_cues` (`call_group`), sans connaître le HUD. Le HUD filtre (réglage, distance, hors du champ de vision) et fusionne un même son proche. Placer les étiquettes loin du centre, sinon elles cachent les invites.
- **Cible des Noyés** : règle pure `Targeting.choose` (positions, debout, cible actuelle) testée sans scène ; une hystérésis de 2 m évite qu'un Noyé hésite entre deux joueurs côte à côte. Les tests qui figent un Noyé appellent `hold()` (vider la cible ne suffit plus : il la rechoisirait).
- **Identifiants** : `game.register(node, "Drowned")` donne un numéro et un nom unique (`Drowned_12`) ; la réplication de Godot désigne les nœuds par leur chemin, les deux machines doivent donc les nommer pareil.


## Bourg, barricades, histoire (quatorzième demande)

- **Mesurer avant de dire « ×4 »** : `MapArea` remplit le maillage de navigation polygone par polygone depuis le départ, sans traverser une collision « joueur ». Les toits et le terrain des Noyés derrière les brèches ne comptent donc pas. Un simple chemin de navigation ne suffit pas : il passe par les brèches.
- **Construire un village en code** : `PrismMesh` fait un toit à deux pentes. Un prisme d'ardoise plus large que les pignons laisse un débord, et des prismes fins couvrent les pignons. Les maisons sans intérieur sont des blocs pleins, avec portes et fenêtres plaquées sur la façade ; les salles où l'on entre passent par `BourgZone.room` (murs découpés aux portes, linteaux, plancher, plafond).
- **Entrées des Noyés au bourg** : des portails barricadés (`Barricade`), jamais un mur invisible sur un passage ouvert. `Barricade.setup(..., out)` donne le côté extérieur quand « loin du centre du fort » est faux (cale de l'Abri).
- **Recalcul de navigation** : environ une seconde sur la carte entière. Un deuxième `bake_navigation_mesh` pendant un calcul est refusé par Godot, d'où la file (`StationArena.baking`). Dans les tests, attendre `bake_finished` puis quelques images physiques (synchronisation de la carte), jamais un nombre d'images fixe.
- **Son d'une action répétée** : une action ne doit jamais durer moins que son enregistrement (sinon il est coupé et relancé). Le son vient de l'objet (`AudioStreamPlayer3D`), pas de la tête du joueur. Avant d'utiliser un enregistrement d'impact, chercher ses résonances tonales (analyse de fréquence) : trois variantes aux notes différentes jouées en série font une mélodie.
- **Matériaux** : vérifier en capture ce qu'une texture donne sur un mur entier. `granite_wall` (Poly Haven) faisait des rayures de rondins ; la pierre du fort (`stone_wall_04`) sert donc partout. Vérifier aussi les vieilles clés : `mats["wood"]` est du métal rouillé.
- **Ouvrir un mur existant** : vérifier ce qui est posé au même endroit (poste radio, chemin de ronde et ses poteaux, contreforts générés automatiquement), refermer le mur au-dessus de la porte, ne rien faire dépasser du côté d'un passage, et donner à l'ouverture la taille du modèle de porte (un modèle mis à l'échelle de façon uniforme laisse des fentes). Ces trois points sont maintenant testés.
- **Tour visuel avant de livrer** : passer aux jonctions (portes, ruelles, bouts de zone, passerelles) avec `capture_view.gd`. C'est là que se cachent les objets qui se traversent.

## Décor qui raconte, sons d'action, musique, cinématique (quinzième demande)

- **Habiller une zone** : écrire d'abord les histoires (ici trois), puis poser les objets qui les racontent ; placer chaque objet en calculant les portes et fenêtres des façades (`BourgZone.house` les répartit : `count = span / 3.2`), jamais au jugé. Mesurer les modèles avant (`tools/model_bounds.gd -- id ...` : taille et centre). Un test garde les passages (boucle, chemins).
- **Beaucoup de petits objets** : un `MultiMeshInstance3D` par famille (sacs, ardoises, papiers, goémon), un seul maillage pour tous les fils (`SurfaceTool`, un tube à 4 faces par segment de chaînette).
- **Matières sans texture téléchargée** : tissage (motif dessus-dessous, normale tirée de la hauteur), filet (losanges et découpe alpha), traînée mouillée (décalque avec rugosité basse : la réflexion d'écran la fait briller).
- **Relief sans tangentes** (bras skinnés) : perturber la normale avec les dérivées d'écran de la hauteur, en mètres (environ 0,001), sinon c'est du bruit ; centrer chaque texture sur sa moyenne pour éviter une marche aux coutures ; pas de motif plus fin que 2 pixels (il scintille).
- **Sons** : un son par action, nommé par ce qu'il représente (`Sfx.FILES`) ; découper avec `-ss` avant `-i` (sinon les fondus tombent à côté et le clip est muet), normaliser au pic.
- **Musique** : deux lecteurs en fondu enchaîné sur un bus dédié ; une humeur avec hystérésis (sinon les fondus s'enchaînent quand le nombre de Noyés oscille).
- **Cinématique** : une caméra à soi, plans interpolés (lissage), le monde continue de tourner mais `_process` du jeu attend ; la touche passée est consommée pour ne pas ouvrir la pause.

## Trois zones habillées, chaîne qualité (quinzième demande, suite)

- **Réutiliser un décor** : `BourgDressing.helper(arena)` donne les outils (`put`, `piece`, `poster`, `scatter`, `sandbags`, `trail`, `wrack`, `lobster_pot`, `net_frame`, `cable`) ; `finish()` à la fin. Une zone = une classe `*Dressing` appelée à la fin de son `build`.
- **Rien dans une porte** : `BourgZone.room` enregistre chaque embrasure (`arena.doorways`, à partir de 12 cm du sol pour laisser passer rails et tapis) ; tout objet de décor est dans le groupe `dressing` ; le test compare leurs boîtes englobantes. Vérifier un test de ce genre en le faisant échouer une fois exprès.
- **Coque de bateau en code** (`BoatHull`) : couples le long de la longueur, section en U, demi-largeur qui s'annule aux extrémités ; `inner_half(t, y)` donne la largeur intérieure pour placer bancs et nom sans traverser la coque ; un shader peint l'extérieur (couleurs de sommets) et le bois dedans (`FRONT_FACING`).
- **Pilote automatique** : appuyer sur l'action (`Input.action_press`) et orienter `_yaw` vers le coin suivant du chemin ; le progrès se mesure vers ce coin (un chemin peut s'éloigner du but) ; `--fixed-fps 60` fait tourner la physique aussi vite que le processeur le permet (670 m en 7 s). Les chemins des Noyés peuvent passer par une barricade, pas le joueur.
- **Moniteurs Godot** : un moniteur qui appelle un nœud libéré fait planter le moteur à la fermeture : les retirer dans `_exit_tree`.
- **Fichiers du joueur** : le dossier utilisateur est partagé avec les vraies parties : les tests redirigent `Telemetry.dir` et `BugReport.dir`.

## Une quête secondaire sans personnage visible (seizième demande)

- **Un personnage par la voix** : le texte tapé de la radio (`hud.show_intro`) avec son nom en tête ; chaque phrase entendue va dans le Carnet (`JobQuest.journal`), pour que le joueur ne perde jamais le fil.
- **Retrouver le décor d'un autre script** : les braseros entrent dans un groupe (`fires`, `lanterns`) et la quête prend le plus proche d'une position connue ; un brasero sait s'éteindre et reprendre (`Brazier.set_lit`).
- **Une récompense qu'on voit** : un feu rallumé ralentit les Noyés qui passent (`Drowned.fire_slow`, un minuteur rechargé chaque image), annoncé par la voix au premier feu.
- **Un objet lisible qui n'est pas une page** : un `QuestNote` dont on cache la feuille et à qui on donne un autre maillage (le livre) ; il garde `can_reach` et la fermeture automatique de la page.
- **Hauteur des objets posés** : mesurer le modèle avant (`tools/model_bounds.gd`) : la caisse fait 35 cm, le livre flottait 23 cm au-dessus.
- **Un bandeau après une page** : il passait derrière la feuille ; il attend maintenant que la page soit fermée.

## Retours de partie (dix-huitième demande)

- **Une rambarde de décor n'arrête rien** : tout garde-corps visible doit avoir une collision « joueur » (couche `LAYER_PLAYER_CLIP`), qui n'entre pas dans la navigation des Noyés.
- **Hauteur de saut** : le joueur saute de 0,8 m environ ; tout plancher à moins de 0,9 m sous le haut d'un mur qui sépare deux zones demande une collision joueur au-dessus du mur. Le test fait sauter le vrai joueur, et il a été vérifié en retirant la correction (il sortait).
- **Une attaque de mêlée se vérifie en 3D** : une distance à plat suffit pour décider d'approcher, pas pour frapper ; avant le coup, écart de hauteur et rayon contre le décor.
- **Un ennemi bloqué** : mesurer le chemin parcouru toutes les 2,5 s ; trois mesures sans progrès alors que le chemin continue, il repart d'une entrée cachée et la position est notée. Corriger ensuite la carte là où le journal montre des blocages, plutôt que de compter sur le renvoi.
- **Un matériau de béton crédible sans modèle** : triplanaire en coordonnées du monde, deux échantillonnages de la base à deux échelles (la répétition disparaît), une texture de taches mêlée par un bruit large, des coulures (bruit étiré en hauteur) et un pied sali et humide. Godot refuse qu'une même fonction reçoive des textures aux réglages différents : une copie de la fonction par sorte de texture.
- **Des notes dans un bruit** : un spectrogramme (`ffmpeg … showspectrumpic`) montre les notes (lignes horizontales). Pour un son répété, mieux vaut un seul enregistrement nettoyé que trois variantes qui ne sonnent pas à la même hauteur.

## La suite au phare (dix-septième demande)

- **Vérifier contre un décor sans collision** : les rochers de la côte (`Coast`) n'ont pas de collision ; le test leur en donne une provisoire (`create_trimesh_collision`, sur une couche à part, libérée après) et lance ses rayons dessus. Le test vérifie d'abord qu'il touche un rocher connu, sinon il pourrait passer sans rien voir (c'est ce qui était arrivé : la route de la plate passait sur le récif).
- **Une porte qui s'ouvre sur un mur plein** : la maison du gardien est une boîte. La porte est accrochée à un pivot sur son bord (charnière), s'ouvre vers l'extérieur (vers l'intérieur, elle traverserait le mur) et garde un collisionneur. Derrière, un panneau très sombre à peine lumineux et une lampe posée devant le seuil suffisent à faire croire à une pièce éclairée.
- **Attendre un moment du jeu plutôt qu'un minuteur** : « tenir jusqu'à la marée basse » se lit dans l'état des manches (`rounds.number` et `rounds.intermission`), avec la manche à tenir enregistrée et sauvegardée.
- **Des personnages vus de loin seulement** : les silhouettes de la plate (capsules sombres) ne se voient que de nuit, à plus de dix mètres, éclairées par leurs lanternes ; de près, il faudrait de vrais modèles.
- **Un bandeau doit tenir en 1280 px** : « Deux lanternes s'éloignent vers le bourg » débordait des deux côtés ; un bandeau reste court.
