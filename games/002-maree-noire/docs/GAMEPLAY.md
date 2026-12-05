# MARÉE NOIRE — ce que les joueurs aiment, et ce qu'on en fait

Réflexion demandée au quatorzième retour du propriétaire : « plus de gameplay, une carte au moins 4 fois plus grande, plus de contenu, une vraie réflexion sur ce que les joueurs aiment ». Sources en bas de page. Les conventions du genre (survie par manches) sont reprises ; le contenu reste original (`STORY.md`).

## 1. Ce que disent les joueurs et les critiques

| Constat | D'où il vient | Ce qu'on en tire |
|---|---|---|
| Les joueurs se sentent maîtres d'une carte dès qu'ils ont **une ou deux boucles** confortables pour « faire tourner » les ennemis ; une carte sans grands cercles devient étouffante quand ils sprintent. | guides de joueurs (boucles, « rings ») | Chaque zone a au moins une boucle praticable (autour d'un obstacle central) et la carte entière forme **un grand anneau** avec des raccourcis. |
| Une bonne carte, c'est **des boucles dans un grand anneau**, des pièces centrales pour les raccourcis, et des **salles dédiées** : une pour entraîner les ennemis, une pour camper. | document de level design d'une carte zombies (étudiant, Staffordshire) | La place du bourg (calvaire au centre) et le hall de la conserverie (tables) sont des salles d'entraînement ; le café et la chapelle sont des salles où tenir. |
| Le joueur veut **contrôler où les ennemis apparaissent** et souffler au pic d'une manche. | guide de jeu à haute manche | Les apparitions restent aux bords logiques (mer, cale, mur du cimetière) ; le piège de vapeur et la vanne donnent un répit payant. |
| Le reproche principal fait à Sker Ritual : la **répétition** et des **objectifs de carte peu motivants**, même si chaque carte a son thème. | critiques Bloody Disgusting, Pure Xbox, agrégat d'avis Steam | Chaque zone apporte une **chose à faire** (un achat, un piège, un morceau d'histoire), pas seulement des mètres carrés ; une quête secondaire courte (les croix de cire) en plus de la grande. |
| La communauté réclame le **mode par manches classique**, avec carte qui s'ouvre et secrets. | Charlie Intel (réponse des développeurs à la communauté) | On reste sur ce modèle : rien de « monde ouvert », chaque porte est une décision. |

## 2. Nos piliers (rappel) et ce qui change

1. **Le tir d'abord** : inchangé.
2. **La station se mérite** : la carte passe de 5 à **8 zones** ; chaque zone coûte, chaque achat a une raison d'être là.
3. **La marée rythme tout** : inchangé ; le bourg vit au rythme de la cloche de la chapelle.
4. **Le secret** : la grande quête reste ; s'y ajoute une quête **courte et lisible** (croix de cire) pour ceux qui ne la finiront jamais.
5. **Nouveau : l'histoire se vit en jouant**. Messages radio de Brest au fil des manches, pages, noms des disparus : le joueur comprend Kerlann sans écran de texte long.

## 3. Règles de carte (vérifiées par les tests)

- Surface jouable mesurée par `tools/map_area.gd` (maillage de navigation que le joueur peut atteindre). Avant le lot 6 : **2 059 m²**. Objectif : **≥ 8 240 m²** (×4).
- Chaque zone : au moins **deux sorties** (sauf culs-de-sac voulus : lanterne du phare) ; une **boucle** autour d'un obstacle ; une lumière qui a une source visible.
- Les limites : murets de granite, façades, mer, toujours doublés d'une collision « joueur » (pas de mur invisible nu).
- Les Noyés apparaissent aux bords : la mer (cale de la conserverie), le mur du cimetière côté grève, les jardins derrière les maisons ; jamais dans une pièce.
- Temps de traversée visé : le bourg entier en moins de 40 s au sprint (la carte doit rester lisible et revenir vers le fort).

## 4. Le lot 6 : le bourg de Kerlann

Plan détaillé : `BOURG_PLAN.md`. En résumé :

| Zone | Accès | Ce qu'on y fait |
|---|---|---|
| 6. **Le Bourg** (glacis, rue de la Cale, venelles, place du calvaire) | Porte du fort, au sud de la Cour, 1 000 | Grande boucle autour du calvaire ; **Café du Port** où l'on boit le **Lambig de l'Aïeul** (porter une troisième arme) ; fusil de chasse au mur du café |
| 7. **L'Enclos** (chapelle Notre-Dame-des-Flots, cimetière des disparus, ossuaire) | Porte triomphale sur la place, ou grille de la venelle, 1 250 | Boucle entre les tombes ; la quête des **croix de cire** ; la cloche qui annonce la marée |
| 8. **La Conserverie** (hall des sardines, cour, cale) | Rideau sur la place, ou portail du chemin creux, 1 250 | Hall pour entraîner ; **piège à vapeur** des autoclaves ; la caisse de bord peut y remonter |

## 5. Contenu ajouté au gameplay

- **Lambig de l'Aïeul** : une troisième arme. C'est la capacité que les joueurs du genre citent le plus souvent comme « confort » ; elle donne une raison d'aller au bourg tôt.
- **Piège à vapeur** de la conserverie : 1 000 points, 25 s, une ligne de vapeur brûlante le long du hall.
- **Croix de cire** : six croix cachées dans la station et le bourg ; chacune portée à l'ossuaire rend son nom à un disparu (une ligne d'histoire) ; les six donnent une récompense.
- **Radio de Brest** : la brigade appelle Kerlann à certaines manches ; l'histoire avance même pour qui ne cherche pas les secrets.

## 6. Ce qu'on mesurera en jouant (questions au propriétaire)

- Le bourg donne-t-il envie d'y aller, ou reste-t-on au fort ?
- La place du calvaire est-elle une bonne boucle à haute manche ?
- La troisième arme change-t-elle la façon de jouer ?
- Les messages radio et les croix de cire font-ils comprendre l'histoire ?

## Sources

- [Guide de haute manche (boucles, contrôle des apparitions)](https://v0-cod-black-ops-zombies7.pages.dev/guides/high-rounds-strategy)
- [« I stopped dying in Black Ops 7 Zombies after learning each map's real rhythm », FinalBoss](https://finalboss.io/i-stopped-dying-in-black-ops-7-zombies)
- [Document de level design « Bunker », Staffordshire University](https://gradex.staffs.ac.uk/wp-content/uploads/2025/05/5229_Bunker-Level-Design-Document-1.docx)
- [Critique Sker Ritual, Bloody Disgusting](https://bloody-disgusting.com/video-games/3808438/sker-ritual-ruins-its-potential-with-repetition-and-bland-gameplay-review/)
- [Prise en main Sker Ritual, Pure Xbox](https://purexbox.com/features/hands-on-sker-ritual-a-zombie-filled-ceremony-that-struggles-to-satisfy)
- [Résumé des avis Steam de Sker Ritual, Vaporlens](https://vaporlens.app/app/1492070/sker_ritual)
- [Les développeurs répondent sur les cartes par manches, Charlie Intel](https://www.charlieintel.com/call-of-duty-vanguard/cod-zombies-devs-respond-to-fears-that-round-based-maps-have-been-forgotten-145414/)
- Coutume de la proëlla (croix de cire pour les disparus en mer, Ouessant), dont s'inspire librement la quête : [Material Brittany](https://materialbrittany.blogspot.com/2013/12/proella.html), [Danses macabres d'Europe (podcast)](https://podcast.ausha.co/danses-macabres-d-europe/le-rite-de-la-proella-a-ouessant-celebrer-l-absence-aux-confins-du-mond)
