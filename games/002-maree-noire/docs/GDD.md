# MARÉE NOIRE — document de conception (une page)

**Genre** : FPS de survie par manches, solo d'abord (coop plus tard), PC. **Moteur** : Godot 4.7.2, Forward+.
**Public** : joueurs PC adultes habitués aux FPS (CoD, Rainbow Six) qui cherchent une boucle « encore une manche » et des secrets à percer.

## Promesse
*« Une station de recherche abandonnée sur la côte atlantique, 1974. À chaque marée, les Noyés remontent. Tenez la station, ouvrez-la pièce par pièce, et découvrez ce que les scientifiques ont réveillé. »*

## Univers (original)
- **Lieu** : la station océanographique de Kerlann, sur une presqu'île bretonne fictive. Béton mouillé, lampes au sodium, brouillard, phare, bassin de marée.
- **Ennemis — les Noyés** : anciens marins et techniciens rejetés par la mer. Lents au début, ils accélèrent avec les manches. Ils arrivent par les fenêtres et les grilles d'égout.
- **Fil rouge** : un projet de « régulateur de marée » a déréglé l'océan. La quête secrète consiste à le remettre en marche, ou à le détruire.
- **Ton** : tension et mélancolie, sans gore gratuit.

## Boucle de jeu (conventions du genre)
1. Les manches de Noyés montent en nombre, en résistance et en vitesse.
2. Chaque touche et chaque élimination rapportent des **points**.
3. Les points servent à ouvrir des **portes** (nouvelles zones), acheter des **armes au mur**, tenter la **caisse de bord** (arme aléatoire), boire des **remèdes** (améliorations permanentes jusqu'à la mort) et **améliorer** son arme.
4. **Secrets** : une quête cachée en plusieurs étapes (fréquences radio, marée, phare), des objets cachés, et un final.

## Ce qui nous distingue (à valider avec des joueurs)
- Pensé **pour le solo** : un écueil observé chez un concurrent indépendant (Sker Ritual) est le manque de joueurs en coop.
- **La marée** comme mécanique : la carte change selon la marée (zones inondées, passages ouverts), et elle rythme aussi la quête secrète.
- Une direction artistique **brume et sodium**, qui donne de l'unité à des assets simples.

## Tranche verticale (étapes)
| Étape | Contenu | Question |
|---|---|---|
| 1 | Ressenti du tir : déplacement, 2 armes (recul, dispersion, impacts, sons), Noyés qui réagissent et attaquent | Tirer est-il jouissif ? |
| 2 | Boucle : manches, points, barricades, portes | « Encore une manche » ? |
| 3 | Économie : armes au mur, caisse de bord, remèdes, amélioration | Chaque achat est-il une décision ? |
| 4 | Secret en plusieurs étapes, marée | Donne-t-il envie de fouiller et d'en parler ? |

## Chiffres de départ (étape 1)
- Noyé manche 1 : 150 PV ; la tête compte ×3 (pistolet) ou ×2,5 (fusil).
- Pistolet de service : 40 dégâts, 4 tirs/s au coup par coup, 8 balles, rechargement 1,5 s → 4 tirs au corps, 2 à la tête.
- Fusil de bord : 32 dégâts, 9 tirs/s en automatique, 30 balles, rechargement 2,2 s.
- Joueur : 100 PV, régénération après 4 s sans coup reçu ; un Noyé inflige 35 par coup (3 coups pour mourir).
