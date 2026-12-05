# Lot 6 — le bourg de Kerlann (plan)

Au sud du fort, au fond de l'anse. Tout est au niveau 0 (le bourg est au pied de la falaise, déplacée plus au sud). Coordonnées en mètres, x vers l'est, z vers le sud (le fort est de z = −16 à z = 16). Histoire : `STORY.md` ; raisons de jeu : `GAMEPLAY.md`.

```
 z=16  ═════ mur sud du fort ═══[Porte du fort x=−6]═══════════════
       |                 GLACIS (canon, murets)                     |
 z=30  |chemin |  maisons  | rue de la |  maisons  | venelle du  |
       |creux  |  (ouest)  |   Cale    |  (est)    | calvaire    |
 z=44  |       |== venelle ouest ==|   |== venelle est ==|       |
 z=48  |       |  maisons  |           |  maisons  |             |
 z=62  ├──portail──┬───────┴── PLACE DU CALVAIRE ──┴──────grille──┤
       | CONSERVERIE│ rideau      (calvaire)        porte  │ ENCLOS │
       | hall, cour,│                                 triomphale  │
       | cale (mer) │           Café du Port         │ chapelle,   │
 z=96  |            │                                 │ cimetière   │
       └────────────┴─────────────────────────────────┴─────────────┘
      x=−66       x=−24                              x=26        x=54
```

## Zones et accès

| Zone | Emprise | Accès (prix) | Sorties |
|---|---|---|---|
| 6. Le Bourg | glacis z 16–30, x −40–44 ; rue x −7–7, z 30–62 ; venelles z 44–48 ; chemin creux x −40–−32 ; venelle du calvaire x 34–42 ; place x −24–26, z 62–96 | Porte du fort (1 000), mur sud de la Cour, x = −6 | Cour ; Conserverie (2) ; Enclos (2) |
| 7. L'Enclos | x 26–54, z 62–104 | porte triomphale sur la place (x = 26, z = 79) ou grille au bout de la venelle (x = 37,5, z = 62), 1 250 | Bourg (2) |
| 8. La Conserverie | x −66–−24, z 62–96 | rideau sur la place (x = −24, z = 79) ou portail au bout du chemin creux (x = −35,5, z = 62), 1 250 | Bourg (2) |

| 9. L'Abri du canot | x 42–70, z 16–62 | grille à l'est du glacis (z = 23) ou de la venelle (z = 50), 1 000 | Bourg (2) |

Ouvrir une des deux entrées ouvre la zone (comme le Bassin). La Porte du fort est à x = 3 (le mur de la Cour est libre là ; le poste radio II et la lettre déchirée sont plus à l'ouest), la rue de la Cale dans son axe (x −3 à 9).

## Boucles

- **Grand anneau** : Cour → Porte du fort → rue → place → conserverie → chemin creux → glacis ; ou place → enclos → venelle → glacis.
- **Place** : on tourne autour du calvaire (socle 4 × 4 m) et des bancs.
- **Rue** : rue ↔ venelles ↔ chemin creux et venelle du calvaire, autour de chaque pâté de maisons.
- **Enclos** : autour de la chapelle et entre les rangées de cénotaphes.
- **Conserverie** : autour des deux longues tables du hall ; une porte vers la cour.

## Contenu

| Quoi | Où | Prix |
|---|---|---|
| Lambig de l'Aïeul (troisième arme) | comptoir du Café du Port, côté sud de la place | 2 000 |
| Fusil de chasse au mur | Café du Port (celui du grand-père Le Bihan) | prix du mur |
| Pistolet-mitrailleur au mur | bureau de la conserverie | prix du mur |
| Piège à vapeur | volant des autoclaves, hall de la conserverie | 1 000, 25 s |
| Caisse de bord | nouvel emplacement sur la place | — |
| Ossuaire des absents (croix de cire) | contre la chapelle, dans l'enclos | quête |
| Six croix de cire | cour, labo, quai, bassin, café, conserverie | quête |

## Apparitions (bords logiques)

- Cale de la conserverie (la mer, à l'ouest) : 2 points.
- Mur du cimetière côté grève (est) : 2 points.
- Jardins derrière les maisons, au bout du chemin creux et de la venelle (sud-ouest et sud-est de la place) : 2 points.
- Cale de l'Abri (la mer, au nord) et brèche de la lande (est) : 2 points.
- Les deux points du glacis (sous la brèche sud) ne servent plus une fois le bourg ouvert : les Noyés arrivent alors du bourg.

## Limites

Murets de granite de 1,2 m (champs) et façades sans porte ; la mer à l'ouest (cale) ; toutes doublées d'une collision « joueur » de 4 m. La falaise (Poly Haven) passe derrière le bourg, à z ≈ 118.

## Budget

- Nouvelles textures : ardoise, granite, enduit chaulé, herbe rase (≈ 8 Mo). Modèles en 512 px.
- Au plus 3 lampes avec ombres visibles en même temps ; réverbères sans ombre au-delà de « Haute ».
- Surface mesurée par `tools/map_area.gd` et vérifiée par un test (≥ 4 × 2 059 m²).
