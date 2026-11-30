# SWITCHWORKS Rush — plan en cours et backlog

Règle : une idée sort de ce fichier dès qu'elle est intégrée (elle passe alors dans `CHANGELOG.md` et `README.md`).

## En cours

Rien. Prochaine priorité à choisir après la prochaine partie du propriétaire, idéalement sur téléphone.

## Nouvelles mécaniques proposées

- **Ferry** (chapitre 3 ?) : un bac relie deux rives ; les trains montent à bord et le joueur décide quand il part (plein = plus de points, mais les trains suivants attendent). Première commande « temporelle » au lieu d'une simple bascule.
- **Aiguillage à trois voies** : un levier à trois positions ; plus de quais pour autant de leviers, décision plus riche.
- **Feu stop manuel** : toucher un signal pour retenir un train.
- **Deux dépôts** : deux flux qui se croisent.
- **Colis multicolores** : un train à deux wagons de couleurs différentes livre deux îles.
- **Colis fragile** : ne doit pas passer deux leviers dans la même seconde.

## Rétention

- **Personnalisation** : locomotives et toits débloqués avec les étoiles (cosmétique uniquement).
- **Chapitre 3** : décor Glacier ou Canal.
- **Défi du jour** : partager son score (texte copiable), série de jours joués.

## Sensations

- « Presque ! » quand un train passe juste avant une bascule.
- Ponts-levis : animation de levée au lieu d'un changement d'état sec ; vantaux en perspective.
- Musique : remplacer la boucle provisoire (validée comme placeholder).
- Plus de détails visuels (demandé par le joueur) : écume, mouettes, reflets.
- Vidéo de démonstration à refaire avec le chapitre 2.

## Retours du test iPhone (Safari, 30/11/2026)

- Jeu fonctionnel au doigt ; le propriétaire le trouve réussi mais orienté jeune public, et met Rush en pause.
- Baisses de fluidité par moments : profiler le rendu (redessin complet de la couche acteurs à chaque image, particules) et la version Web.
- Retour au menu pendant une partie après un rechargement de page : probablement Safari qui recharge l'onglet (mémoire : paquet Web de 50 Mo) ; sauvegarder la partie en cours ou alléger le paquet.
- Vrais assets d'immersion à prévoir plus tard.

## À vérifier

- Nouvelle courbe de difficulté (tournée 5 adoucie) : à rejouer, sur téléphone de préférence.
- Rafales après un pont sur les ports 9 et 10 : peut-être trop serrées pour un humain.
- Ergonomie tactile réelle sur iPhone via Safari (taille des leviers, pouce qui masque le plateau, son qui ne démarre qu'après un premier toucher).
- Paquet Web de 10 Mo : il embarque encore les assets des anciennes tranches ; filtrer l'export Web Rush.
- Île azur très étroite à la tournée 5 (coincée entre deux voies) : retoucher le réseau si elle gêne.
