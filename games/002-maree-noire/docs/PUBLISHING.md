# MARÉE NOIRE — publier sur Steam ou Roblox ?

## Steam : oui, c'est le bon débouché

Le jeu est fait avec Godot, qui exporte pour Windows, Linux et macOS : c'est exactement ce que Steam distribue.

À prévoir :
- **Compte Steamworks** et frais d'inscription de 100 $ par jeu (remboursés une fois 1 000 $ de revenus atteints).
- **Page du magasin** : captures du vrai jeu, bande-annonce, description, classification du contenu (violence).
- **Export** Windows avec les modèles d'export Godot, test sur une machine qui n'a pas servi au développement.
- **Intégration Steam** (succès, sauvegardes dans le nuage) avec l'extension libre GodotSteam : facultative au début.
- **Licences** : tout est CC0 ou CC-BY crédité, donc vendable ; garder `assets/CREDITS.md` à jour et l'écran Crédits.
- **Accès anticipé** possible pour sortir tôt avec deux ou trois zones et faire évoluer le jeu avec les joueurs.

## Roblox : un autre jeu, pas un portage

Roblox n'accepte pas de jeu Godot : tout se refait dans Roblox Studio, en langage Luau, avec les outils, les modèles et les règles de Roblox.

À savoir :
- **Rien ne se réutilise directement** : ni le code, ni les scènes, ni les shaders. Seules les idées, la carte et une partie des modèles 3D (après conversion) peuvent servir.
- **Public plus jeune** et règles de contenu strictes : le sang et l'horreur sont limités, ce qui change le ton de MARÉE NOIRE.
- **Multijoueur et économie Robux** natifs : un mode zombies coopératif y a sa place, mais c'est un projet à part.

## Recommandation

Viser **Steam** pour MARÉE NOIRE tel qu'il est (tir réaliste, ambiance adulte). Si Roblox intéresse plus tard, en faire un jeu dérivé coopératif et plus léger, construit spécialement pour la plateforme.

Modèle économique et règles : `MONETIZATION.md` ; règles générales : `STANDARDS.md`.

## Succès Steam (préparés le 02/12/2026)

Le jeu a déjà ses 23 succès (`scripts/core/achievements.gd`) : ils se débloquent, se comptent et s'affichent en jeu (ticket « SUCCÈS » en haut à droite, page Extras > Succès), et sont gardés dans `user://maree_achievements.cfg`. Les identifiants sont les noms d'API Steam : il suffit de les recopier dans Steamworks.

Pour qu'ils apparaissent sur Steam (à faire quand la page Steamworks existe ; décision et frais du propriétaire) :
1. Créer l'application dans Steamworks (100 $), noter son App ID.
2. Dans Steamworks > Stats et succès, créer chaque succès ci-dessous avec le même nom d'API, le titre et la description, « caché » pour les quatre secrets ; publier les changements. Il faut deux icônes 256×256 par succès (obtenu, non obtenu).
3. Ajouter l'extension libre GodotSteam (GDExtension, licence MIT) au projet, initialiser Steam au démarrage (`Steam.steamInitEx()`), et poser `steam_appid.txt` à côté de l'exécutable pour les essais. Le jeu détecte l'extension tout seul (`Engine.has_singleton("Steam")`) et appelle `setAchievement` puis `storeStats` à chaque déblocage ; sans elle, rien ne change.
4. Tester avec le client Steam ouvert sur un compte qui possède l'App ID.

| Nom d'API | Titre | Description | Caché |
|---|---|---|---|
| `ROUND_1` | Première marée | Survivre à la première manche. | non |
| `ROUND_5` | Coefficient 50 | Atteindre la manche 5. | non |
| `ROUND_10` | Coefficient 100 | Atteindre la manche 10. | non |
| `ROUND_20` | Vive-eau d'équinoxe | Atteindre la manche 20. | non |
| `KILLS_500` | Cinq cents à la mer | 500 Noyés renvoyés à la mer. | non |
| `HEADSHOTS_100` | Œil de gendarme | 100 tirs à la tête. | non |
| `PLANKS_50` | Charpentier de marine | 50 planches clouées aux brèches. | non |
| `DOOR_QUAY` | Le Quai | Ouvrir la grille du Quai. | non |
| `POWER` | Courant rétabli | Réarmer le disjoncteur général. | non |
| `DOOR_BASIN` | Le Bassin | Ouvrir une porte étanche du Bassin de marée. | non |
| `DOOR_DIKE` | Sur la digue | Ouvrir la grille de la Digue. | non |
| `LANTERN` | Cent cinq marches | Monter jusqu'à la lanterne du phare. | non |
| `SLUICE_6` | Chasse d'eau | Noyer 6 Noyés d'une seule chasse de la vanne. | non |
| `GUARDIAN` | Le scaphandrier | Renvoyer le Gardien de la Fosse au fond. | non |
| `RHUM` | Encore un verre | Être relevé par le Rhum de l'Écluse. | non |
| `FOG` | Nuit de brume | Survivre à une nuit de brume. | non |
| `UPGRADE` | Grande marée | Réveiller une arme à l'établi de la marée. | non |
| `CHEST` | Caisse de bord | Ouvrir la caisse de bord. | non |
| `WAVE` | Lame de fond | Ramasser le flotteur de verre. | non |
| `RADIOS` | À l'écoute | Le phare a répondu. | oui |
| `VIAL` | Rendu à la mer | Une fiole tiède. | oui |
| `LENS` | Le phare appelle | La lentille de secours est montée. | oui |
| `ENDING` | Ce que le phare appelle | Tenir jusqu'au bout de la nuit. | oui |
