# MARÉE NOIRE — jeu 002

FPS de survie par manches pour PC, solo d'abord. Godot 4.7.2 stable, Forward+, GDScript typé. Conception : [docs/GDD.md](docs/GDD.md) · marché : [docs/MARKET.md](docs/MARKET.md) · plan et idées : [docs/BACKLOG.md](docs/BACKLOG.md).

**Statut (30/11/2026)** : étape 1 « ressenti du tir » jouée par le propriétaire (manche 4 atteinte, retours positifs sur le recul et les tirs à la tête). Ajouts depuis :
- menus titre, pause et mort avec un vrai « Rejouer » ;
- préréglages de qualité, plafond d'images par seconde et outil de mesure ;
- station habillée de textures et d'accessoires CC0 Poly Haven ([crédits](assets/CREDITS.md)) ;
- Noyés humains (corps et vêtements MakeHuman, animations Quaternius reciblées) en 4 tenues de 1974 (pêcheur en salopette cirée, mécanicien en bleu de chauffe, matelot en pull torsadé, homme du bourg en casquette), réactions aux coups, deux attaques, morts en ragdoll ;
- points (touches, éliminations) et grille payante vers la zone 2, **le Quai** : chalutier amarré, Noyés qui sortent de la mer par les échelles, caisses et fûts pour se couvrir ([plan des zones](docs/MAP_PLAN.md)) ;
- zone 3, **le Laboratoire** : cuves avec spécimens, cuve brisée d'où sortent les Noyés, salle des machines et disjoncteur qui rallume la station ; remèdes (Tonique du Marin, Café de Quart) qui demandent le courant ;
- **barricades** que les Noyés arrachent planche par planche et que l'on recloue ([E] maintenu) ;
- 4 armes d'époque (pistolet, fusil, fusil de chasse à plombs, pistolet-mitrailleur), deux en main ; départ au pistolet, armes au mur et **caisse de bord** (arme au hasard dans un faisceau de lumière) ;
- **établi de la marée** (arme « Grande Marée »), bonus **double prime**, caisse de bord qui coule et change de place ;
- **quête secrète longue** en 7 étapes, avec 8 pages d'indices lues avec [E] et un carnet dans le menu pause : courant, radios (énigme), Noyé marqué à tuer sur le quai, fiole à la grande marée, trois éclats de lentille, lentille montée à la lanterne du phare, vague finale (une partie escalade la tour), écran de fin ;
- vrais bras à la première personne (gants, doigts, manches de caban), armes aux arêtes chanfreinées, arme qui se replie contre les murs ;
- apparitions des Noyés seulement aux bords de la carte, cachées et à 12 m au moins ;
- HUD et menus au style d'une station de 1974 (machine à écrire, pochoir, bon de prime) ;
- retour au menu principal, carte des commandes en pause et en maintenant Tab ;
- munitions lâchées par les Noyés, plus fréquentes quand le joueur est à court ; caisse rare qui remplit tout ;
- pistolet et fusil d'époque modélisés (culasse qui recule et reste ouverte à vide, chargeur qui sort, douilles, visée sur les vrais organes de visée) ;
- changement d'arme à la molette, aux touches 1 / 2 ou par la touche rapide (A en AZERTY), liste des armes à l'écran ;
- HUD complet ; vrais coups de feu et voix ; écran Crédits ;
- consigne de départ (que faire ensuite, à quelle distance), intro de la nuit ;
- sauvegarde automatique et « Continuer », historique des nuits avec record ;
- sons réels : cloche de bord, corne de brume, diesel, radio, ressac ;
- côte autour du fort (falaises, estran, récif du phare), enceinte en granite, pont roulant, toit accessible par un escalier de service ;
- zone 4, **le Bassin de marée** : fosse sous les quais, cale, passerelle, écluse, maison de l'éclusier ; fosse inondée à la grande marée ; piège de la vanne de chasse ; remède Sel de Fosse ; deux portes étanches qui bouclent la carte ;
- zone 5, **la Digue** : chaussée et terrasse autour du phare, maison du gardien, Rhum de l'Écluse (se relever une fois) ;
- **le phare se visite** : escalier en colimaçon jusqu'à la lanterne et sa galerie ; le final de la quête s'y joue ;
- **26 succès** (page Extras > Succès), prêts pour Steam ; option **Luminosité** ;
- **Vestiaire** : finitions d'armes gagnées par des succès ou prévues en pack de soutien (cosmétique) ;
- **manette** complète, champ de vision réglable, mouvements réduits ;
- **français et anglais**, touches réassignables, taille du texte ;
- **le Gardien de la Fosse**, boss toutes les 10 manches (l'ancien scaphandrier de la station) ;
- nuits de brume toutes les 5 manches, bonus Lame de fond ;
- chalutier modélisé dans Blender, phare en granite, chemin de ronde sur l'enceinte ;
- barricades aux brèches et filet de sécurité contre les chutes ;
- **carte quatre fois plus grande** (lot 6, [plan](docs/BOURG_PLAN.md)) : le **Bourg** (glacis, rue de la Cale, place du calvaire, **Café du Port** et son Lambig de l'Aïeul pour porter **trois armes**), **l'Enclos** (chapelle, cimetière des disparus, ossuaire), **la Conserverie** (hall des sardines, **piège à vapeur**), **l'Abri du canot** ; 8 590 m² praticables contre 2 059 ;
- **quêtes « Les absents »** (six croix de cire à rendre à l'ossuaire), **« Les feux de Job »** (rallumer les feux du bourg pour un vieux patron qu'on ne voit jamais) et sa suite **« La relève »** (ramener son fils, gardien barricadé au phare), **radio de Brest** entre les manches ([histoire](docs/STORY.md), [réflexion gameplay](docs/GAMEPLAY.md)) ;
- réparation de barricade crédible : planche prise sur la pile, marteau en main, coups secs entendus depuis la brèche.

Techniques retenues (limites, performance, poids) : [docs/TECHNIQUES.md](docs/TECHNIQUES.md).

Direction artistique : [docs/ART_BIBLE.md](docs/ART_BIBLE.md) ; idées reprises du projet ZombieSeasons : [docs/INSPIRATION_ZOMBIESEASONS.md](docs/INSPIRATION_ZOMBIESEASONS.md).

## Jouer

Depuis la racine du studio (Windows) :

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File games/002-maree-noire/tools/MareeNoire.ps1 -Action Run
powershell -NoProfile -ExecutionPolicy Bypass -File games/002-maree-noire/tools/MareeNoire.ps1 -Action Test
powershell -NoProfile -ExecutionPolicy Bypass -File games/002-maree-noire/tools/MareeNoire.ps1 -Action Capture
```

Ou ouvrir le dossier dans Godot et lancer avec F5.

Réglages dans les menus : qualité (Basse à Ultra), sensibilité, limite d'images par seconde (60 par défaut, pour économiser batterie et chauffe), compteur d'images (F3).

Commandes : ZQSD / WASD (touches physiques, AZERTY ou QWERTY), Maj sprint, Espace saut, clic gauche tir, clic droit visée, R recharger, 1 / 2 armes, Échap pause.

## Ce qui existe

- **Cour de la station de Kerlann** : sol de béton mouillé avec flaques réfléchissantes, murs percés de quatre brèches, laboratoire, abris, lampes au sodium, phare dont le faisceau balaie le brouillard volumétrique, mer au nord.
- **Armes décrites en données** (`data/weapons.json`), sur les recommandations du skill `fps-shooter` :
  - cadence calée sur une horloge, juste même quand les images par seconde varient ;
  - recul selon un motif apprenable, qui revient à zéro sans fausser la visée ;
  - dispersion tirée dans un disque, qui s'élargit en tir continu et en mouvement ;
  - visée avec sensibilité ajustée au zoom ;
  - perte de dégâts avec la distance, tête ×3 au pistolet et ×2,5 au fusil.
- **Retours de tir** : flash de bouche additif, traçantes, étincelles et impacts sur les murs, éclaboussure noire et éclat sur un Noyé touché, marqueur de touche (blanc au corps, jaune à la tête, rouge à l'élimination), réticule qui suit la dispersion réelle.
- **Noyés** : poursuite par navigation, tête vulnérable, recul à l'impact, attaque annoncée par un temps d'élan (35 dégâts), chute puis disparition, râles 3D.
- **Manches de prototype** : nombre, résistance et vitesse croissants (`RoundRules`), cloche de manche. Points, portes et achats arrivent à l'étape 2.
- **HUD et menus** : numéro de manche, munitions, vignette de dégâts et de santé basse, pause, écran de mort et relance ; réticule personnalisable (forme et couleur) et indicateurs sonores (Options > Interface).
- **Crachin** les nuits de brume : gouttes arrêtées par les toits, pluie réelle étouffée à l'abri, sol qui fonce et brille sous les lampes.
- **Sons** synthétisés au démarrage : tirs, rechargement, touches, râles, pas, ressac.

## Organisation

```
data/          armes (JSON validé)
scenes/        main.tscn
scripts/core/  logique pure testable (armes, manches)
scripts/world/ station (géométrie, lumière, navigation)
scripts/player/ contrôleur, arme en main, effets
scripts/enemies/ Noyés
scripts/ui/    HUD
scripts/audio/ banque de sons procéduraux
tests/         core_runner.gd (115), scene_runner.gd (275)
tools/         MareeNoire.ps1, capture.gd, capture_view.gd, capture_weapons.gd, benchmark.gd, bake_drowned.gd,
               fetch_polyhaven.py, decimate_rocks.py et model_trawler.py (Blender), measure_models.gd, inspect_model.gd, list_anims.gd,
               map_area.gd (surface praticable), lineup_models.gd (vérifier un modèle avant de le poser)
assets/        textures et modèles CC0 + CREDITS.md
docs/          GDD, histoire (STORY), plan de carte et plan du Bassin, marché, backlog, techniques, preuves
```

## Preuves

`docs/evidence/` contient 17 captures du vrai rendu : Windows 11, Godot 4.7.2, 1600×900, RTX 4060 Laptop. On y voit le menu titre, la cour, l'approche des Noyés, un tir à la tête, le fusil, la vignette de dégâts, une mort en ragdoll, les 4 tenues les armes (hanche, rechargement, visée), le Quai, le Laboratoire (sans et avec courant), les armes au mur, la caisse de bord, une barricade attaquée, les nouvelles armes, l'établi, une arme « Grande Marée », un poste radio et le phare rouge, la pause et la carte des commandes.

Mesure de `tools/benchmark.gd` (VSync coupée, 16 Noyés à l'écran, 01/12 après la côte et l'habillage) : Basse 2,3 ms (437 i/s), Moyenne 2,5 ms, Haute 3,3 ms, Ultra 3,7 ms (269 i/s) ; 1 % des images les plus lentes sous 4,8 ms.

`docs/evidence/26-crachin.jpg` : la cour au sec, puis sous le crachin (sol mouillé sous la lampe), et vers le labo. `docs/evidence/27-interface-reticule-sons.jpg` : la page Interface et le HUD avec un réticule cyan « croix et point » et deux indicateurs sonores (corne de brume, grognement dans le dos).

`docs/evidence/28-bourg.jpg` (rue, place du calvaire, chapelle, cimetière), `29-glacis-cafe-conserverie-abri.jpg`, `30-les-absents.jpg` (une croix de cire, la page de l'ossuaire et un message radio), `31-barricade-marteau.jpg` (planche posée, marteau), `32-plan-vu-du-ciel.jpg` (le fort en haut, le bourg dessous). Mesure du 05/12 : Cour en Ultra 4,35 ms, Bourg en Ultra 2,93 ms.

`docs/evidence/40-retours-partie-17.jpg` (le bloc central de la cour avant et après le béton vieilli, son coin et son pied ; en dessous, le spectre des coups de marteau avant, avec ses notes, et après).

`docs/evidence/39-la-releve-du-phare.jpg` (quête « La relève » : la lanterne de Job sur le parapet, posée devant la porte du gardien, la porte entrouverte et le livre sur le seuil, la page du livre d'Yves, la plate qui rentre avec deux lanternes, un feu de la terrasse).

`docs/evidence/38-quete-job-le-bihan.jpg` (quête « Les feux de Job » : sa voix à l'entrée du bourg, le bidon contre la chaudière, un feu rallumé rue de la Cale, la lanterne d'Yves au calvaire, son livre dans son coin de l'Abri, sa plate qui s'éloigne vers le phare).

`docs/evidence/37-enclos-conserverie-abri.jpg` (les cénotaphes et leurs chrysanthèmes, l'autel, l'ex-voto ; la cheminée, les tabliers et la pointeuse, les affiches ; le canot, le tableau des sauvetages, les rails vers la cale). Qualité : `docs/QUALITY.md` (pilote automatique, journal de session local, rapport de bug F8).

`docs/evidence/34-bourg-habille.jpg` (la rue de la Cale, les sacs de sable et le brasero du calvaire, le Café du Port et sa terrasse, les traînées mouillées depuis les jardins), `35-mains-cuir-laine.jpg` (gants de cuir, manches de laine), `36-film-ouverture.jpg` (les quatre plans de la cinématique). Mesure du 05/12 : Bourg habillé en Ultra 3,28 ms.

`docs/evidence/17-playtest7.png` : cour avec la consigne, escalier de service, Quai et pont roulant, falaise au-dessus de l'enceinte, vue du toit vers le phare, menu titre avec Historique.

Tests :
- `CORE_TESTS passed=115 failed=0` : radio de Brest (manches et délai), six absents complets, choix de la cible des Noyés (le plus proche debout, sans hésitation, distance au sol), règles de référence (`data/rules_reference.json`), table anglaise (chargée entière, marqueurs identiques), catalogue cosmétique (données cassées écartées, valeurs bornées), consigne de départ (ordre des étapes jusqu'à la Digue, direction en mots), nuits de brume, Gardien toutes les 10 manches, tableau des temps pour tuer, cadence à 30, 60 et 144 images par seconde, rechargement, retour du recul, dispersion uniforme, sensibilité en visée, règles de manche.
- `BOT_TOUR passed=22 failed=0` : le vrai joueur traverse la carte (cour, bourg, café, Enclos, Conserverie, Abri, retour), invites vérifiées.
- `SCENE_TESTS passed=385 failed=0` : retours de partie (aucun saut par-dessus l'enceinte depuis le chemin de ronde, rambardes du chemin de ronde et de l'escalier du toit, pas de coup un tour plus bas dans l'escalier du phare ni à travers son mur, un coup deux marches plus bas, Noyé bloqué renvoyé à une entrée et noté dans le journal), quête « La relève » (plate échouée au récif, entrées des Noyés hors de la maison, voix sur la terrasse, porte barrée, lanterne prise et posée, porte qui reste barrée pendant la manche puis s'ouvre à la marée basse, vers l'extérieur et sans toucher le livre, porte solide, livre, succès, deux feux, Noyé ralenti, tour du phare toujours ouvert, affaires d'Yves, carnet, sauvegarde et reprise), route de la plate sur l'eau et hors du récif (la sonde voit un rocher connu), quête de Job (feux froids au départ, voix à l'entrée du bourg, bidon, trois feux, Noyé ralenti près d'un feu, lanterne d'Yves, livre, succès, carnet, sauvegarde, route de la plate sur l'eau), rien dans une embrasure de porte, chemins à travers les zones habillées, journal de session et rapport de bug, sons de chaque action, humeurs de la musique, volumes, film d'ouverture (retient la nuit, une touche le passe), décor du bourg (boucle du calvaire dégagée, chemins de la porte au café et aux portails), carte d'au moins 4 fois la surface d'avant, bourg (apparitions qui passent du glacis aux jardins, Porte du fort, enclos, conserverie et abri ouverts, chemins des Noyés depuis chaque entrée), Lambig (trois armes), vapeur (tue un Noyé, brûle le joueur), croix de cire (chacune posée sur une surface accessible, dépôt, noms lus, seconde chance, sauvegarde, page qui reste ouverte puis se ferme), barricade (une planche dure plus que son son, son depuis la brèche, marteau en main, planches de rechange), crachin (arrive et repart avec la brume, gouttes qui suivent la caméra, sec sous le toit du labo, cour qui se mouille puis sèche), page Interface (réticule enregistré, tient en 1280×800), indicateurs sonores (désactivés par défaut, rien pour ce qui est en vue ou loin, dans le dos oui, disparition), liste de joueurs (identifiants uniques, un second joueur plus proche devient la proie, retour au joueur debout), anglais (menus, bandeaux, invites, pages, succès, finitions, armes), touches (réassignation, échange, sauvegarde, réinitialisation, manette intacte), taille du texte, manette (toutes les actions, stick droit, invites [B]), champ de vision, mouvements réduits, pages de menu en 1280×800, registre des points, Vestiaire (finition gagnée portée, pack refusé sans achat, armes des râteliers inchangées), succès (débloqués en jouant, compteurs, sauvegarde relue, secrets masqués, ticket, page), Luminosité (exposition, sauvegarde), phare (le joueur monte les 105 marches, chemins des Noyés jusqu'au palier et à la galerie, page et lentille seulement dans la lanterne), Digue (pas d'apparitions tant qu'elle est fermée, grille, tour complet du phare par les Noyés, Rhum qui relève une fois), Gardien (résistance, prime), Bassin (pas d'apparitions tant qu'il est fermé, porte étanche, chemins des Noyés jusqu'au fond de la fosse, au toit de l'éclusier et depuis la porte d'écluse, cale et escalier, eau qui ralentit, vanne payante qui noie, Sel de Fosse, sauvegarde de la porte), nuit de brume et Lame de fond, chemin de ronde (chemin des Noyés et montée), huit pages, menus courts (titre, Options, Extras, pause), fusil acheté du sol mais pas du toit, toit accessible (chemin des Noyés et montée du joueur), chaque page contre un mur, [E] tapé pas plus rapide que maintenu, sauvegarde écrite puis relue, sauvegarde corrompue refusée, reprise (armes, points, portes, courant, quête, manche), historique, quête complète de bout en bout, apparitions cachées et lointaines depuis trois zones, repli de l'arme contre un mur, double prime, caisse qui coule et remonte en zone ouverte, établi (prix, effets, une seule fois), radios (erreur qui remet à zéro, bon ordre qui fait répondre le phare), départ au pistolet, barricade arrachée puis franchie, réparation payée et plafonnée, armes au mur (prix, remplacement de l'arme tenue, munitions à moitié prix), tir de fusil de chasse payé une seule fois, caisse de bord de bout en bout, rideau du Laboratoire (fermé, ouvert contre 1 000 points), disjoncteur, remèdes refusés sans courant puis effets réels (santé 160, rechargement plus rapide), murs du labo, chemin des Noyés depuis la cuve brisée, grille du Quai (prix affiché, fermée qui bloque, ouverte contre 750 points), bord de mer qui retient, chemin des Noyés depuis les échelles, bouton Menu principal, carte des commandes sur Tab, ramassage de munitions (et boîte laissée si le joueur est plein), Noyé qui reste debout après un tir à la tête, clics réels sur Jouer et Rejouer, Crédits, menu centré, aucun voile en jeu, préréglages de qualité, limites de carte (vérifié en échec sans barricade), chute rattrapée, navigation, tête animée et dégâts, élimination, effondrement en ragdoll d'un seul tenant puis disparition, attaque d'un Noyé, indicateur de direction des coups, invite de rechargement, tir collé au mur, pause, molette et touche rapide, liste des armes.

Les captures sont des mises en scène scriptées : les tirs y sont déclenchés par le script, pas par un joueur.

## Limites

- **Pas encore joué par un humain** : le ressenti reste à valider manette en main, ou plutôt souris en main.
- Mains : textures de cuir et de laine, mais la forme des doigts reste celle du mannequin (épaisse).
- Armes modélisées en formes simples assemblées : silhouette et mécanismes crédibles, mais pas le détail d'un modèle sculpté.
- Noyés sur une base de mannequin : tenues peintes par le shader, sans volume de tissu ; visages encore peu marqués.
- Performances mesurées seulement sur une RTX 4060 Laptop.
- Un seul joueur pour l'instant : la coopération est en préparation (liste de joueurs, identifiants), pas encore jouable.
