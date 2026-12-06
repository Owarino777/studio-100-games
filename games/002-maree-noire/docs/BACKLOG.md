# MARÉE NOIRE — plan en cours et backlog

Règle : une idée sort de ce fichier dès qu'elle est intégrée (elle passe alors dans `CHANGELOG.md` et `README.md`).

## Dix-neuvième demande (06/12/2026) — saut de qualité visuelle, en cours

Rapport de recherche : `docs/ASSET_RESEARCH.md`. Fait : Noyés humains MakeHuman, 10 animations reciblées, spécimens du labo.

Décisions du propriétaire (voir la fin de `ASSET_RESEARCH.md`) :
- Mixamo : solution A (hors git, dans les builds), B (dépôt privé) ou C (Quaternius seul) ? Puis télécharger la liste.
- Sketchfab : télécharger les quatre armes et le casque de scaphandrier (liens et réglages dans le rapport).
- Fusil de chasse : pompe ou juxtaposé à deux coups ?
- MPFB : l'autoriser, ou garder le script maison ?

Reste à faire, dans l'ordre de la demande :
1. Noyés : un ciré à capuche et un suroît modélisés (rien de libre ne convient) ; brancher l'escalade (barricades, murets) et le relevé (sortie de l'eau) ; animations Mixamo si la solution A ou B est choisie ; plus de variété de visages (âge, corpulence) ; LOD vérifiés de loin.
2. Bras à la première personne tirés du corps MakeHuman (mains réalistes, manches de laine, gants courts) ; armes Sketchfab dès qu'elles sont dans `imports/`, avec culasse, glissière et chargeur séparés pour les rechargements.
3. Décors : caisses d'acier rivetées modélisées pour la cour ; tuyauteries, verrerie, microscope, chariot d'atelier, réglettes (Poly Haven) au labo et au Quai ; béton vieilli (`Weathering`) sur le labo, le Quai et la maison de l'éclusier.
4. Plan de niveau vu de dessus, zone par zone (boucles, goulots, repères visibles de loin, hauteurs, lignes de vue, deux sorties), puis tests.

Limites connues :
- Un Noyé pèse 27 000 à 47 000 triangles (le mécanicien garde tout son corps sous la combinaison) ; mesuré : +0,3 ms en Ultra avec 16 Noyés. À revoir avec 24 Noyés et sur machine modeste.
- Le cou du mécanicien garde un petit cran au bord du col quand la tête tourne fort.
- Les réactions aux coups et les attaques viennent d'animations génériques Quaternius, pas de vraies animations de zombie (Mixamo ou capture payante pour mieux faire).

## Dix-huitième demande (06/12/2026) — fait, à valider en jouant

Fait : rambardes solides, plus de saut par-dessus l'enceinte, coups seulement à hauteur et sans mur entre, Noyés bloqués renvoyés à une entrée (et notés dans le journal), béton vieilli du bloc central, marteau sans notes, journal de session juste.

Questions pour la prochaine partie :
- Les Noyés bloqués : où ça arrive encore ? (`python tools/telemetry_report.py`, section « Noyés bloqués », après la partie.)
- D'autres bâtiments te paraissent-ils « trop parfaits » ? Le même béton peut habiller le labo, le Quai et la maison de l'éclusier.
- La vague finale à la manche 4 (24 Noyés) : faut-il exiger une manche minimale pour monter la lentille, ou adapter la vague à la manche ?

Reste à faire :
- Les caisses d'acier rouillé de la cour (cubes texturés) sont du même niveau que le bloc d'avant : à remplacer par de vraies caisses modélisées.
- Une sonde générale « peut-on sortir d'une zone fermée en sautant » sur toute la carte ; aujourd'hui, seuls le chemin de ronde et les escaliers sont testés.

## Dix-septième demande (06/12/2026) — fait, à valider en jouant

Fait : quête « La relève » (`ReliefQuest`) : la voix de Job depuis le récif, la lanterne du Bel-Espoir portée à la porte du gardien, une marée à tenir, la porte qui s'entrouvre, le livre d'Yves (le sort de Fañch Quéméneur), deux feux sur la terrasse, la plate qui rentre avec deux lanternes, les affaires d'Yves à l'Abri, succès, carnet, sauvegarde. Corrigé : la route de la plate passait sur les rochers du récif ; une entrée des Noyés était dans la maison du gardien.

