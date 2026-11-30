# SWITCHWORKS Rush — plan en cours et backlog

Règle : une idée sort de ce fichier dès qu'elle est intégrée (elle passe alors dans `CHANGELOG.md` et `README.md`).

## En cours

Rien : le chapitre 2 « Le Port » est intégré (voir `README.md` et `CHANGELOG.md`). Prochaine priorité à choisir après la partie du propriétaire.

## Backlog

### Mécaniques
- **Feu stop manuel** : toucher un signal pour retenir un train. Ajoute une commande ; à essayer si le pont-levis plaît.
- **Deux dépôts** : deux flux qui se croisent (chapitre 3 ?).
- **Colis multicolores** : un train à deux wagons de couleurs différentes livre deux îles.
- **Colis fragile** : ne doit pas passer deux leviers dans la même seconde.

### Rétention
- **Défi du jour** : service continu avec une graine fixe par date, local.
- **Personnalisation** : locomotives et toits débloqués avec les étoiles (cosmétique uniquement).
- **Chapitre 3** : décor Glacier.

### Sensations
- « Presque ! » quand un train passe juste avant une bascule.
- « Parfait » après 10 livraisons d'affilée sans erreur.
- Écran de défaite qui montre l'erreur décisive.
- Musique : remplacer la boucle provisoire (validée comme placeholder).
- Plus de détails visuels (le joueur le demande) : vagues d'écume, mouettes, reflets.

- Ponts-levis : art à affiner (vantaux en perspective, animation de levée au lieu d'un changement d'état sec).
- Tutoriel contextuel au Port 1 (« le pont se lève : attendez le feu vert ») comme celui de la tournée 1.
- Vidéo de démonstration à refaire avec le chapitre 2.

### À vérifier
- Courbe de difficulté des tournées 3 à 5 (une seule partie observée, joueur distrait).
- Rafales de trains après un pont-levis sur `port-09` / `port-10` : peut-être trop serrées pour un humain.
- Test sur téléphone Android réel (adb absent du PATH sur le poste).
