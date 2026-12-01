# Zone 4 — le Bassin de marée : plan vu de dessus

Plan écrit avant la construction (méthode : plan, puis version en blocs testée, puis habillage). Coordonnées du jeu en mètres : x vers l'est, z vers le sud ; la Cour occupe x −16..16, z −16..16.

## Ce que c'est

Le bassin à flot du fort : un ancien bassin de radoub en granite, au nord du Quai, fermé côté mer par une écluse. La station y garait son chalutier à marée basse. À marée basse, le fond est à sec (vase, algues, une épave de canot) ; à la grande marée, la mer entre par l'écluse et le noie.

## Plan

```
 z=-40  ████████████████████████████████████████████  mur de mer (le phare au-delà, à 8 m)
        █  QUAI NORD (y 0)            ┌──────┐     █
        █  ▲ apparition (mur de mer)  │MAISON│ ◄─ escalier vers le toit (y 3,2)
 z=-33  █ ...........┌────────────────┤ÉCLUS.│ ... █
        █            │ escalier ▼▼▼▼ │└──────┘     █
        █  QUAI      │                │  QUAI EST   █
        █  OUEST     │   FOSSE        │             █
        █  (y 0)     │   (y −2,2)     ╞══ porte d'écluse ══ chenal ═══ mer
 z=-28  █   ═════════╪═ passerelle ═══╡  (passage sur la porte)       ▲ apparition (chenal)
        █            │   épave        │             █
        █            │  ▲ cale        │             █
 z=-21  █ ...........└──╱╱╱───────────┘ ........... █
        █  QUAI SUD (y 0)                           █
 z=-16  ███[porte Cour]████████████[porte Quai]█████
        x=10        x=20             x=30           x=36
```

## Règles appliquées (méthode des cartes de survie)

- **Boucles** : un tour complet de la fosse par les quais (sud → est par la porte d'écluse → nord → ouest), et un huit par la passerelle centrale. On peut toujours tourner autour des Noyés sans cul-de-sac.
- **Goulots** : la passerelle (1,2 m), le passage sur la porte d'écluse (1,2 m) et la cale de halage. Ils servent à tenir une ligne, au risque d'être pris des deux côtés.
- **Hauteur** : trois niveaux. Le fond de la fosse est à −2,2 m, les quais à 0 et le toit de la maison de l'éclusier à 3,2 m, ce qui donne une vue sur toute la fosse et un seul escalier pour en descendre.
- **Repères** : le phare au nord, visible de partout, la maison de l'éclusier et sa roue de vanne, l'épave dans la fosse et la porte d'écluse.
- **Lignes de vue** : la diagonale cale → maison traverse toute la zone, et le mur de mer coupe la vue sur l'extérieur.
- **Sorties** : deux portes étanches. L'une vers le Quai (x 24), l'autre vers la Cour (x 12). Les deux réunies font une grande boucle Cour → Quai → Bassin → Cour.
- **Apparitions logiques** : le chenal d'écluse (les Noyés montent de la mer par le fond de la fosse) et le haut du mur de mer. Elles ne sont actives qu'une fois le Bassin ouvert.

## Ce qu'on y trouve

| Élément | Où | Rôle |
|---|---|---|
| Porte étanche (Quai) | mur nord du Quai, x 24 | accès, 1 250 points |
| Porte étanche (Cour) | mur nord de la Cour, x 12 | second accès, 1 250 points |
| Sel de Fosse | maison de l'éclusier | remède : santé qui revient plus tôt et plus vite, course plus rapide ; 1 500, il faut le courant |
| Vanne de chasse | roue de la maison de l'éclusier | piège : un torrent balaie la fosse pendant 8 s et noie les Noyés qui s'y trouvent ; 1 000, il faut le courant, 45 s de recharge ; dangereux pour le joueur s'il est en bas |
| La marée | la fosse | à la grande marée (toutes les 3 manches), l'eau monte dans la fosse ; le joueur y avance moitié moins vite, les Noyés non (ils sont chez eux) |

## Risques

- Navigation : rampes à 20–30° maximum (pente du contrôleur 45°) ; la fosse ne doit pas piéger un Noyé (deux accès : cale et escalier).
- Le joueur qui tombe dans la fosse doit pouvoir remonter : la cale et l'escalier sont aux deux bouts opposés.
- Performances : au plus une lampe avec ombres de plus ; l'eau de la fosse réutilise le matériau de la mer.
