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
