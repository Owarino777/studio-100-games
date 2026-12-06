# MARÉE NOIRE — recherche d'assets (19e demande, 06/12/2026)

But : rapprocher le rendu des Noyés, des armes, des bras et des décors des conventions de Sker Ritual et des cartes Zombies de BO3 (personnages humains crédibles, armes détaillées, décors usés), sans rien en reprendre.

Méthode : API publique de Sketchfab (recherche « téléchargeable », lecture de la licence, du nombre de faces et de la vignette de chaque modèle), API de Poly Haven, pages des packs MakeHuman, pages Quaternius, aide Mixamo. Chaque vignette retenue a été regardée. Kenney et OpenGameArt bloquent les robots : non consultés. Smithsonian 3D : pas exploré, faute de temps (l'API demande une clé et le catalogue est surtout fait d'objets de musée).

Légende « Dépôt public » : **oui** = on peut versionner le fichier dans ce dépôt public ; **non** = jamais dans git.

## Classement par gain de qualité

| Rang | Quoi | Source retenue | Licence | Qui télécharge |
|---|---|---|---|---|
| 1 | Corps des Noyés, vêtements de marin | MakeHuman (packs officiels) | CC0 et CC BY 4.0 | fait (téléchargé une fois, 1 Go, dans `build/asset_sources/makehuman/`, ignoré par git) |
| 2 | Animations de zombie (marche, attaque, coups, mort, escalade, relevé) | Mixamo (+ Quaternius déjà là) | Mixamo : licence Adobe, **non redistribuable** | **toi** (compte Adobe) |
| 3 | Armes (M1911, MAS 49/56, MAT 49, fusil juxtaposé) | Sketchfab | CC BY 4.0 | **toi** (compte Sketchfab) |
| 4 | Bras et mains à la première personne | MakeHuman (même corps, manches du pull, gants) | CC0 | fait |
| 5 | Objets du labo, du Quai, de la cour | Poly Haven + modèles faits maison (Blender) | CC0 | fait (automatique) |
| 6 | Casque du Gardien | Sketchfab « Old Diving Helmet » | CC BY 4.0 | **toi** |

## 1. Personnages : MakeHuman (retenu)

Pourquoi : c'est la seule source gratuite, redistribuable et cohérente qui donne de vrais corps humains (proportions, visages, peau photographique) avec un squelette de jeu et des vêtements ajustés au corps. Sur Sketchfab, aucun personnage « marin » ou « zombie » ne convient : les meilleurs sont modernes (doudoune, survêtement), générés par IA (« Sporty male zombie », fait avec Meshy), ou **extraits de jeux commerciaux** (« zombie_walker_b02 » vient de S.K.I.L.L. Special Force 2, « The Fisherman From HL2 Lost Coast » de Valve, un zombie copie Plants vs. Zombies). Leur étiquette CC BY ne vaut rien : écartés.

