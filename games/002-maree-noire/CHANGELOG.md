# MARÉE NOIRE — journal du jeu

## 2026-12-06 — Dix-neuvième demande : saut de qualité visuelle (1re partie : recherche d'assets, Noyés humains)

- **Recherche d'assets** (`docs/ASSET_RESEARCH.md`) : personnages, animations, armes, bras, objets, classés par gain, avec liens, auteurs, licences, redistribution, époque, polygones et ce que tu dois télécharger toi-même (Mixamo, Sketchfab), plus trois solutions pour les assets non redistribuables.
- **Les Noyés sont de vrais hommes** : corps MakeHuman (CC0) et vêtements d'époque des packs MakeHuman (CC0 et CC BY 4.0), construits par `tools/model_drowned.py` (Blender, ne lit que des fichiers de données) : un pêcheur (pull de pêcheur bleu marine, salopette cirée jaune, bottes de caoutchouc, bonnet), un mécanicien de la station (bleu de chauffe), un matelot (pull torsadé rouge, pantalon de laine, bonnet), un homme du bourg (pull écru, casquette). Ils remplacent le mannequin Quaternius peint par shader. Même squelette pour tous (53 os, mains à trois phalanges).
- Le script ajuste chaque vêtement au corps (tables `.mhclo` de MakeHuman), enlève la peau cachée, range les couches (bottes sous le pantalon, pantalon sous le pull) et repousse dessous ce qui traverse, efface les marques modernes (badge « MakeHuman » de la combinaison), teint les tissus et réduit les textures à 1K.
- **Matière noyée** : un seul shader posé sur les textures des vêtements : peau livide et marbrée, tissus trempés depuis les pieds, algues ; variations par Noyé ; yeux pâles lumineux (verts pour le Gardien, rouges pour le Noyé marqué). Le Gardien porte une toile de scaphandrier par-dessus, sans bonnet ni cheveux sous le casque.
- **Animations** : 10 clips Quaternius (CC0) reciblés sur le nouveau squelette par `tools/bake_drowned.gd` (rotation par rapport au repos, membres d'abord alignés T-pose → A-pose) : marche, attente, **deux attaques** (griffure, crochet), **réactions aux coups** (poitrine, tête : brèves, sans chute), recul, mort, escalade, relevé. La mort reste physique (ragdoll). L'escalade et le relevé sont prêts mais pas encore branchés sur un moment de jeu.
- Le spécimen des cuves du labo est un corps MakeHuman nu, teinté par la cuve.
- Performance (`tools/benchmark.gd`, cour, 16 Noyés, RTX 4060 Laptop, 1600×900) : Ultra 4,50 → 4,82 ms par image, Basse 3,66 → 3,76 ms ; budget 8,3 ms tenu. Poids : `assets/makehuman/` 8,3 Mo dans le dépôt, environ 10,6 Mo dans le build (textures compressées pour la carte graphique, animations), contre 0,4 Mo pour l'ancien mannequin ; le `.pck` Windows fait 318 Mo. Export Windows et Linux refait, test de fumée passé.
- Tests : `CORE_TESTS passed=115`, `SCENE_TESTS passed=385`, `BOT_TOUR passed=22`. Captures : `docs/evidence/41-noyes-makehuman.jpg` (vrai jeu : alignement, visages, marche, coup, recul, ragdoll, Gardien, cuves).

## 2026-12-06 — Dix-huitième demande : retours de partie (murs, coups, Noyés bloqués, béton, marteau)

- **On passait à travers les rambardes** de l'escalier du toit (bloc central de la cour) et du chemin de ronde : elles n'étaient que décor. Elles arrêtent maintenant le joueur (collisions réservées au joueur : les Noyés gardent leurs chemins).
- **On sautait par-dessus le mur du fort** depuis le chemin de ronde (plancher à 3,30 m, mur à 4 m : un saut suffisait) et on entrait dans le bourg encore fermé. Une collision réservée au joueur couvre maintenant tout le haut de l'enceinte, de la margelle à 8 m au-dessus ; portes et brèches restent ouvertes en dessous. Test : le vrai joueur saute contre le mur à cinq endroits du chemin de ronde ; sans la correction, il sort aux cinq (vérifié).
- **Des coups à travers les murs et les marches** : la portée d'attaque d'un Noyé se mesurait à plat, sans hauteur ni obstacle ; dans l'escalier du phare, un Noyé un tour plus bas (3,6 m sous les pieds) frappait. Un coup ne part et ne touche maintenant que si la cible est à hauteur d'homme (1,3 m d'écart au plus) et si rien de solide ne se trouve entre les deux (les barricades, elles, laissent passer les bras). Tests : un tour plus bas, non ; à travers le mur de la tour, non ; deux marches plus bas, oui.
- **Noyés bloqués** : un Noyé qui n'avance plus pendant environ 8 s alors que son chemin continue revient par une entrée cachée (comme les modes zombies du genre). Chaque blocage est noté dans le journal de session local avec sa zone et sa position ; `tools/telemetry_report.py` liste les endroits où ça arrive, pour corriger la carte à la source après tes parties. Test : un Noyé muré dans la cour repart par une entrée.
- **Bloc central de la cour** (« fait trop parfait ») : béton vieilli par un shader (`Weathering`) : béton coulé par levées (Poly Haven `concrete_wall_007`), plaques de béton taché (`dirty_concrete`), coulures de pluie sous chaque levée, pied sali et algues vertes (`concrete_moss`), coulures et pied plus humides. Semelle de fondation (coupée devant le rideau), appuis de fenêtre coulés, vitres sombres au lieu de plaques cyan. Le même béton sur le parapet du toit et la façade haute du labo.
- **Marteau** : on entendait encore un petit air en enchaînant les planches. Les trois enregistrements gardaient des notes nettes (vers 650 et 2 000 Hz) qui changeaient d'une variante à l'autre. Les trois viennent maintenant de la même paire de coups, résonances atténuées, coup sec ; même timbre à chaque planche.
- **Journal de session** : une partie relancée après la mort ou un retour au titre comptait comme « fermée anormalement » (la session n'était pas close) ; en lançant depuis l'éditeur, la version affichée était celle du dernier export (un commit de la veille). Corrigés.
- Lu dans ton journal de partie : la quête principale finie à la manche 4 ; la vague finale (24 Noyés) t'a tué sur la terrasse du phare. Question d'équilibrage ouverte (`BACKLOG.md`).
- Tests : `CORE_TESTS passed=115`, `SCENE_TESTS passed=385`, `BOT_TOUR passed=22`. Preuve : `docs/evidence/40-retours-partie-17.jpg` (bloc central avant et après, coin et pied du bloc, spectre du marteau avant et après).

## 2026-12-06 — Dix-septième demande : Job et Yves au phare

- **« La relève »** (`ReliefQuest`), la suite des « Feux de Job ». On ne voit toujours ni Job ni Yves : leurs voix, leurs affaires, deux lanternes sur l'eau.
  1. Après les feux de Job, en arrivant sur la terrasse du phare, Job appelle depuis le récif : il a échoué la plate sur les rochers, sa jambe ne passe plus le parapet. Yves s'est barricadé dans la maison du gardien et n'ouvre à personne : il croit que tout ce qui frappe vient de la mer. Job a posé sa lanterne sur le parapet est.
  2. On porte la **lanterne du Bel-Espoir** jusqu'à la porte du gardien (avant, la porte est « barrée de l'intérieur »).
  3. Yves répond derrière la porte : il reconnaît la lanterne de son père, mais n'ouvrira pas tant que les Noyés montent. **Il faut tenir jusqu'à la marée basse** (la fin de la manche en cours, ou de la suivante si on pose la lanterne entre deux manches).
  4. À la marée basse, il tire la barre : la porte s'entrouvre sur la lumière d'une lampe, son livre de quart est sur le seuil.
  5. Le livre dit ce qu'est devenu **Fañch Quéméneur**, le gardien : pris par une lame en cherchant les éclats de la lentille, remonté le soir « avec la lumière du phare dans les yeux » ; « s'il revient, rendez-le à la mer, sur le quai, comme il l'écrivait dans son carnet » (le lien avec le Noyé marqué de la quête principale).
  6. Récompense : Yves a versé le reste du pétrole dans **deux feux sur la terrasse**, près des deux endroits où les Noyés escaladent le parapet : ils y hésitent (comme près des feux du bourg), utile pour le final au phare. Job et Yves rentrent au bourg en plate, deux lanternes ; la plate reste à la cale, une lanterne allumée. À l'Abri, une couverture pliée, une casquette de gardien et un second quart rejoignent le coin de Job. Succès « La relève ».
- **Défaut corrigé dans la livraison précédente** : la route de la plate (slip → phare) passait sur les rochers du récif, qui sont un décor sans collision : le test « la route ne touche aucune terre » ne pouvait pas les voir. La plate passe maintenant à l'est du récif, par l'eau libre, et s'échoue à son bord (61,5 ; −21,5). Le test donne aux rochers des collisions provisoires (couche à part, retirées ensuite) et vérifie d'abord qu'il voit bien un rocher connu.
- **Défaut corrigé** : une des deux entrées des Noyés sur la terrasse du phare (25,6 ; −53,2) était à l'intérieur de la maison du gardien. Elle est entre la maison et la tour ; un test vérifie que chaque entrée est dégagée.
- La porte du gardien est en planches peintes du gris-bleu des volets de la côte (c'était une plaque sombre). Elle s'ouvre vers l'extérieur sur un vrai collisionneur.
- Les lanternes de la plate sont de vraies lanternes posées sur les bancs (il n'y avait que la flamme).
- Chaque phrase et le livre d'Yves vont dans le Carnet ; l'état est sauvegardé (étape, manche à tenir).
- Tests : `CORE_TESTS passed=115`, `SCENE_TESTS passed=377`, `BOT_TOUR passed=22`. Preuve : `docs/evidence/39-la-releve-du-phare.jpg`.

## 2026-12-06 — Seizième demande : la quête de Job Le Bihan

- **« Les feux de Job »** (`JobQuest`), quête secondaire courte. On ne voit jamais Job : sa voix dans le noir, ses affaires, sa lanterne sur l'eau.
  1. En entrant dans le bourg, Job appelle le gendarme depuis le noir : trois de ses feux sont éteints, sa jambe ne le porte plus, il reste du pétrole à la conserverie, contre la chaudière.
  2. Le bidon de pétrole (conserverie) permet de rallumer les trois braseros : rue de la Cale (nouveau, à l'entrée de la venelle), place du calvaire, côté est de la place.
  3. **Un feu rallumé fait hésiter les Noyés** qui passent à moins de 3,5 m : ils marchent à 55 % de leur vitesse, pour le reste de la nuit. Job l'annonce au premier feu.
  4. Les trois feux brûlent : Job parle de la lanterne d'Yves, son fils, gardien au phare depuis le 12 (le « Y. Le Bihan » du livre de quart). On la rallume au calvaire.
  5. Son livre est dans son coin de l'Abri du canot (paillasse, couverture, lanterne encore allumée, bottes, quart en fer). On y apprend ce qu'il sait des absents (le feu les fait hésiter, ils suivent le phare ; c'est lui qui a taillé la croix sans nom du scaphandrier) et qu'il a pris la plate pour aller chercher Yves.
  6. En sortant, on voit sa plate et sa lanterne s'éloigner de la cale vers le phare. Succès « Les feux de Job ».
- Chaque phrase de Job et son livre vont dans le Carnet (pause) : on ne perd jamais le fil. L'état est sauvegardé (feux rallumés, bidon, étapes).
- Braseros : un feu peut être froid (cendres grises, pas de lumière) puis repris (flammes et lumière qui montent en une seconde) ; son de feu qui prend (`ignite`, synthétisé).
- Histoire (`docs/STORY.md`) : la famille Le Bihan relie le café (Maryvonne, sa fille), le phare (Yves, son fils), l'Enclos (le cénotaphe de René, son frère, 1951) et le tableau des sauvetages (son Bel-Espoir, sauvé en 1971).
- Tests : `SCENE_TESTS passed=352` (la quête de bout en bout, feux froids au départ, invites, ralentissement d'un Noyé près d'un feu, sauvegarde, carnet, la route de la plate ne touche aucune terre), `CORE_TESTS passed=115`, `BOT_TOUR passed=22`. Preuve : `docs/evidence/38-quete-job-le-bihan.jpg`.

## 2026-12-05 — Quinzième demande (suite) : les trois autres zones habillées, chaîne qualité

- **L'Enclos** (« habille les trois autres zones pareil ») : cénotaphes gravés « péri en mer » (dont la famille Abgrall du Saint-Yves), chrysanthèmes de la Toussaint, croix celtique, maquette de chalutier suspendue en ex-voto dans la nef, saint et chandeliers à l'autel, cierges, bannière de la paroisse, lancettes éclairées par la lune, tapis rouge ; trois dalles poussées sur des tombes vides et les traînées depuis la grève (les absents sont sortis), le tas de terre et les outils du fossoyeur, brume entre les rangs, une barque retournée sur la grève.
- **La Conserverie** : la chaudière et sa cheminée de granit (visible depuis la place), sacs de sel, caisses, paniers empilés, l'avis de fermeture (30 juin 1971) et l'affiche du cinquantenaire de la grève des Penn Sardin (Douarnenez, 1924), tabliers et coiffes aux patères, la pointeuse, des boîtes de sardines sur les tables et par terre, des grilles de séchage, une verrière cassée avec un rayon de lune et de la saumure au sol, les traînées depuis la cale.
- **L'Abri du canot** : le canot a une vraie coque (`BoatHull` : pointue aux deux bouts, peinte dehors, bois dedans ; c'était un prisme blanc), son nom et sa timonerie ; les rails jusqu'à la cale, le câble du treuil, les cirés jaunes et les suroîts, les avirons, les glènes, l'établi, le tableau des sauvetages (le Saint-Yves en 1947, les recherches à la digue en 1966), le mât des signaux de tempête avec ses deux cônes, un youyou retourné, une ancre, filets et casiers.
- **Incohérences trouvées et corrigées** : une étagère plantée dans la porte ouest du hall de la conserverie ; un gilet de sauvetage accroché dans la porte latérale de l'abri ; l'affiche du fest-noz annonçait « samedi 17 novembre », un dimanche en 1974 ; les bancs du canot traversaient sa coque ; le nom du canot était à moitié dans la coque.
- **Nouveau test** : aucun objet de décor dans une embrasure de porte, vérifié en le faisant échouer avec l'ancienne étagère ; chemins des Noyés à travers chaque zone habillée.
- **Chaîne qualité** (`docs/QUALITY.md`) :
  - **pilote automatique** (`tests/bot_tour.gd`) : le vrai joueur traverse toute la carte (22 étapes, environ 670 m), vérifie les invites, échoue s'il tombe ou reste coincé ; dans `-Action Test` et la CI ;
  - **journal de session local** (`Telemetry`) : manches, achats, morts (zone, position), temps d'image par manche, sessions mal fermées ; rien n'est envoyé ; synthèse par `tools/telemetry_report.py` ;
  - **rapport de bug** sur **F8** (et Extras) : version, système, réglages, endroit, derniers événements, copié dans le presse-papiers ;
  - version et commit sous le titre (`BuildInfo`, écrits par l'export) ; moniteurs Godot `maree/…` ; modèle de ticket GitHub.
- Tests : `CORE_TESTS passed=115`, `SCENE_TESTS passed=328`, `BOT_TOUR passed=22`. Preuve : `docs/evidence/37-enclos-conserverie-abri.jpg`.

## 2026-12-05 — Quinzième demande : bourg habillé, mains, sons, musique, cinématique

- **Le bourg n'est plus vide** (« ça fait vide, garde une vraie DA ») : un décor qui raconte trois histoires sans texte, d'après les conventions des cartes Zombies de Black Ops 3 (densité d'objets, flaques de lumière chaude dans la nuit froide, feux, narration par le décor), avec des objets à nous (`BourgDressing`, `docs/ART_BIBLE.md` « Le bourg ») :
  - **l'évacuation du 13 novembre 1974** : valises sur la route du fort, voiture sous sa bâche, diable renversé, terrasse du Café du Port renversée, papiers dans la rue ;
  - **la veille** : barrage des gendarmes devant la Porte du fort (barrières de police rayées, caisses, un feu), sacs de sable contre la marée autour du calvaire ;
  - **la mer dans les rues** : traînées mouillées qui brillent et goémon depuis les portails de jardin, filets qui sèchent et casiers, flaques, brume basse dans les chemins creux ;
  - **la vie du bourg** : poteaux et fils qui pendent, gouttières et descentes, seuils de granite, jardinières, fenêtres condamnées, linge aux fils des venelles, avis du préfet, affiche du fest-noz du samedi 16 (le 17 était un dimanche en 1974 : corrigé à la quinzième revue), réclames peintes sur les pignons (fictives), bordures, ardoises tombées des toits, ardoise du café, bouteilles et lampe à pétrole au comptoir, la fourche de Jeanne Le Ru au mur du café ;
  - **les feux** : braseros dans des fûts (flammes, braises, fumée) et lanternes posées sur les marches du calvaire pour les absents, entretenus par **Job Le Bihan**, le seul qui a refusé le car (`docs/STORY.md`) ;
  - 23 modèles Poly Haven (CC0), chacun vérifié sur sa vignette (époque) ; le reste est construit en code (sacs de toile tissée, filets, traînées, poteaux, barrières).
- **Mains** (« on dirait de la pâte à modeler ») : gants en vrai cuir brun usé et manches de caban en laine à chevrons teinte marine (textures Poly Haven CC0), relief tiré des textures, reflet du cuir, ourlet au poignet.
- **Bruitages qui vont avec l'action** :
  - l'établi de la Grande Marée sonne un télégraphe d'ordres de machine de navire (il grinçait comme une grille) ;
  - un remède : le bouchon, puis une gorgée (c'était un cliquetis) ;
  - une arme prise au mur : la culasse armée ;
  - la porte de chêne grince, un rideau métallique roule, une grille racle ;
  - la caisse de bord : le couvercle grince (plus de boîte à musique) ;
  - un succès : une page du carnet tournée (c'était la boîte à musique) ;
  - une croix de cire : un froissement ;
  - le gendarme blessé : un cri (c'était un bruit sourd synthétique) ;
  - les munitions : deux chocs sourds au lieu d'un carillon.
- **Bande sonore** (Kevin MacLeod, CC BY 4.0, créditée) : « Myst on the Moor » au titre et pendant le film ; « Dark Fog » basse sous les manches calmes ; « Gathering Darkness » quand les Noyés pressent (nuit de brume, manche 12 et plus, Gardien, foule) ; « Lightless Dawn » quand le joueur est englouti. Fondus enchaînés sur un bus Musique. **Options > Son** : volume général et musique.
- **Cinématique d'ouverture** (`IntroFilm`, 27 s, toute touche la passe) : la pointe et son phare depuis la mer, la rue évacuée, les lanternes du calvaire, puis par-dessus le mur du fort jusqu'aux yeux du joueur ; bandes noires, texte à la machine à écrire. « Rejouer » la saute.
- **Revue en images** avant livraison : bande claire au poignet (points de couture trop fins), bûches qui s'éclairaient en blanc, cordes à linge à 25 cm des murs, affiche datée de 1973 au lieu de 1974 : corrigés.
- **Mesures** : Bourg en Ultra 3,28 ms (2,93 ms avant l'habillage), RTX 4060 Laptop, 1600×900. Tests : `CORE_TESTS passed=115`, `SCENE_TESTS passed=314` (boucle du calvaire dégagée, chemins de la porte au café et aux portails, décor présent, sons de chaque action, humeurs de la musique, volumes, film qui retient la nuit et rend la caméra).
- **Preuves** : `docs/evidence/34-bourg-habille.jpg`, `35-mains-cuir-laine.jpg`, `36-film-ouverture.jpg`.

## 2026-12-05 — Quatorzième demande : carte ×4, gameplay, histoire, barricades logiques

- **Barricades** (« le son de reconstruction n'est pas logique », puis « une musique horrible ») :
  - **Cause du son** : l'enregistrement de 0,9 s (deux coups de marteau) était relancé toutes les 0,45 s, donc coupé en plein milieu. Il jouait en plus « dans la tête » du joueur.
  - **Cause de la « musique »** : après chaque coup, la planche résonnait sur des notes nettes (environ 225, 275 et 625 Hz). Les trois variantes ayant des notes différentes, une suite de planches jouait une petite mélodie. La résonance est maintenant coupée : il reste un « toc » sec de 0,1 s par coup.
  - **Ce qu'on voit maintenant** : une planche de rechange est prise sur la pile posée près de chaque brèche et glisse en place. Ensuite viennent deux coups d'un vrai marteau (modèle Poly Haven CC0) tenu en main, calés sur les coups du son. L'arme est baissée et on ne peut pas tirer pendant ce temps. Le son vient de la brèche. Une planche prend 1,05 s.
  - Les planches avaient la texture du métal rouillé : elles sont maintenant en bois patiné.
- **Carte quatre fois plus grande** : de 2 059 à **8 590 m²** de surface où le joueur peut marcher. Cette surface est mesurée par `MapArea` (le maillage de navigation que le joueur atteint) et vérifiée par un test. Lot 6, plan dans `docs/BOURG_PLAN.md` :
  - **Le Bourg** (Porte du fort au sud de la Cour, 1 000) :
    - le glacis et ses vieux canons ;
    - la rue de la Cale, entre des maisons de granite et chaulées aux toits d'ardoise ;
    - des venelles autour des pâtés de maisons ;
    - la place du calvaire, une boucle autour du calvaire ;
    - le **Café du Port**, avec le **Lambig de l'Aïeul** (porter une troisième arme) et le fusil de chasse du grand-père.
  - **L'Enclos** (1 250, deux entrées) : la chapelle Notre-Dame-des-Flots (bancs, autel, clocher-mur), le cimetière des disparus (des cénotaphes, entre lesquels on tourne) et l'ossuaire des absents.
  - **La Conserverie** (1 250, deux entrées) :
    - le hall des sardines, avec deux longues tables pour faire tourner les Noyés ;
    - le **piège à vapeur des autoclaves** (1 000 points, 25 s, il faut le courant, il brûle aussi le joueur) ;
    - le pistolet-mitrailleur au mur ;
    - la cale sur l'anse.
  - **L'Abri du canot** (1 000, deux entrées) : le canot de sauvetage sur son chariot, la cale vers la mer, les bouées, le fusil de bord.
  - **Accès et anneau** : chaque zone a deux entrées, et la carte forme un grand anneau. Les Noyés entrent par les portails de jardin que les villageois ont barricadés en partant, par le mur du cimetière côté grève et par les cales. Ces barricades se réparent comme celles du fort. Les apparitions du glacis s'arrêtent quand le bourg ouvre.
  - **Décor et performances** : la falaise sud est repoussée derrière le bourg, et une anse est ouverte à l'ouest. Les nouveaux assets sont CC0 (ardoise, enduit, herbe, tables, tonneaux, bancs, canon, porte, réverbères, étagères, paniers) et ont été vérifiés en image (`tools/lineup_models.gd`). Performance (RTX 4060 Laptop, 1600×900) : Cour en Ultra de 4,00 à 4,35 ms, Bourg 2,93 ms.
- **Réflexion gameplay** (`docs/GAMEPLAY.md`) : ce que les joueurs aiment (des boucles dans un grand anneau, des salles pour entraîner les Noyés, des apparitions qu'on maîtrise, un objectif par zone) et le défaut reproché à Sker Ritual (la répétition), avec sources.
- **Histoire** (`docs/STORY.md`) :
  - **Lanvor**, la paroisse engloutie au fond de la Fosse ;
  - **les absents**, ces marins que la mer n'a pas rendus et que les pompes de la station ont tirés avec l'eau ;
  - les gens de Kerlann ;
  - pourquoi le phare « appelle ».
- **En jeu** :
  - **Quête « Les absents »** : six croix de cire, chacune au nom d'un disparu, à trouver dans la station et le bourg. À l'ossuaire, chaque croix déposée fait lire le nom et l'histoire du disparu. Les six ensemble donnent une seconde chance qui revient à chaque manche, et le succès « Les absents » (24 succès en tout).
  - **Radio de Brest** : neuf messages tapés sur fond de grésillement, des manches 1 à 20. Brest appelle, promet la vedette, puis n'entend plus que la cloche.
- **Corrections** :
  - Une porte ouverte pendant que la navigation se recalcule (environ une seconde avec le bourg) n'est plus ignorée : les recalculs passent en file.
  - Une partie avec trois armes se sauvegarde et se reprend.
  - La page de l'ossuaire n'annonce pas faussement qu'elle va dans le carnet.
- **Correctifs après la partie du propriétaire** (« des défauts aussi aberrants c'est interdit ») :
  - **Porte du fort** :
    - l'ouverture a maintenant la taille du battant de chêne : plus de fentes ;
    - le mur est refermé au-dessus, alors qu'on voyait le ciel par un trou ;
    - l'encadrement de granite est seulement côté glacis : piliers et linteau traversaient le chemin de ronde ;
    - plus de poteau du chemin de ronde dans l'embrasure.
  - **Contreforts du mur sud** : ils traversaient le plancher du chemin de ronde, ils sont désormais à l'extérieur.
  - **Conserverie** : le rideau remplit son ouverture sous un vrai linteau, et la porte nord du hall ne donne plus sur un autoclave.
  - **Café du Port** : le réverbère est à côté de la porte, plus devant.
  - **Herbe** : plus claire, pour que les ombres de lune ne ressemblent plus à des trous.
  - **Nouveaux tests** : chaque porte sous un mur remplit son ouverture, le mur est fermé au-dessus de la porte, rien ne dépasse dans le chemin de ronde, la porte ouverte est dégagée.
  - **Preuve** : `docs/evidence/33-porte-du-fort-corrigee.jpg`.
- Tests : 115 de règles, 291 de scène. Traductions : 327 messages anglais.

## 2026-12-05 — Treizième demande : rendu, personnalisation, accessibilité, coopération

- **Crachin les nuits de brume** : des gouttes tombent en biais avec le vent de mer autour du joueur. Les toits les arrêtent (labo, abris et phare restent au sec), grâce à une carte des hauteurs de la scène vue d'en haut. Une vraie pluie enregistrée (domaine public) s'étouffe sous un toit. Dehors, le sol fonce et se met à briller en une vingtaine de secondes : les lampes s'y reflètent. Il sèche à l'aube. Coût mesuré : Ultra de 4,00 à 4,04 ms par image. Luminosité moyenne des vues inchangée (36 sec, 39 et 32 mouillé).
- **Rendu** : anticrénelage SMAA quand le MSAA est coupé (Basse, Moyenne) ; débandage partout, contre les marches visibles dans les dégradés sombres du brouillard.
- **Options > Interface** : forme du réticule (croix, point, cercle, croix et point) et couleur (blanc, jaune, cyan, vert, magenta), enregistrées.
- **Indicateurs sonores** (accessibilité, désactivés par défaut) : la corne de brume, la vanne, une planche arrachée et un Noyé qui grogne dans ton dos (à moins de 14 m, hors du champ de vision) s'affichent avec un chevron dans leur direction, pendant 2,5 secondes.
- **Préparation de la coopération** (phase B, étape 5) : le jeu tient une liste de joueurs. Chaque Noyé choisit sa proie dans cette liste par une règle pure (`Targeting`) : le joueur debout le plus proche ; il garde sa proie si un autre n'est que légèrement plus près (2 m) et réévalue deux fois par seconde. Chaque Noyé et chaque caisse ont un identifiant stable et un nom unique, ce que la réplication réseau demande. La règle entre dans `data/rules_reference.json`, le contrat qu'un portage Roblox devra respecter.
- Les menus ne donnent plus le focus à un bouton d'une page déjà remplacée (12 erreurs en fin de test disparues).
- Tests : 112 de règles, 237 de scène.

## 2026-12-06 — Douzième demande : Roblox, langues, touches, fin de l'assainissement

- **Roblox** étudié (`docs/ROBLOX.md`) : possible comme second jeu en coopération, pas comme export ; ce qui se réutilise (conception, équilibrage, histoire, modèles CC0 allégés), classification « Restricted » réservée aux 18 ans et plus, monétisation, outils (Rojo, Lune), plan en 4 lots, et ce qui bloque (Studio non installé, installation de Lune à valider par le propriétaire).
- **Diffusion** (`docs/PUBLISHING.md`) : itch.io tout de suite, Steam Playtest, Next Fest de juin 2027 (inscriptions jusqu'au 25 avril 2027 ; celui de février 2027 est annulé).
- **Anglais** : tout le texte du jeu se traduit (`data/i18n/en.json`, 272 messages ; le français reste la clé), réglage Langue (celle du système au premier lancement), langue de secours française, contrôle `tools/i18n_check.py` en intégration continue, captures par langue (`tools/capture_lang.gd`).
- **Touches réassignables** (Contrôles > Touches : on clique, on appuie ; un conflit échange les touches ; enregistré ; réinitialisation ; la manette garde sa disposition). Les invites et la carte des commandes montrent les vraies touches. **Taille du texte** 100, 115 ou 130 %.
- **`RoundDirector`** : la nuit (manches, apparitions, brume, Gardien, vague finale, butin, bonus) sort de `game.gd` (603 lignes avec la façade).
- **Règles de référence** : `data/rules_reference.json` (manches 1 à 30, prix, récompenses) écrit par `tools/export_rules.gd` et vérifié par les tests. Un changement d'équilibrage est toujours voulu, et tout portage a un contrat à respecter.
- Les tests et outils n'écrivent plus jamais le fichier de réglages du joueur.
- Tests : 105 de règles, 221 de scène.

## 2026-12-05 — Onzième demande : recherche, audit et assainissement

- **Recherche** condensée en règles du projet (`docs/STANDARDS.md`, avec sources) : architecture, tests, plateformes et Steam Deck, préparation du réseau (modèle à serveur faisant autorité), monétisation éthique et lois européennes, accessibilité, page Steam.
- **Audit structurel** (`docs/AUDIT.md`) : mesures, tableau de bord par domaine, risques et feuille de route en trois phases.
- **Build reproductible** : préréglages d'export Windows et Linux, `-Action Export` qui lance la version exportée pour vérifier qu'elle démarre.
- **Intégration continue** : les deux suites de tests tournent sur GitHub Actions à chaque changement du jeu (premier passage : vert).
- **Monétisation** (`docs/MONETIZATION.md`) : jeu payant une fois, packs de soutien cosmétiques en DLC Steam, sans boîte à butin, monnaie ni minuterie. **Vestiaire** dans les Extras : 7 finitions d'armes (4 gagnées par des succès, 2 dans le futur pack « Gardien de phare »), catalogue `data/cosmetics.json` validé à la lecture, seule l'arme tenue change. Couche `Platform` : le seul code qui parle à Steam (succès, DLC, page boutique).
- **Manette** complète (disposition des FPS sur console), invites qui montrent le bouton de la manette quand on l'utilise, **champ de vision** réglable (70 à 110°), **mouvements réduits**, vitesse de visée à la manette ; Options en deux pages (Image, Contrôles), chaque page tient en 1280×800 (testé).
- **Préparation du réseau** : les points ne bougent plus que par `Player.earn()` et `Player.spend()` (vérifiés, journalisés avec leur raison).
- **Code assaini** : plus aucun appel aux fonctions privées d'une autre classe (152 avant) ; `game.gd` découpé en `Shop` (tous les achats), `GameAudio` (sons du jeu), `InputSetup` (commandes) : 965 → 735 lignes.
- Tests : 101 de règles, 209 de scène.

## 2026-12-02 — Dixième retour : nuit moins sombre, succès, chalutier peint

- **Trop sombre par moments** : clair de lune deux fois plus fort, lumière ambiante relevée, et les hublots grillagés à côté des brèches éclairent enfin (une ampoule derrière la grille ; on voit les Noyés arriver dehors). Luminosité moyenne des vues de jeu à peu près doublée (barricade 14 → 54 sur 255, Digue 12 → 22). Nouvelle option **Luminosité** (60 à 200 %), enregistrée.
- **23 succès**, prêts pour Steam : manches 1, 5, 10, 20 ; 500 Noyés, 100 tirs à la tête, 50 planches (compteurs cumulés d'une nuit à l'autre, avec leur progression) ; chaque zone ; le haut du phare ; 6 Noyés d'une seule chasse de vanne ; le Gardien ; le Rhum ; une nuit de brume ; l'établi ; la caisse de bord ; la Lame de fond ; quatre succès secrets pour la quête. Ticket « SUCCÈS » en haut à droite, page Extras > Succès. Les noms sont ceux de l'API Steam ; le jeu les transmet à Steam si l'extension GodotSteam est présente (procédure et tableau : `docs/PUBLISHING.md`).
- **Chalutier peint** : coque noire écaillée jusqu'au bois, antifouling rouge, timonerie en lames blanches, pont usé, ferrures galvanisées, filet sombre (textures Poly Haven CC0, projetées dans l'espace du bateau pour suivre son roulis) ; immatriculation BR 7412 posée le long de l'évasement de l'étrave, plus visible en miroir de l'autre bord.
- Tests : 96 de règles, 193 de scène.

## 2026-12-02 — Neuvième retour : netteté ; lot 5 : l'intérieur du phare et le final

- **Netteté** (« c'est un peu flou par moment ») : 147 textures sur 151 étaient importées sans mipmaps ni compression pour la carte graphique ; elles fourmillaient et bavaient en mouvement. Toutes passent en mipmaps + compression BPTC, filtrage anisotrope 16x. Les murs, sols, pavés, rochers et planches passent en 2k (couleur et relief). Brouillard de mer allégé (0,026 → 0,016), plus de voile de bloom, un peu plus de contraste, lumière ambiante relevée pour que les zones sombres restent lisibles, reprojection du brouillard réduite (moins de traînées en tournant). Avant/après : `docs/evidence/22-nettete-avant-apres.jpg`.
- **Le phare se visite** : une porte dans le soubassement (plaque « KERLANN 1868 »), un escalier de pierre en colimaçon de 105 marches autour d'un noyau, des fenêtres au clair de lune et des lampes à huile tout du long, puis la chambre de la lanterne (palier, rambarde sur la cage d'escalier, l'optique de Fresnel sur son socle de laiton) et la galerie extérieure tout autour, d'où l'on voit toute la station. Les Noyés suivent jusqu'en haut.
- **Le final de la quête** se joue maintenant là-haut : la lentille de secours se monte sur son socle, le phare se remet à tourner et appelle ; la moitié de la vague finale escalade la tour et passe par-dessus le garde-corps de la galerie. Quand c'est fini, le feu redevient blanc.
- Nouvelle page, « Livre de quart de Kerlann », dans la lanterne ; la « Consigne du port » renvoie au phare.
- Les pages ne se lisent plus que depuis leur propre étage (ni d'un toit au-dessus, ni du pied du phare sous la page de la lanterne).
- Tests : 96 de règles, 181 de scène (montée complète de l'escalier par le joueur, chemins des Noyés jusqu'au palier et à la galerie, page et lentille seulement dans la lanterne, grimpeurs sur la galerie).
- Performance (RTX 4060 Laptop, 16 Noyés, Ultra) : cour 5,7 ms par image (175 i/s), galerie du phare avec toute la station en vue 6,6 ms (152 i/s).

## 2026-12-02 — Lot 5 (début) : la Digue, le Phare, le Gardien de la Fosse

- **Zone 5, la Digue** : une grille de fer (1 500 points) dans le mur de mer du Bassin, une chaussée de granite, une terrasse rocheuse autour du phare ; on fait le tour de la tour ; les Noyés montent des rochers une fois la grille ouverte.
- **Rhum de l'Écluse** (1 500 points, sous l'auvent de la maison du gardien de phare) : un coup mortel relève le joueur une fois, avec 60 % de sa santé et 2,5 s de répit ; ensuite il faut en racheter.
- **Le Gardien de la Fosse**, toutes les 10 manches : l'ancien scaphandrier de la station, une fois et demie plus grand, 14 fois plus résistant, un coup lourd et long ; casque de laiton à hublot lumineux, combinaison de toile ; annoncé par la corne de brume ; 1 000 points et une caisse pleine quand il tombe.
- Consigne : après le Bassin, la Digue ; puis silence (le secret n'est jamais dit).
- Bannières sous la consigne (« Le Gardien de la Fosse » passait dessus).
- Rochers du décor écartés de la terrasse du phare ; maison du gardien plus petite, porte et fenêtre côté chaussée.
- Tests : 96 de règles, 170 de scène.

## 2026-12-02 — Lot 4 : le Bassin de marée, le chalutier, le phare, le chemin de ronde

- Plan vu de dessus écrit avant de construire (`docs/BASSIN_PLAN.md`) : boucles, goulots, repères, trois niveaux, deux sorties.
- **Zone 4, le Bassin de marée**, au nord du Quai, à peu près aussi grande que la Cour : ancien bassin de radoub du fort en granite, fosse à 2,2 m sous les quais, cale de halage et escalier de pierre pour y descendre, passerelle en bois au-dessus, écluse (portes intérieures ouvertes sous un passage, portes extérieures fermées contre la mer), maison de l'éclusier dont on peut monter sur le toit.
- Deux portes étanches à 1 250 points, l'une depuis le Quai, l'autre depuis la Cour : la carte fait maintenant une grande boucle Cour → Quai → Bassin → Cour. Les Noyés n'entrent par le Bassin qu'une fois celui-ci ouvert (par-dessus la porte d'écluse et le mur de mer).
- La marée : à chaque grande marée (toutes les 3 manches), l'eau monte dans la fosse ; le joueur y avance moitié moins vite, pas les Noyés.
- Piège, **la vanne de chasse** (1 000 points, il faut le courant, 45 s de recharge) : un torrent balaie la fosse pendant 8 s et noie les Noyés qui s'y trouvent ; le joueur pris en bas est blessé.
- Remède, **le Sel de Fosse** (1 500 points, maison de l'éclusier) : la santé revient plus tôt et plus vite, la course est plus rapide.
- Habillage : épave d'un canot sur la vase, ligne d'algues des grandes marées, bollards, chaînes, cordages, flaques, gilets de sauvetage, lanternes de quai ; page « Registre de l'éclusier » (la nuit du 13 novembre, et à quoi sert la vanne).
- Consigne : après le courant, elle indique le Bassin.
- **Nuits de brume** toutes les 5 manches : brouillard épais, Noyés 25 % plus rapides, corne de brume toute la nuit, caisse pleine sur le dernier Noyé.
- Bonus rare **Lame de fond** (un flotteur de pêche en verre bleu) : emporte tous les Noyés debout, 400 points.
- **Chalutier** du Quai modélisé dans Blender par script (`tools/model_trawler.py`) : coque lissée à partir de couples, pavois, timonerie, cheminée, mât de charge, potences de chalut latéral, treuil, filet ; immatriculé BR 7412.
- **Phare** en granite : soubassement sur le récif, fût effilé avec fenêtres, galerie en encorbellement et garde-corps, lanterne vitrée à montants, dôme, maison du gardien.
- **Chemin de ronde** en bois à 3,3 m le long du mur sud de la Cour : on voit par-dessus l'enceinte ; les Noyés y montent aussi.
- Postes radio de la quête : vrai poste de campagne d'époque (Poly Haven) au lieu de blocs.
- Sons réels : coups de marteau pour les planches, culasse manœuvrée en fin de rechargement, loquet rouillé des grilles, torrent de la vanne, gouttes dans la fosse (Commons, crédités).
- Tests : 94 de règles, 159 de scène. Performance mesurée le même soir avant et après le Bassin : 7,08 ms puis 7,33 ms par image en Ultra (RTX 4060 Laptop, 16 Noyés) ; la machine était plus lente qu'au relevé précédent (3,7 ms), sur batterie probablement.

## 2026-12-01 — Huitième partie : menus, rechargement, décor d'époque

- Menus plus courts, comme dans les jeux de tir : titre = Continuer / Nouvelle partie / Options / Extras / Quitter ; réglages et commandes dans Options (depuis le titre ou la pause), Historique et Crédits dans Extras ; la pause n'a plus de bouton Quitter.
- Corrigé : on pouvait acheter le fusil du mur depuis le toit, et lire la page du mécanicien depuis l'escalier (portée mesurée à plat). Rien n'est utilisable au-dessus du rez-de-chaussée ; la page du mécanicien est sur la façade de la cour, à côté du rideau (test).
- Rechargement à la main : la main gauche saisit le chargeur, l'ancien tombe hors champ, la main va chercher un chargeur neuf à la ceinture et l'enfonce ; fusil de chasse : trois cartouches portées une à une jusqu'à la fenêtre de chargement. Plus rien ne revient « en flottant ».
- Décor vérifié objet par objet pour 1974 : fûts plastique bleus et fûts à pictogrammes modernes remplacés par des fûts en acier peint ; réverbères à LED par des lanternes de quai sur potence ; échelles de bois par des échelles en fer scellées dans le quai ; coffrets électriques gris modernes retirés ; disjoncteur en tableau d'ardoise à fusibles porcelaine ; casiers métalliques modernes remplacés par des classeurs en bois ; bouteilles de gaz sans logo ; compresseur de démarrage et bidons d'huile en salle des machines. Les tuyauteries posées au hasard sont retirées (les tuyaux ne restent qu'en salle des machines, là où quelque chose circule).
- Les tests ne lisent plus la sauvegarde du joueur (ils avaient repris une vraie partie en manche 4 ; la sauvegarde n'a pas été modifiée).
- Tests : 92 de règles, 132 de scène.

## 2026-12-01 — Septième partie : corrections, sons réels, sauvegarde, côte et relief

- Corrigé : la page « Journal de veille radio » flottait dans l'ouverture de la cloison du labo (test : chaque page touche un mur).
- Corrigé : taper [E] vite reclouait les planches plus vite que maintenir [E] (délai commun, test).
- HUD : plus de dégradés rectangulaires dans les coins ni de plaque noire sous les invites ; lisibilité par un halo doux autour de chaque lettre.
- Début de partie guidé : ligne « Consigne » sous la manche (tenir, reclouer, gagner 750, ouvrir le Quai, le Laboratoire, réarmer le disjoncteur, puis silence sur le secret), avec distance et direction ; intro tapée à la machine au lancement de la nuit.
- Sons réels (Wikimedia Commons, crédités en jeu) : cloche de bord d'un navire (manche, trois coups à la grande marée), corne de brume (réponse du phare et au loin de temps en temps), parasites d'une radio analogique, déclic du disjoncteur, démarrage d'un diesel des années 30 puis ronronnement de la salle des machines, ressac sur galets.
- Sauvegarde : la nuit est enregistrée à chaque manche, à la fermeture de la fenêtre et au retour au menu ; « Continuer · manche N » au menu titre ; la mort l'efface. Écriture atomique, données validées à la lecture.
- Historique des nuits terminées (englouti, phare éteint, abandon) avec record, au menu titre.
- Côte de Kerlann autour du fort : falaise au sud et à l'ouest, estran au nord, récif du phare (photogrammétrie Poly Haven décimée dans Blender) ; mer animée d'un seul tenant.
- Enceinte en granite (le fort du XIXe siècle) avec chaperons et contreforts ; tuyauteries, coffrets électriques, lampes murales, jerricans, caisses militaires ; pont roulant sur le Quai.
- Verticalité : escalier de service en acier jusqu'au toit du bâtiment central (parapet, une seule descente) ; les Noyés y montent aussi.
- Histoire de référence : `docs/STORY.md` (le fort, la station, la Fosse, le gendarme maritime).
- Outils : `fetch_polyhaven.py`, `decimate_rocks.py` (Blender), `capture_view.gd`, `measure_models.gd`, `inspect_model.gd`.
- Tests : 92 de règles, 128 de scène. Performance (RTX 4060 Laptop, 16 Noyés) : Ultra 3,7 ms par image.

## 2026-12-01 — Sixième partie : vrais bras, apparitions, HUD et quête longue

- Pas enregistrés sur pierre (CC0) à la place du son synthétisé strident.
- L'arme se replie contre la poitrine près d'un mur au lieu de le traverser.
- Apparitions uniquement aux bords de la carte, cachées et à 12 m au moins ; deux fenêtres barricadées dans le mur extérieur du labo, chemin de falaise derrière.
- Vrais bras à la première personne (mannequin Quaternius à doigts) : gants de cuir, manches de caban, main gauche sous le garde-main par IK ; arêtes chanfreinées sur toutes les pièces des armes.
- HUD et menus : machine à écrire et pochoir (polices libres), bon de prime papier, chiffre romain de manche, invites sur plaque sombre, dégradés de coin.
- Quête « Ce que le phare appelle » en 7 étapes avec 6 pages d'indices et un carnet : radios en énigme, Noyé marqué, grande marée toutes les 3 manches, trois éclats de lentille, feu du port, vague finale, écran de fin.
- Tests : 85 de règles, 110 de scène (dont la quête de bout en bout).

## 2026-12-01 — Lot 3 : établi, quête des radios, double prime

- Simulation de l'économie sur 5 manches au seul pistolet (test) : 690 points après la manche 1, 5 540 après la 4 ; départ jamais bloquant, choix nécessaires.
- Double prime : médaille dorée « x2 » (3 % par élimination), primes doublées 20 s, compte à rebours doré.
- Caisse de bord : coule après 4 tirages et remonte dans une zone déjà ouverte (Cour, Quai, labo).
- Établi de la marée (salle des machines, il faut le courant, 2 500 points) : arme « Grande Marée », dégâts ×1,7, chargeur et réserve ×1,5, filets lumineux cyan.
- Quête secrète, étape 2 : trois postes radio avec un chiffre à la craie ; dans le bon ordre, le phare répond en rouge ; une erreur grésille et remet à zéro.
- Tests : 84 de règles, 92 de scène.

## 2026-12-01 — Lot 2 : barricades, armes au mur, caisse de bord

- Barricades : 5 planches par brèche ; les Noyés s'arrêtent dehors, les arrachent une à une (son d'éclatement) et entrent quand la brèche est nue ; [E] maintenu à l'intérieur les recloue (10 points, 200 maximum par manche).
- Fusil de chasse à pompe (8 plombs, prime une seule fois par tir) et pistolet-mitrailleur d'après le MAT 49, modélisés avec leurs mécanismes (pompe, culasse, cartouches glissées une à une).
- Inventaire à deux armes, départ au pistolet de service ; armes au mur : fusil dans la Cour (600), fusil de chasse sur le Quai (900), pistolet-mitrailleur au Laboratoire (1 200), munitions à moitié prix.
- Caisse de bord (950) : couvercle qui s'ouvre, faisceau de lumière, roulette d'armes qui ralentit, 8 s pour prendre ; boîte à musique grave.
- Tests : 80 de règles, 78 de scène. Performance inchangée (299 à 543 images/s dans la cour).

## 2026-12-01 — Plan complet et Laboratoire

- Plan de bout en bout (`docs/MAP_PLAN.md`) : systèmes (courant, remèdes, armes au mur, barricades, caisse de bord, établi, pièges, marée, boss), 5 zones, quête secrète en 5 étapes, 5 lots jusqu'à l'accès anticipé Steam.
- Zone 3, le Laboratoire (rideau de fer, 1 000 points) : salle des cuves avec spécimens, cuve brisée d'où sortent les Noyés, salle des machines ; éclairage de secours rouge, puis cyan quand le courant revient.
- Disjoncteur ([E]) : étape 1 de la quête ; rallume le labo, les cuves et les remèdes.
- Remèdes : Tonique du Marin (santé 160, 1 500 points) et Café de Quart sur le Quai (rechargement 35 % plus rapide, 1 000 points), affichés dans le HUD.
- 10 modèles CC0 Poly Haven (8 Mo) ; scénario « laboratoire » dans `tools/benchmark.gd` (196 à 595 images/s).

## 2026-12-01 — Le Quai, menus et son calé

- Retour au menu principal (pause et mort) ; écran « Commandes » ; carte des touches à côté du menu pause et en maintenant Tab en jeu.
- Coups de feu calés sur le tir (232 et 347 ms de bruit coupés au début des enregistrements) ; plus de « cloche » aiguë aux touches, remplacée par un impact sourd (test).
- Points : 10 par touche, 70 par élimination, 110 à la tête.
- Zone 2, le Quai : grille de fer à 750 points ([E]), chalutier amarré qui tangue, échelles d'où sortent les Noyés, caisses, fûts, pneus, lampadaires, feu rouge de port ; bord de mer crédible et collision « joueur ». 8 modèles CC0 Poly Haven, 8 Mo.
- Plan des zones (`docs/MAP_PLAN.md`) et note Steam / Roblox (`docs/PUBLISHING.md`).

## 2026-12-01 — Munitions et armes d'époque

- Les Noyés ne tombent plus à chaque tir à la tête : une courte secousse remplace l'animation de recul (test).
- Munitions : boîtes lâchées par les Noyés, plus fréquentes quand le joueur est à court, caisse rare qui remplit tout (une par manche), confirmation à l'écran et son ; 7 tests de règles, 3 de scène.
- Armes refaites à l'échelle réelle : pistolet de service inspiré du M1911, fusil inspiré du MAS 49 ; acier, noyer, gants et manches de caban ; culasse qui recule et reste ouverte à vide, chargeur qui sort au rechargement, douilles, visée sur les organes de visée.
- `tools/capture_weapons.gd` : captures de réglage des armes.

## 2026-12-01 — Morts en ragdoll, tenues des Noyés, changement d'arme

- Mort des Noyés « figée » : cause trouvée (les animations de mort et d'impact visaient un autre squelette et ne jouaient pas) ; remplacée par une mort physique qui garde l'élan et la poussée de la balle, puis le corps s'enfonce.
- 4 tenues de 1974 (ciré et suroît, bleu de chauffe, marinière, pull et bonnet), accrocs, algues, bottes, visage creusé ; un seul matériau partagé.
- Changement d'arme : molette, touche rapide (A en AZERTY, Q en QWERTY), liste des armes avec leurs touches, rappel des commandes au titre et en pause.
- Tests de scène : 35 (effondrement, ragdoll d'un seul tenant, molette, touche rapide).

## 2026-11-30 — Limites de carte, Noyés animés, HUD et sons

- Chute dans le vide corrigée : barricades visibles et collision réservée au joueur aux brèches, filet de sécurité ; test vérifié en échec sans la barricade.
- Noyés animés : mannequin et 7 animations Quaternius (CC0) extraits en 448 Ko ; matériau « noyé » ; zone de tir à la tête qui suit l'os animé.
- HUD : barre de santé, munitions, invites contextuelles, anneau de rechargement, direction des coups reçus.
- Vrais coups de feu (CC-BY 3.0, crédités) et 6 voix de Noyé (CC0), 88 Ko au total ; écran Crédits.
- Fusil CC0 testé puis écarté ; documentation des techniques retenues.

## 2026-11-30 — Rejeu, performances et début de direction artistique

- Menus titre, pause et mort à boutons ; « Rejouer » relance directement ; Échap ne quitte plus le jeu.
- Préréglages Basse à Ultra, plafond d'images par seconde (60 par défaut), compteur F3, réglages sauvegardés ; mesure sur RTX 4060 Laptop.
- Textures et accessoires CC0 Poly Haven ; flaques seulement là où l'eau s'accumule ; lampe cyan au laboratoire.
- Corrigés : menus collés en haut à gauche, voile sombre qui couvrait le jeu, manche qui traversait la caméra, flash trop gros.
- Bible artistique et inspiration ZombieSeasons ; 16 tests de scène.

## 2026-11-30 — Étape 1 : ressenti du tir

- Concept original (station océanographique bretonne, 1974, les Noyés), repérage de marché sourcé, GDD d'une page.
- Projet Godot 4.7.2 Forward+ autonome dans `games/002-maree-noire`.
- Armes en données avec cadence sur horloge, recul en décalage, dispersion en disque, visée, perte de dégâts à distance, multiplicateurs de tête.
- Contrôleur FPS (champ de vision horizontal de 90°, sprint, saut, balancement), arme en main éclairée sur sa propre couche, avec mains.
- Noyés avec navigation, temps d'élan avant l'attaque, recul à l'impact, chute.
- Cour de la station : sol mouillé réfléchissant, lampes au sodium, phare dans le brouillard volumétrique.
- HUD : réticule dynamique, marqueurs de touche, munitions, vignettes ; pause et mort.
- Sons procéduraux ; manches de prototype.
- Tests : 43 sur la logique, 10 en scène ; 5 captures du vrai rendu.
