# MARÉE NOIRE — règles du projet

Recherche du 05/12/2026 condensée en règles. Chaque règle dit ce qu'on fait ici et pourquoi. L'état du jeu face à ces règles est dans `AUDIT.md`. Une règle ne change qu'avec une décision écrite dans `CHANGELOG.md`.

## 1. Produit et design

- **Le plaisir d'abord, validé en jouant.** Une mécanique n'est gardée qu'après un retour de partie réelle. Les retours sont numérotés dans `CHANGELOG.md`, et le `BACKLOG.md` dit ce qui attend un test.
- **Une boucle claire** : tenir une manche → gagner des points → ouvrir, acheter, améliorer → manche plus dure. Chaque nouveauté doit nourrir cette boucle ou la quête, sinon elle attend.
- **Lisible en 3 secondes** (gate Art d'AGENTS.md) : ennemis, invites et dangers se voient dans la nuit. On mesure la luminosité des captures plutôt qu'à l'œil (`TECHNIQUES.md`).
- **Original** : conventions du genre (manches, portes payantes, boîte d'armes, quête secrète), jamais la composition, les noms ou la direction artistique d'un jeu identifiable.

## 2. Architecture du code

- **Règles à part, présentation à part.** Les règles pures (économie, manches, munitions, objectifs, succès, cosmétiques) vivent dans `scripts/core/`, sans nœud de scène, testées par `core_runner.gd`. Le monde, l'affichage et le son les appellent, jamais l'inverse.
- **Un seul propriétaire par donnée qui compte.** Les points ne changent que par `Player.earn()` et `Player.spend()`, qui vérifient et journalisent. En réseau, ce sera le serveur qui les exécute.
- **Les données entrent validées.** Tout fichier lu (`data/*.json`, sauvegardes, réglages, succès) est vérifié et borné à la lecture. Une entrée invalide est écartée avec un avertissement, jamais utilisée à moitié (`Cosmetics.parse`, `SaveGame`, `GameSettings.load_once`).
- **Pas d'accès aux fonctions privées d'une autre classe.** Une fonction en `_` appelée ailleurs doit devenir publique ou être remplacée par une API (dette actuelle : `arena._box`, voir l'audit).
- **Taille des fichiers** : au-delà de 500 lignes, on découpe par responsabilité. `game.gd` (≈ 620 lignes, une façade) reste le premier à surveiller.
- **Signaux plutôt qu'interrogation** pour ce qui arrive rarement (succès, points, étapes de quête) ; `_process` seulement pour ce qui change à chaque image.
- **Hasard de jeu avec un générateur à graine** (`rng`) ; le hasard purement visuel peut rester global. Condition pour rejouer une partie, déboguer, et synchroniser en réseau.
- **Sauvegardes versionnées** : `SaveGame.VERSION` monte à chaque changement de format, avec une migration ou un refus propre, jamais un crash.
- **Plateformes isolées** : seul `Platform` parle à Steam (succès, DLC, boutique). Le jeu tourne sans Steam.

## 3. Qualité, tests, livraison

- **Chaque changement passe les deux suites** (`tools/MareeNoire.ps1 -Action Test`), en local et sur GitHub Actions (`.github/workflows/maree-noire.yml`).
- **Un bug corrigé reçoit son test** (exemples : lecture des pages depuis un toit, achat depuis le toit, collision de la porte du phare).
- **Preuve par le vrai rendu** : captures de `-Action Capture`, jamais une maquette. Pas de promesse « zéro bug ».
- **Build reproductible** : `-Action Export` produit Windows et Linux et lance la version exportée (test de fumée). Une version ne part que si cela passe.
- **Budget de performance** : Ultra sous 8,3 ms par image (120 i/s) sur la machine de référence (RTX 4060 Laptop, 16 Noyés, sur secteur), Basse jouable à 60 i/s sur une machine modeste ; mesure par `tools/benchmark.gd` avant et après tout ajout lourd.
- **Petits commits logiques**, journal et backlog tenus à jour.

## 4. Plateformes

- **PC d'abord** : Windows et Linux (Linux = Steam Deck et Proton).
- **Manette complète** : tout le jeu se joue avec la disposition par défaut, et les invites montrent les boutons du périphérique utilisé. C'est une exigence de la vérification Steam Deck ([Valve](https://partner.steamgames.com/doc/steamdeck/compat)).
- **Écran 1280×800** : toutes les pages de menu y tiennent (testé). Le texte doit rester lisible à 30 cm : 12 px visés, 9 px au minimum selon Valve.
- **Langues** : plus de 60 % des utilisateurs de Steam ne l'utilisent pas en anglais ([source](https://presskit.gg/field-guides/steam-page-optimization-guide)). Tout texte du joueur entre dans `data/i18n/en.json` (français et anglais aujourd'hui ; d'autres langues = un fichier de plus).
- **Roblox** : un second jeu en coopération, pas un portage (`ROBLOX.md`) ; l'équilibrage commun est `data/rules_reference.json`.
- **Mobile et consoles** : pas avant un PC solide. Un FPS souris-clavier ne se porte pas tel quel sur un téléphone.

## 5. Réseau (préparation de la coopération)

Le modèle de référence (Valve Source, Gabriel Gambetta) :
- **Le serveur fait autorité** sur la simulation, les règles et les entrées ([Valve](https://developer.valvesoftware.com/wiki/Source_Multiplayer_Networking)).
- **Les clients envoient des commandes numérotées** et prédisent leur propre mouvement, puis se recalent sur le serveur ([Gambetta, partie II](https://gabrielgambetta.com/client-side-prediction-server-reconciliation.html)).
- **Les autres entités sont interpolées dans le passé** (≈ 100 ms) ([partie III](https://gabrielgambetta.com/entity-interpolation.html)).
- **Le serveur compense la latence pour les tirs instantanés** ([partie IV](https://gabrielgambetta.com/lag-compensation.html)).

Dans Godot, l'API multijoueur de haut niveau repose sur ENet (UDP). `MultiplayerSynchronizer` réplique les propriétés de l'autorité vers les autres ([doc Godot](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html)).

Pour MARÉE NOIRE : **coopération à 4 en hôte-serveur** (un joueur héberge), sans serveur dédié ni classement compétitif. La triche entre amis en coop ne justifie pas de serveur payant.

Règles dès maintenant, même en solo :
1. Toute modification de l'état de jeu passe par une fonction qu'un serveur pourrait exécuter seul : points (fait), portes, achats, manches, apparitions, dégâts aux Noyés.
2. Pas d'état de jeu caché dans l'interface ; l'interface lit l'état et écoute des signaux.
3. Le joueur n'est pas unique : tout nouveau code qui vise « le joueur » passe par `game.players`. Les Noyés choisissent leur cible par `Targeting` (fait).
4. Les entités ont un identifiant stable et un nom unique, donnés par `game.register` (fait pour les Noyés et les caisses).
5. Hasard de jeu à graine, tiré par le serveur.

## 6. Monétisation

Ce que dit la recherche :
- **Boîtes à butin payantes** : traitées comme jeu d'argent en Belgique et aux Pays-Bas. PEGI classe 16+ les jeux qui en vendent depuis juin 2026 ([Osborne Clarke](https://www.osborneclarke.com/insights/games-loot-boxes-get-16-plus-age-rating-europe-under-pegi-overhaul)). Le futur Digital Fairness Act européen les vise aussi.
- **Monnaies virtuelles achetées** : les principes du réseau européen CPC (mars 2025) demandent des prix clairs en euros, pas de pression ni de compte à rebours, et une protection des mineurs ([Linklaters](https://techinsights.linklaters.com/post/102k6t4/game-changer-eu-introduces-consumer-protection-guidance-for-in-game-virtual-curr)).
- **Microtransactions Steam** : elles exigent un serveur sécurisé qui détient une clé éditeur et finalise chaque achat (`InitTxn`, `FinalizeTxn`) ([Steamworks](https://partner.steamgames.com/doc/features/microtransactions/implementation)). Un DLC Steam, au contraire, ne demande aucun serveur : Steam dit si le joueur le possède.
- **Packs de soutien cosmétiques** : bien acceptés quand le prix est juste et que le contenu est clairement optionnel. Mal reçus s'ils sont chers, enfermés derrière une monnaie ou s'ils touchent au jeu ([GamesRadar](https://www.gamesradar.com/games/that-is-an-usd11-000-gold-texture-steam-researcher-says-supporter-packs-make-a-lot-of-free-money-because-pc-gamers-love-to-spend-on-their-favorite-games/), [PC Gamer](https://pcgamer.com/gaming-industry/its-just-cosmetics-monetisation-doesnt-quite-hold-up-anymore-especially-now-its-started-to-make-fully-priced-games-worse)).

Règles pour MARÉE NOIRE (détail : `MONETIZATION.md`) :
- Jeu payant une fois. Achats en jeu **uniquement cosmétiques**, vendus comme **DLC Steam** (« packs de soutien »).
- **Jamais** : boîtes à butin, monnaie premium, avantage de jeu payant, compte à rebours ou offre « limitée ».
- Une partie des apparences se gagne en jouant (succès), pour que les packs restent un bonus et non un mur.
- Le jeu ne prend ni ne vérifie jamais un paiement lui-même : la propriété vient de Steam (`Platform.owns_dlc`).

## 7. Accessibilité

D'après les [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/basic/) et les [Xbox Accessibility Guidelines](https://learn.microsoft.com/gaming/accessibility/guidelines), le niveau de base comprend :
- des commandes réassignables, menus compris ;
- des sous-titres pour toute parole importante ;
- de l'information qui ne passe pas par la couleur seule ;
- la possibilité de couper secousses et flou de mouvement ;
- un champ de vision réglable dans un jeu 3D ;
- une taille de texte réglable ;
- des indications visuelles pour les sons importants (Fortnite affiche ainsi les sons autour du réticule, avec leur direction : [Epic](https://www.epicgames.com/help/fortnite-battle-royale-c-202300000001636/a202300000009892)).

État dans `AUDIT.md`.

## 9. Rendu et assets (recherche du 05/12/2026, suite)

- **Godot 4.6 et 4.7** ([4.6](https://godotengine.org/releases/4.6/), [4.7](https://godotengine.org/releases/4.7/)) : réflexions en espace écran refaites (4.6), réglages du tonemapper AgX, lueur mélangée avant le tonemapper, sondes de réflexion octaédriques, IK en 3D (4.6) ; lumières rectangulaires `AreaLight3D`, sortie HDR, vernis (clearcoat) corrigé (4.7). Le jeu utilise déjà AgX, la lueur, SSR, SSAO et le brouillard volumétrique.
- **`AreaLight3D`** : ombres douces réalistes, mais dès qu'une seule est dans le champ, toutes les surfaces coûtent plus cher en Forward+ ; la doc la réserve aux cinématiques et aux machines puissantes ([doc Godot](https://docs.godotengine.org/en/4.7/classes/class_arealight3d.html)). Règle : seulement en Ultra, et après une mesure avec `tools/benchmark.gd`.
- **Sources d'assets** : Poly Haven (déjà utilisé), [ambientCG](https://docs.ambientcg.com/license) (plus de 2 000 matériaux, tout en CC0, usage commercial et redistribution permis) ; sons : Wikimedia Commons par son API (licence lue fichier par fichier). OpenGameArt refuse les robots : on ne le contourne pas, il faut un téléchargement fait par le propriétaire.
- **Météo** : une nuit sur cinq a son crachin (pluie qui respecte les toits, sol mouillé). C'est visuel seulement : les règles ne changent pas avec la météo.
- **Personnalisation** : réticule (forme, couleur) ; on garde la règle de `MONETIZATION.md` : tout ce qui touche à la lisibilité ou au confort est gratuit, jamais vendu.

## 8. Page Steam et lancement

- La **capsule** (vignette) est le visuel le plus important. La **bande-annonce** montre le jeu dès les 5 premières secondes et dure moins d'une minute. Les **captures** sont du vrai jeu, sans badge ni texte ([gamedeveloper.com](https://www.gamedeveloper.com/business/how-to-get-the-most-out-of-your-steam-page)).
- Publier la page tôt : il n'y a pas de pénalité, et le Steam Next Fest l'exige. Les listes de souhaits ne jouent pas dans l'algorithme, sauf pour l'onglet « Populaires à venir » ([Steamworks](https://partner.steamgames.com/doc/marketing/wishlist)).