Licence générale : « All core assets are shared under Creative Commons, CC0 » ([page licence](https://static.makehumancommunity.org/about/license.html)). Les packs de la communauté portent leur propre licence (lue dans chaque fichier `.mhclo`). Les assets AGPL3 sont écartés (licence logicielle mal adaptée à un modèle 3D).

| Asset | Auteur | Licence | Dépôt public | Époque | Sommets | Textures | Usage prévu |
|---|---|---|---|---|---|---|---|
| Corps de base hm08, squelette « game_engine » (53 os, noms façon Unreal) et ses poids | MakeHuman / MPFB | CC0 | oui | — | 13 380 (corps) | — | tous les Noyés ; le squelette se rattache au profil humanoïde de Godot |
| Peaux « old / middleage caucasian male » (pack système) | MakeHuman | CC0 (« explicitly released as CC0 in september 2020 ») | oui | — | — | diffuse 2K (réduite à 1K) | peau, rendue livide et noyée par shader |
| `toigo_fisherman_sweater` (pull de pêcheur) | MRT | CC0 | oui | intemporel | 2 126 | maille + normal | marin |
| `mindfront_knitted_sweater_01` / `_02` (pull torsadé) | Mindfront (Suède) | CC BY 4.0 | oui, avec crédit | intemporel | 1 359 / 1 307 | couleur, normal, spéculaire | marins |
| `mindfront_knitted_hat_01` (bonnet de quart) | Mindfront | CC BY 4.0 | oui, avec crédit | intemporel | 245 | idem | marins |
| `elvs_male_coveralls_1` (combinaison) | Elvaerwyn | CC BY 4.0 | oui, avec crédit | années 50-70 plausibles | 17 896 (à décimer) | couleur + normal | **bleu de chauffe** (mécaniciens de la station) |
| `male_worksuit01` (salopette) | MakeHuman (système) | CC0 | oui | intemporel | 3 768 | couleur, normal, AO | **salopette cirée** (ciré jaune ou noir par matériau) |
| `toigo_wool_pants` (pantalon de laine) | MRT | CC0 | oui | intemporel | 1 372 | couleur | marins |
| `toigo_ankle_boots_male` (bottines) | MRT | CC0 | oui | intemporel | 2 086 | couleur, normal, spéculaire | tous |
| `toigo_gloves_short` (gants) | MRT | CC0 | oui | intemporel | 2 296 | — | bras du joueur, gendarmes |
| `elvs_male_flat_cap1` (casquette) | Elvaerwyn | CC BY 4.0 | oui, avec crédit | années 30-70 | 1 337 | tissu | gens du bourg |

Écartés après vignette : `mindfront_fishing_hat_01` (chapeau de brousse, pas un suroît), `punkduck_winter_boots` (fourrure moderne), `maciekg_leather_boots`, `wdg_scruffy_beard`, `jujube_newsboy_cap` (AGPL3), Poly Haven `fishermans_hat` (bob en toile, pas un suroît).

**Manque** : un vrai ciré à capuche et un suroît. Je les modélise dans Blender (script versionné, comme le chalutier), ajustés au même corps : un suroît est une forme simple (calotte et large bord arrière), le ciré une veste longue tirée du pull avec un matériau toile huilée.

Rig et animation dans Godot : oui. Le squelette « game_engine » se mappe sur `SkeletonProfileHumanoid`, comme les animations Quaternius et Mixamo, ce qui permet de leur appliquer les mêmes clips (reciblage à l'import).

**Ce qui a bloqué** : l'add-on MPFB (le générateur officiel, GPL) n'a pas pu être exécuté sur ce poste, l'outil d'automatisation l'a refusé (code téléchargé). Je construis donc les personnages avec mon propre script Blender, qui ne lit que les fichiers de données (OBJ, tables d'ajustement `.mhclo`, poids JSON). Si tu préfères MPFB (plus de réglages de morphologie), il faut l'autoriser ; voir « Décisions ».

Le serveur de MakeHuman souffre de robots qui retéléchargent les packs en boucle (annonce du 26/11/2026). Les packs sont gardés dans `build/asset_sources/makehuman/zips/` : ne pas les retélécharger.

## 2. Animations

### Déjà sur le poste, CC0 (Quaternius Universal Animation Library 1 et 2, `build/asset_sources/ual1.glb`, `ual2.glb`)

| Besoin | Clip | Qualité |
|---|---|---|
| marche de zombie | `Zombie_Walk_Fwd` (utilisé) | correcte, une seule |
| attente | `Zombie_Idle` (utilisé) | correcte |
| attaque | `Zombie_Scratch` (utilisé), `Melee_Hook` | moyenne |
| réaction aux coups | `Hit_Chest`, `Hit_Head` (UAL1), `Hit_Knockback` (UAL2) | bonne, mais pas « zombie » |
| mort | `Death01` (UAL1) ; aujourd'hui la mort est physique (ragdoll) | moyenne |
| escalade | `ClimbUp_1m_RM` | bonne pour une barricade ou un muret |
| se relever du sol | `LayToIdle` | bonne pour une sortie de l'eau |

Les clips UAL1 sont faits pour un autre squelette que UAL2 (l'ancien script ne les gardait pas pour cette raison). Avec le reciblage humanoïde de Godot, les deux se rejouent sur le nouveau corps. **Je les intègre sans attendre.**

### À télécharger toi-même : Mixamo (gratuit, compte Adobe)

Licence : usage libre de droits dans un jeu commercial ([FAQ Mixamo](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html)) ; **interdit de redistribuer les fichiers bruts** (réponses d'Adobe sur [son forum](https://community.adobe.com/t5/mixamo-discussions/mixamo-faq-licensing-royalties-ownership-eula-and-tos/td-p/13234775)). Donc jamais dans git.

Réglages pour chaque clip : personnage par défaut (Y Bot) ; bouton **Download** → Format **FBX Binary (.fbx)**, Skin **Without Skin** (sauf le premier : **With Skin**, pour avoir la pose de repos), Frames per Second **30**, Keyframe Reduction **none** ; cocher **In Place** quand la case existe (marches, courses). Dossier : `games/002-maree-noire/imports/mixamo/`, sans renommer les fichiers.

Liste (noms tels qu'on les tape dans la recherche Mixamo ; prends la première variante proposée si plusieurs) :
1. `Zombie Walk` (deux variantes différentes si possible)
2. `Zombie Idle`
3. `Zombie Attack`, `Zombie Punching`, `Zombie Biting`
4. `Zombie Reaction Hit` (et `Zombie Hit` s'il existe)
5. `Zombie Death`, `Zombie Dying`
6. `Zombie Scream` (alerte quand il repère le joueur)
7. `Zombie Crawl` (Noyé blessé aux jambes, plus tard)
8. `Zombie Stand Up` (sortie de l'eau)
9. `Zombie Running` (Lame de fond)
10. `Climbing Up Wall` ou `Climbing` (franchir un muret)

### Payant (à toi de décider ; pas nécessaire avant d'essayer Mixamo)

- Gamma Studio « Mocap Zombie » sur Fab : 89 animations capturées à 120 i/s ; un lot de trois packs (225 animations) dont la somme séparée est affichée à 128,97 $ ([lot](https://www.fab.com/bundles/94f1b9dd-d82e-4199-ae5d-e3c8d02d76da)). Licence Fab Standard : usage dans un jeu y compris hors Unreal, fichiers bruts non redistribuables, donc même traitement que Mixamo. Gain : des démarches plus variées qu'avec Mixamo. Prix exact du pack seul non vérifié.

## 3. Armes (Sketchfab, CC BY 4.0, à télécharger toi-même)

CC BY 4.0 autorise la redistribution : une fois téléchargés, je peux les versionner dans le dépôt public, avec le crédit dans `CREDITS.md` et dans les crédits du jeu. Le téléchargement demande un compte Sketchfab (gratuit).

Réglages : bouton **Download 3D Model** → **glTF** (« Autoconverted format ») ; garder le zip tel quel dans `games/002-maree-noire/imports/sketchfab/<identifiant>/` (identifiant = les 8 premiers caractères ci-dessous). Pour le MAT-49 animé de Vasily, prendre aussi le **format original**.

| Choix | Modèle | Auteur | Faces | Époque | Remarques |
|---|---|---|---|---|---|
| **Pistolet, 1er choix** | [M1911 pistol](https://sketchfab.com/3d-models/80a0b8a6c4314da4a7b3a7cfe6cec1d4) `80a0b8a6` | e.belous | 23 160 | M1911A1 (1924), bronzé usé, plaquettes bois quadrillées | le plus réaliste ; un peu lourd pour une arme, tient en vue à la première personne |
| Pistolet, 2e choix | [low-poly Colt M1911 A1](https://sketchfab.com/3d-models/b934a0fbc1af45a8b12ea17e84239603) `b934a0fb` | D_U | 8 979 | idem, avec chargeur séparé | plus propre, moins usé ; chargeur déjà séparé (rechargement) |
| **Fusil** | [MAS 49/56](https://sketchfab.com/3d-models/356f3414c5e049ebaa8ed772b1436062) `356f3414` | calico16 | 17 923 | MAS 49/56 (1956), en service en 1974 | le seul MAS texturé et réaliste ; le jeu dit « MAS 49 » : la 49/56 est la version d'époque |
| Fusil, 2e choix | [low-poly MAS-49/56](https://sketchfab.com/3d-models/c37a869737064bb8ac9ced583a2d5cda) `c37a8697` | D_U | 4 274 | idem | vignette peu texturée : à vérifier |
| **Pistolet-mitrailleur** | [MAT-49](https://sketchfab.com/3d-models/59e02cafc58c4a55ba48c41eb68cf0ce) `59e02caf` | Vasily | 32 133 | MAT 49 (1949) | **riggé et animé** (pièces mobiles) ; le plus lourd |
| PM, 2e choix | [MAT-49](https://sketchfab.com/3d-models/cc2271f794c748da85f48c40202fac7f) `cc2271f7` | Joe-Louis | 17 882 | idem | très bel usure (Substance Painter) |
| **Fusil de chasse** | [Double Barrel Shotgun](https://sketchfab.com/3d-models/3a47daa893194d618fbd2cdefbbaa4f9) `3a47daa8` | Connor S. Nielsen | 46 168 | juxtaposé classique, crosse bois | le plus réaliste ; à décimer (environ 15 000) |
| Chasse, 2e choix | [Double-Barrelled Shotgun](https://sketchfab.com/3d-models/57dec8af9ad242369565363987559d9d) `57dec8af` | Charlie Tinley | 9 052 | juxtaposé | plus léger |

Écartés : [M1911 Handgun](https://sketchfab.com/3d-models/1f2209650c1d47cfb8d686ab99258409) (pistolet moderne bicolore), modèles « NonCommercial », low-poly à couleurs plates (TastyTony : bons mais d'un autre style). Poly Haven a un `service_pistol` CC0 (type P38, que la France a utilisé après guerre) : solution de repli immédiate, mais ce n'est pas un M1911.

**Décision de jeu à prendre** : le fusil de chasse du jeu est un fusil à pompe (données `shotgun`). Le fusil de chasse français de 1974 est un juxtaposé à deux coups (Manufrance, etc.). Passer au juxtaposé change le jeu : 2 cartouches, rechargement par bascule.

Textures : la vignette montre des matériaux PBR complets pour les premiers choix ; la résolution exacte se lit au téléchargement (l'API ne la donne pas sans compte). Je les réduis à 1K (armes à la première personne) et je vérifie dans le jeu.

Tous sont des modèles statiques (sauf le MAT-49 de Vasily) : je sépare culasse, glissière, chargeur et détente dans Blender pour les animations de rechargement, puis j'anime dans Godot comme aujourd'hui (pièces mobiles), avec les nouveaux bras.

## 4. Bras et mains

Sketchfab propose des bras riggés CC BY ([FPS Arms de BAMEN](https://sketchfab.com/3d-models/296d30fc705b4dff85c2c8a2d2724e7f), [First Person arms de DJMaesen](https://sketchfab.com/3d-models/e3c42c05b22944e5839deb8e003f0987), [First Person hands rigged de David Fischer](https://sketchfab.com/3d-models/547a45535f0c4fe787948f7a7a6a88db)), mais avec des mitaines tactiques modernes ou un style peint à la main. **Retenu** : tirer les bras du même corps MakeHuman (mains réalistes à 3 phalanges, manches du pull de laine, gants courts CC0). Même squelette, même style que les Noyés, rien à télécharger.

## 5. Objets du décor

Poly Haven (CC0, téléchargement automatique par `tools/fetch_polyhaven.py`), vignettes vérifiées :

| Modèle | Où | Époque |
|---|---|---|
| `modular_industrial_pipes_01` | labo, salle des machines, Quai | fonte peinte, vannes à volant : oui |
| `chemistry_set`, `vintage_microscope` | paillasses du labo (station de 1961) | verrerie et laiton : oui |
| `tool_cart` | atelier, Quai | chariot d'acier vert : oui |
| `caged_hanging_light` | labo, abri | réglette verte grillagée : oui |
| `modular_wooden_pier` | Quai, maison de l'éclusier | bois : oui |
| `old_gas_mask` | labo | oui |
| `portable_searchlight` | poste des gendarmes | plausible années 70 |

Écartés après vignette : `utility_box_01` (pictogrammes de danger modernes), `lateral_sea_marker` (bouée plastique moderne), `steel_frame_shelves_*` (rayonnage moderne), `water_manhole_cover` (texte anglais « WATER »).

**Caisses d'acier rouillé de la cour** : rien de satisfaisant en CC0 (Sketchfab n'a que des conteneurs de cargo ou des caisses « Star Wars »). Je les modélise dans Blender (coffre riveté, cornières, poignées, plaque pochoir), textures Poly Haven déjà présentes (`rusty_metal_02`, `painted_metal_shutter`).

## 6. Le Gardien

Le casque de scaphandrier du Gardien est fait de primitives. [Old Diving Helmet](https://sketchfab.com/3d-models/eff849bb58864ce19987fe9b7b5e28cc) `eff849bb` (Kingy, CC BY 4.0, 28 756 faces, cuivre et laiton) : à télécharger toi-même (glTF). [Rusty Diving Helmet](https://sketchfab.com/3d-models/6a4bc40246c94218bd0f73fff50ef447) (Mark Peters, 194 120 faces, textures 4K) est plus beau mais trop lourd sans gros travail de décimation.

## Assets non redistribuables (Mixamo, Fab) : trois solutions

| Solution | Pour | Contre |
|---|---|---|
| **A. Hors git, dans les builds seulement** : sources dans `imports/` ; un script les cuit dans `assets_private/` (ignoré par git) ; le jeu les charge s'ils sont là, sinon il garde les animations Quaternius | légal ; rien à configurer ; le dépôt public reste propre | les builds ne se refont que sur ton poste ; GitHub Actions teste la version de repli ; il faut un contrôle à l'export (« animations privées présentes ») |
| B. Dépôt privé séparé (sous-module git privé) | builds reproductibles ailleurs ; sauvegarde | un jeton secret dans la CI ; plus de mise en place ; reste privé |
| C. Pas de Mixamo : Quaternius seul (CC0) | aucune contrainte | marche et attaques moins crédibles, peu de variété |

Recommandation : **A** tout de suite (simple), B plus tard si un deuxième poste ou la CI doit faire les builds.

## Décisions

1. Mixamo : A, B ou C ? Si A ou B, télécharge la liste de la section 2.
2. Sketchfab : télécharge les armes (premiers choix) et le casque, ou dis-moi tes autres choix.
3. Fusil de chasse : rester au fusil à pompe ou passer au juxtaposé (2 coups) ?
4. MPFB : l'autoriser (plus de réglages de corps) ou garder mon script maison ?

Sources : [Quaternius UAL2](https://quaternius.com/packs/universalanimationlibrary2.html), [packs MakeHuman](https://static.makehumancommunity.org/assets/assetpacks.html), [MPFB](https://extensions.blender.org/add-ons/mpfb/), [Poly Haven](https://polyhaven.com/models), API Sketchfab (`api.sketchfab.com/v3/search`), [aide Mixamo](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html).
