# MARÉE NOIRE — journal du jeu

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
