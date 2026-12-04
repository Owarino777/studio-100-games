# MARÉE NOIRE — monétisation

Sources et raisons : `STANDARDS.md`, section 6.

## Modèle

1. **Le jeu s'achète une fois sur Steam**, avec tout le contenu jouable : zones, armes, quête, boss.
2. **Des packs de soutien cosmétiques**, vendus comme **DLC Steam** : apparences d'armes, plus tard tenues ou effets de la lanterne. Ils ne touchent jamais aux dégâts, aux munitions, aux points ni à la progression.
3. **Des apparences gagnées en jouant**, par des succès : il y en a autant que dans les packs. Payer est un bonus, jamais un raccourci.

Pourquoi des DLC plutôt que des microtransactions : un DLC Steam ne demande ni serveur ni clé secrète, et Steam fait autorité sur l'achat. Les microtransactions Steam exigent un serveur sécurisé, avec une clé éditeur, qui finalise chaque paiement. C'est un coût et une responsabilité inutiles pour un jeu solo ou en coopération.

## Interdits

- Boîtes à butin ou tirage au hasard payant : jeu d'argent en Belgique et aux Pays-Bas, classement PEGI 16 en Europe depuis juin 2026.
- Monnaie virtuelle achetée, ou prix qui ne seraient pas affichés en euros.
- Compte à rebours, offre « limitée », rappels insistants, pression sur les mineurs.
- Avantage de jeu payant, même petit : plus de dégâts, de points ou de vies.
- Un écran du jeu qui prendrait un paiement lui-même.

## En place (05/12/2026)

- `data/cosmetics.json` : 7 finitions d'armes.
  - 1 d'origine.
  - 4 gagnées par des succès : Coefficient 100, Cinq cents à la mer, Le scaphandrier, et le succès secret de la fin.
  - 2 dans le pack « Gardien de phare ».
- `Cosmetics` valide le catalogue, puis dit si une finition appartient au joueur : par le succès correspondant, ou par Steam (`Platform.owns_dlc`).
- **Vestiaire** (Extras) : on choisit sa finition ; une finition verrouillée dit comment l'obtenir, sans prix et sans bouton d'achat tant que le pack n'existe pas sur Steam.
- Seule l'arme tenue change ; les armes exposées gardent leur acier.

## À décider (propriétaire)

- Créer l'application Steamworks (100 $). Ensuite seulement : créer le DLC « Pack de soutien Gardien de phare », reporter son App ID dans `data/cosmetics.json` (`steam_dlc`) et ajouter GodotSteam.
- **Prix du pack** : viser bas, quelques euros, pour un contenu modeste ; un pack cher et purement cosmétique est mal reçu.
- Contenu des packs suivants : plus de finitions, tenues du personnage, couleur de la lanterne.

## Quand le DLC existe

1. Dans le Vestiaire, la ligne d'une finition de pack non possédée ouvre la page Steam du pack (`Platform.open_store`).
2. Tester avec un compte qui possède le DLC et un autre qui ne le possède pas ; tester aussi un remboursement : la finition portée revient à « Bronzage d'origine » au démarrage (déjà en place).
3. Page Steam du pack : captures du vrai jeu avec la finition, mention claire « cosmétique, n'affecte pas le jeu ».
