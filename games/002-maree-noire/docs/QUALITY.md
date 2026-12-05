# MARÉE NOIRE — qualité : tests, suivi, sécurité

Ce qui garantit qu'une correction ne casse rien, que les problèmes des testeurs remontent avec ce qu'il faut pour les reproduire, et ce qui reste à décider. Mis à jour le 05/12/2026 (quinzième demande, suite).

## La chaîne à chaque changement

| Porte | Quoi | Où | Durée |
|---|---|---|---|
| 1 | Traductions : chaque texte affiché a son anglais (`tools/i18n_check.py`) | CI | secondes |
| 2 | Import sans erreur de script (scènes, ressources cassées) | local + CI | ~1 min |
| 3 | Tests de règles : 115 (`tests/core_runner.gd`) | local + CI | secondes |
| 4 | Tests de scène : 328, le vrai jeu en mode sans écran (`tests/scene_runner.gd`) | local + CI | ~3 min |
| 5 | **Pilote automatique** : le vrai joueur traverse toute la carte (`tests/bot_tour.gd`) | local + CI | ~10 s |
| 6 | Export Windows et Linux, puis démarrage de l'exécutable (test de fumée) | local (`-Action Export`) | ~2 min |
| 7 | Revue en images des jonctions avant livraison (`tools/capture_view.gd`) | local, à la main | — |

- Commande unique : `tools/MareeNoire.ps1 -Action Test` (portes 2 à 5) ; la CI GitHub (`.github/workflows/maree-noire.yml`) refait 1 à 5 à chaque envoi, avec Godot 4.7.2 **épinglé** (jamais « latest »).
- Règle de travail : pas de commit tant que la sortie ne montre pas `failed=0` partout.

### Le pilote automatique (porte 5)

Le joueur réel (sa capsule de collision, sa vitesse, les touches maintenues) suit les chemins de navigation de la cour au bourg, au café, à l'Enclos, à la Conserverie, à l'Abri du canot et retour, toutes portes ouvertes : 22 étapes, environ 670 m. À chaque arrêt où il y a quelque chose à acheter ou à utiliser, il vérifie que l'invite affichée est la bonne (le Lambig, les fusils, la vanne). Échec s'il tombe, s'il n'avance plus pendant 3 s ou s'il n'arrive pas. Il a déjà montré une chose vraie : les chemins des Noyés traversent les barricades, pas ceux du joueur (il rentre donc par la Porte du fort).

### Contre les incohérences de décor

Tests en place depuis les retours 14 et 15 : chaque porte remplit son ouverture, le mur est fermé au-dessus de la Porte du fort, rien dans le chemin de ronde, **aucun objet de décor dans une embrasure de porte** (vérifié en le faisant échouer avec l'ancienne étagère de la conserverie), les boucles et chemins dégagés dans chaque zone habillée, les dates cohérentes (le 17 novembre 1974 était un dimanche : corrigé).

## Suivi des parties (sans rien envoyer)

- **Journal de session** (`Telemetry`) : sur l'ordinateur du joueur seulement (`user://telemetry/`, 30 sessions gardées). Version et commit du build, système, carte graphique, réglages ; chaque manche (zone), chaque achat (quoi, quand, où), la mort (manche, zone, position, Noyés debout) ; par manche : temps d'image moyen, 1 % le plus lent, pire image, foule maximale. Une session qui ne s'est pas fermée (plantage, arrêt forcé) est signalée au lancement suivant.
- **Synthèse** : `python tools/telemetry_report.py [dossiers]` → où les parties finissent, achats et leur manche, images par seconde par préréglage, sessions anormales.
- **Rapport de bug** : **F8** à tout moment (ou Extras > Signaler un bug) : version, système, réglages, manche, zone, position, derniers points et événements ; copié dans le presse-papiers et enregistré dans `user://reports/`. Le modèle de ticket GitHub (`.github/ISSUE_TEMPLATE/maree-noire-bug.yml`) demande ce texte.
- **Version visible** : sous le titre du menu (« 0.15.0 (commit) ») ; l'export écrit le commit et la date dans `data/build_info.json`.
- **Moniteurs Godot** : Débogueur > Moniteurs > `maree/noyes_vivants`, `maree/manche`, `maree/points`, `maree/navigation_recalculee`, à côté des temps d'image et de la mémoire du profileur.
- Où sont les fichiers : partie lancée par `-Action Run` : `tools/.local/godot/4.7.2/editor_data/runtime-user/Godot/app_userdata/MARÉE NOIRE/` ; jeu exporté sous Windows : `%APPDATA%\Godot\app_userdata\MARÉE NOIRE\`.

## Ce qui demande votre décision

| Sujet | Proposition | Pourquoi attendre |
|---|---|---|
| Analytics en ligne (GameAnalytics, Talo, Quiver…) | Seulement pour une bêta publique, avec un écran de consentement (RGPD) et une page de confidentialité | Compte à créer, données personnelles, mentions légales |
| Rapport de plantage en ligne (Sentry a un SDK Godot) | Même chose : opt-in | Idem ; le journal local détecte déjà les sessions anormales |
| Bêta : itch.io (lien privé ou public), échange de builds entre développeurs Godot, r/godot ou r/playmygame | itch.io en lien privé d'abord, avec le rapport F8 et le ticket GitHub | Publication = action publique |
| Comparaison d'images automatique (captures de référence) | Utile, mais le brouillard, les flammes et la mer bougent : il faut des seuils et des scènes figées | Coût d'entretien à peser ; la revue des jonctions reste manuelle |
| Lint GDScript (gdtoolkit) | À ajouter si un second développeur arrive | Le typage statique et l'import attrapent déjà l'essentiel |

## Sécurité (où en est le jeu)

- **Aucun secret** dans le dépôt ni le build ; aucune connexion réseau ; Steam (plus tard) passera par sa bibliothèque officielle.
- **Sauvegarde** : données validées à la lecture (une sauvegarde corrompue est refusée, test). La chiffrer n'apporte rien hors ligne (la clé serait dans le jeu) ; si un jour il y a des classements ou des achats, **ils seront validés côté serveur**, jamais par le client (règle du studio).
- **Le dépôt est public** par choix : d'où la règle « assets redistribuables seulement » et aucun fichier de clé. Godot n'obscurcit pas le code ; le chiffrement du PCK existe mais ne protège pas d'un joueur déterminé (la clé est dans l'exécutable).

## Remarques sur les conseils reçus

Le texte collé (15e demande) est juste dans l'ensemble : tests en ligne de commande, smoke test, export en CI, version épinglée, suivi des sessions, rapports de bug, tickets. Trois nuances :
- « Flockbay » et « Godot MCP Pro » : non vérifiés ici ; le pilote automatique maison fait la même chose sur notre carte et tourne en CI sans service tiers.
- « Chiffrer les sauvegardes (AES) » et « dépôt privé » : utiles pour un jeu en ligne ou un code fermé, pas pour ce jeu solo hors ligne au dépôt volontairement public.
- GUT ou gdUnit4 : nos deux suites maison font le même travail (sortie lisible, code de retour pour la CI) ; changer d'outil n'apporterait pas de couverture en plus.