Questions pour la prochaine partie :
- La marée à tenir devant la porte : trop longue, trop courte ? Faut-il un compte à rebours ou un rappel à l'écran ?
- Les deux feux de la terrasse aident-ils vraiment pendant le final au phare ?
- La plate et ses deux silhouettes se voient de loin et de nuit : suffisant, ou faut-il de vrais personnages (modèle à faire, il n'y en a aucun de vivant dans le jeu) ?
- Le lien entre Fañch et le Noyé marqué est seulement suggéré : assez clair, ou trop discret ?

Reste à faire :
- Si les deux silhouettes gênent de près : vrais personnages assis (modèles et poses à trouver, licence libre).

## Seizième demande (06/12/2026) — fait, à valider en jouant

Fait : quête « Les feux de Job » (`JobQuest`), braseros froids puis rallumés, Noyés ralentis près d'un feu rallumé, coin de Job à l'Abri, sa plate qui part vers le phare, succès, carnet, sauvegarde.

Questions pour la prochaine partie :
- La voix de Job (texte tapé comme la radio) suffit-elle, ou faut-il une vraie voix enregistrée (comédien breton, droits à prévoir) ?
- Le ralentissement près des feux (55 %, 3,5 m) : trop fort, pas assez visible ?
- La plate qui s'éloigne : l'as-tu vue ? Faut-il un indice pour regarder vers la cale ?

## Quinzième demande, suite (05/12/2026) — fait, à valider en jouant

Fait : Enclos, Conserverie et Abri du canot habillés (`EnclosDressing`, `CanneryDressing`, `AbriDressing`, `BoatHull`), test « rien dans une porte », pilote automatique, journal de session local, rapport de bug F8, version affichée, `docs/QUALITY.md`.

Reste à faire :
- Le hall de la conserverie reste grand et sombre : plus de matériel (tapis roulant, étiqueteuse) si les parties le demandent.
- Les tabliers et cirés sont des plaques : des vêtements modélisés (Blender) seraient mieux.
- Décisions du propriétaire (`docs/QUALITY.md`) : analytics ou rapports de plantage en ligne (consentement), bêta itch.io, captures de référence comparées.

## Quinzième demande (05/12/2026) — fait, à valider en jouant

Fait : bourg habillé (`BourgDressing`), mains en cuir et laine, bruitages remplacés, musique (`MusicDirector`), Options > Son, cinématique d'ouverture (`IntroFilm`).

Questions pour la prochaine partie :
- Le bourg paraît-il encore vide quelque part ? Où (capture) ?
- La musique : trop présente, pas assez, bon moment pour « Gathering Darkness » ?
- Le film : trop long, bon rythme, envie de le revoir à chaque nouvelle partie ?
- Les mains : la forme des doigts gêne-t-elle encore ?

Reste à faire :
- **Doigts** : la silhouette reste celle du mannequin Quaternius (doigts épais). Il faudrait un vrai modèle de bras à la première personne (sculpté, ou modélisé dans Blender) ; aucun modèle libre d'usage trouvé chez les sources qui acceptent les robots.
- Musique de manche : une courte ritournelle à chaque nouvelle manche, en plus de la cloche (à composer ou à trouver sous licence libre).
- Intérieurs des maisons : aujourd'hui pleines ; en ouvrir une ou deux (traverses, cachettes).

## Quatorzième demande (05/12/2026) — fait, à valider en jouant

Fait : barricade logique (planche de la pile, marteau, coups secs depuis la brèche, plus de « musique »), carte ×4 (lot 6 : Bourg, Enclos, Conserverie, Abri du canot), Lambig (trois armes), piège à vapeur, quête des croix de cire, radio de Brest, `GAMEPLAY.md`, histoire enrichie.

À valider en jouant :
1. Le bourg donne-t-il envie d'y aller, ou reste-t-on au fort ? La place du calvaire est-elle une bonne boucle à haute manche ?
2. La carte est-elle trop grande pour un joueur seul (temps de traversée, Noyés qui arrivent de loin) ?
3. Le son du marteau convient-il maintenant ? La réparation (1,05 s par planche) est-elle trop lente ?
4. La troisième arme (2 000 points) et la vapeur (1 000 points, 25 s) : prix justes ?
5. Les messages radio : lisibles en pleine manche, ou à déplacer entre les manches ?

Pistes suivantes :
- Bourg plus vivant : intérieurs de maisons ouvrables, étals du marché, enseignes, linge, vélos d'époque, chats noirs ; textures de façades plus variées (ambientCG).
- Un Noyé spécial du bourg (le goémonier, lent et coriace, ou une « sirène » qui attire la horde).
- Une arme du bourg : le fusil lance-fusées du canot de sauvetage (éclaire et brûle).
- Les croix de cire dans le carnet (menu pause), avec les noms déjà rendus.
- Les cloches de la chapelle qui sonnent la grande marée.

## Retours de la huitième partie (01/12/2026) — traités

Fait : menus regroupés (Options, Extras), rien d'utilisable depuis le toit ou l'escalier, page du mécanicien déplacée, rechargement porté par la main, audit d'époque de tous les modèles (10 remplacés ou retirés), tests isolés de la sauvegarde du joueur.

Reste :
1. L'établi et la caisse de bord sont encore des assemblages de blocs (les radios sont faites).
2. Animations capturées (Noyés, bras) : Mixamo exige un compte Adobe et ses fichiers ne peuvent pas aller dans un dépôt public ; sources libres à évaluer : Quaternius (déjà utilisé, CC0), Sketchfab CC0/CC-BY (compte et jeton API du propriétaire).

## Après le lot 4 (02/12/2026)

À valider en jouant : le Bassin (trop grand ? assez lisible ?), la fosse inondée (punitive ?), la vanne (prix, durée, danger), le Sel de Fosse, les nuits de brume (trop dures à la manche 5 ?), la Lame de fond (fréquence), le chemin de ronde (trop fort ?).

Fait ensuite (lot 5, début) : la Digue, la terrasse du phare, le Rhum de l'Écluse, le Gardien de la Fosse.

À valider aussi : le Gardien (trop dur à la manche 10 ? assez lisible ?), le Rhum (assez cher ?), la Digue (utile ou cul-de-sac ?).

Fait ensuite (neuvième retour) : netteté (mipmaps, filtrage, textures 2k, brouillard allégé) ; l'intérieur du phare et le final à la lanterne.

À valider : la montée du phare (trop longue ? 105 marches, une dizaine de secondes en courant), le final en haut (trop facile en tenant le palier ? trop dur avec les grimpeurs ?), la nuit plus nette (encore assez d'ambiance ?).

Fait ensuite (dixième retour) : nuit moins sombre et option Luminosité ; 23 succès prêts pour Steam ; chalutier texturé.

À valider : la nuit éclaircie (encore assez d'ambiance ?), les succès (lesquels manquent ? trop faciles ?).

À décider (propriétaire) : créer la page Steamworks (100 $) pour brancher les succès et faire les icônes (deux par succès, 52 pour les 26 succès au 06/12).

Fait ensuite (onzième demande, 05/12) : recherche et règles (`STANDARDS.md`), audit (`AUDIT.md`), exports reproductibles, intégration continue, Vestiaire et monétisation cosmétique (`MONETIZATION.md`), manette, champ de vision, mouvements réduits, points centralisés, `game.gd` découpé.

Fait ensuite (douzième demande, 06/12) : `RoundDirector`, anglais, touches réassignables, taille du texte, règles de référence, étude Roblox (`ROBLOX.md`), diffusion (itch.io, Steam Playtest, Next Fest de juin 2027).

À valider en jouant : le jeu en anglais, la page Touches, la taille du texte.

Fait ensuite (treizième demande) : crachin des nuits de brume, SMAA et débandage, Options > Interface (réticule, indicateurs sonores), liste de joueurs et cible des Noyés, identifiants.

À valider en jouant : le crachin (trop dense ? gêne la visée ?), le sol mouillé, le son de pluie ; les réticules ; les indicateurs sonores (utiles ? trop nombreux ?).

Pistes ensuite (recherche du 05/12) : mode daltonien des marqueurs de touche ; éclairs lointains les nuits de brume ; `AreaLight3D` pour les néons du labo en Ultra seulement, après mesure ; matériaux ambientCG (CC0) pour varier les murs ; phase B étape 6 (entrées en commandes).

Prochain (phase B de l'audit) : les commandes d'entrée (la liste de joueurs est faite), puis un prototype de coopération à 2. En parallèle, si tu le souhaites : une démo sur itch.io ; le lot 1 de Roblox (après l'installation de Lune).
Petits restes : lumière dehors au sud pour voir arriver les Noyés depuis le chemin de ronde ; le chalutier en couleurs unies (pas de textures) ; la page d'intro trouvée au départ.

## Retours de la septième partie (01/12/2026) — traités

Fait : page flottante, consigne de départ, cloches réelles, réparation au tapotement, HUD sans cases, sons réels, sauvegarde et reprise, historique, côte et relief, toit accessible, histoire écrite.

Reste de cette demande (« aller encore plus loin ») :
Fait depuis (lot 4) : Bassin de marée, chemin de ronde, chalutier et phare modélisés, sons de rechargement, grille et planches, page de l'éclusier. Restent : quai à deux niveaux, labo avec mezzanine, armes sculptées, sons d'impacts et de la caisse de bord, page d'intro.

## En cours : passe « direction artistique » (suite)

Fait : menus et rejeu, qualité et plafond d'images, matériaux et accessoires Poly Haven, bible artistique.

Fait aussi : Noyés animés (Quaternius), HUD complet, vrais coups de feu et voix, écran Crédits, limites de carte, morts en ragdoll, 4 tenues d'époque, changement d'arme à la molette, munitions lâchées par les Noyés, armes d'époque modélisées avec mécanismes.

Fait aussi (01/12) : retour au menu principal, carte des commandes (pause, écran Commandes, Tab en jeu), coups de feu calés sur le tir, plus de « cloche » aux touches, points, grille payante et zone 2 (le Quai). Plan des zones : `MAP_PLAN.md`.

Fait aussi (01/12, lot 1 de `MAP_PLAN.md`) : zone 3 le Laboratoire, disjoncteur (étape 1 de la quête), remèdes Tonique du Marin et Café de Quart.

Fait aussi (01/12, lot 2) : barricades arrachées et réparées, fusil de chasse, pistolet-mitrailleur, inventaire à deux armes (départ au pistolet), armes au mur, caisse de bord.

Fait aussi (01/12, lot 3) : simulation de l'économie sur 5 manches (test), « double prime », caisse qui coule et remonte ailleurs, établi de la marée, radios (quête, étape 2).

Retours de la sixième partie (lots 2 et 3 joués, manche 7 atteinte) : équilibrage jugé bon ; pas stridents (remplacés par des enregistrements) ; quête finie en 5 minutes (refaite en 7 étapes avec indices) ; apparitions « entre deux pièces » (désormais aux bords, cachées, à 12 m au moins) ; arme qui traversait les objets (repli près des murs) ; mains carrées et rendu « Roblox » (vrais bras à doigts, pièces chanfreinées) ; HUD et game design à approfondir (direction typographique 1974).

Limites connues : le pistolet-mitrailleur réutilise le son du fusil joué plus aigu ; les prix affichés sur les panneaux (caisse, établi, armes au mur) sont écrits à la création, à reconstruire si un prix change en cours de partie.

Pistes de qualité ensuite : modèles d'armes sculptés (au lieu d'assemblages), animations de rechargement des bras, visages des Noyés, sons dédiés au pistolet-mitrailleur.

Reste, dans l'ordre (détail dans `MAP_PLAN.md`) :
1. **Lot 4** : le Bassin de marée, la marée (haute / basse), pièges, manches de grande marée, quête étapes 3 et 4.
2. **Armes, suite** : sons de rechargement synchronisés sur le chargeur, fumée à la bouche, inspection de l'arme, armoire à munitions payante à l'étape 2.
3. **Sons restants** : rechargement, impacts, pas sur béton, ressac réel (Freesound CC0 « Ocean Waves and Wind »).

## Retours de la première partie (30/11/2026)

- Recul très bien, tirs à la tête très bien ; sons « pas ouf » (en partie remplacés) ; joueur bloqué pour rejouer (corrigé) ; demande de performances, d'un HUD complet, de réalisme et de cohérence (en cours).
- Deuxième partie : chute dans le vide en sortant par une brèche (corrigé, voir `TECHNIQUES.md`).
- Troisième partie : Noyés appréciés ; animation de mort qui semble figée (cause trouvée : les animations de mort visaient un autre squelette ; remplacées par un ragdoll) ; apparence enrichie (tenues) ; plus aucune sortie de carte ; changement d'arme difficile à trouver (molette, touche rapide, liste à l'écran).
- Quatrième partie : mort en ragdoll appréciée ; les Noyés tombaient à chaque tir à la tête (corrigé : simple secousse) ; tenues « parfaites » ; demandes : récupérer des munitions (fait), armes plus belles (fait).
- Cinquième partie : retour au menu impossible (fait), touches introuvables en jeu (fait), « cloche » aiguë aux tirs (fait : c'étaient les sons de touche), décalage des coups de feu (fait : 232 et 347 ms de bruit avant la détonation), suite de la carte avec portes (zone 2 faite), question Steam / Roblox (`PUBLISHING.md`).
- Idées notées : visages plus marqués (texture ou modèle de tête), Noyés qui rampent après une perte de jambe, son de chute du corps.

## Étape 2 — boucle de survie

- Points : touche, élimination, bonus de tir à la tête.
- Barricades aux brèches : les Noyés les arrachent planche par planche, le joueur les répare (points).
- Portes payantes qui ouvrent de nouvelles zones (le laboratoire, le quai, le phare).
- Écran de fin de partie avec statistiques.

## Étape 3 — économie

- Armes au mur ; caisse de bord (arme aléatoire) ; remèdes (vitesse de rechargement, santé, endurance) ; amélioration d'arme.
- Troisième et quatrième armes (fusil à pompe, fusil de précision).

## Étape 4 — secrets et marée

- Quête cachée en plusieurs étapes : fréquences radio, régulateur de marée, phare.
- Marée qui change la carte toutes les N manches.

## Idées

- Noyé « sirène » qui crie et attire la horde ; Noyé « scaphandrier » blindé (tête protégée).
- Animations de personnages et vrais modèles (assets libres de droits unifiés par l'éclairage).
- Coop en ligne, plus tard seulement.
- Réglages : champ de vision, sensibilité, qualité graphique, touches.
