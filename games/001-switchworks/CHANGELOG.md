# SWITCHWORKS — Journal du jeu

## 2026-11-30 — SWITCHWORKS Rush : cohérence visuelle et version iPhone

- Plus aucun chevauchement : emprise des quais et îles calculée par niveau, trois ponts déplacés, feux placés du côté dégagé, conteneurs du rivage éloignés des libellés ; test géométrique sur tous les niveaux (vérifié en échec sur l'ancien placement).
- Îles de l'Archipel en ellipse ajustée à leur emprise.
- Export Web « Web Rush » pour Safari sur iPhone (`Rush.ps1 -Action ExportWeb`), titre « SWITCHWORKS Rush » ; vérifié en local, pas encore sur iPhone.
- 780 vérifications.

## 2026-11-30 — SWITCHWORKS Rush : difficulté progressive et défi du jour

- Courbe de difficulté refaite après la deuxième partie (tournée 5 adoucie) et verrouillée par un test d'indice de pression.
- Écran de défaite qui nomme l'erreur décisive ; bandeau « Parfait ! x10 ».
- Bulles d'aide contextuelles déclarées dans les niveaux (Port 1 : pont, Port 3 : trains éclair).
- Défi du jour : service continu quotidien déterministe, record par jour.
- Bouées jaunes pour ne plus les confondre avec les feux des ponts ; texte de résultat renvoyé à la ligne.
- 758 vérifications ; captures régénérées sous Windows ; backlog mis à jour avec deux mécaniques proposées (ferry, aiguillage à trois voies).

## 2026-11-30 — SWITCHWORKS Rush : première partie et chapitre 2 « Le Port »

- Corrections issues de la première partie du propriétaire : file « Suivants » qui avance vers le dépôt avec un anneau de départ, au moins 1,2 s avant le premier levier (dépôts reculés, premier train à 3,2 s), ligne d'info à la place des infobulles, « Animations réduites » expliqué, survol visible.
- Trains qui se suivent sans se traverser ; le dépôt retient un départ si sa sortie est occupée.
- Chapitre 2 « Le Port » (ouvert à 15 étoiles) : 10 tournées avec ponts-levis à cycle visible et trains éclair (1,5 × plus rapides, points doublés) ; décor de quais, conteneurs, bouées ; onglets Archipel / Le Port.
- 18 skills du catalogue exposés à Claude Code dans `.claude/skills/` ; plan et backlog dans `docs/rush/BACKLOG.md`.
- 724 vérifications ; captures régénérées sous Windows.

## 2026-11-30 — SWITCHWORKS Rush, deuxième passe

- 10 tournées en grille (5 nouvelles, dont quais jumeaux de même couleur), mode infini débloqué après la tournée 5.
- Musique procédurale en boucle, son de série et bandeau « Série x5 ! » ; réglages Sons / Musique / Mouvement réduit synchronisés.
- Les trains entrent dans les bureaux de poste ; marge latérale pour les îles du bord.
- 356 vérifications (`tests/rush_runner.gd`) ; captures et vidéo régénérées.

## 2026-11-30 — SWITCHWORKS Rush : aiguillage en temps réel

- Nouvelle boucle de jeu jouable : trains de colis colorés à router par leviers en temps réel, 5 tournées + mode infini « Service continu ».
- Direction « Archipel en effervescence » entièrement procédurale dans le moteur (lagon animé, îles, ponts, maisons postales, trains, confettis, sons synthétisés).
- Menu avec démo vivante, HUD, pause, résultats étoilés, déblocage progressif, sauvegarde versionnée atomique, options son et mouvement réduit.
- `scenes/rush.tscn` devient la scène principale ; la mire reste accessible par le feature tag `verification` (presets Android APK/AAB).
- Preset « Android Rush » et `tools/Rush.ps1` ajoutés (non exécutés dans ce conteneur).
- `tests/rush_runner.gd` : 189 vérifications ; anciennes suites inchangées et vertes. Preuves dans `docs/rush/`.

## 2026-11-17 — Refonte native UI/UX Comptoir maritime

- Brief PDF de 16 pages entièrement repris ; baseline de sept états, reproduction et contrôle A/B du bandeau sombre : infobulle du plateau corrigée à la source.
- Banc de quatre familles exécuté avant intégration, dix nouveaux modèles TSCN/GLB originaux, grain déterministe et SVG ; anciens assets préservés, aucun crédit/API payant.
- HUD éditable en Container/anchors, thème global et tokens, état de présentation centralisé ; plateau prioritaire, compteurs secondaires, résultat intégré et seule pause modale avec focus cohérent.
- Rotation, prêt, transport, réception et mouvement réduit branchés sur le modèle existant ; aucune règle, donnée, structure de sauvegarde ou fonction d'undo modifiée.
- Presets APK/Web distincts ; orientation capteur et dimensionnement DPI limités à cette scène, fenêtres réellement contrôlées et configuration AVD restaurée après recette.
- Mesures PC/émulateur/Web distinguées des appareils physiques ; cache partiel et synchronisation IndexedDB qualifiés, aucune durabilité instantanée ou validation Safari/humaine inventée.
- Captures comparables, gris natif, texte agrandi, vidéos exécutées, sources et rapports conservés ; pas de publication distante ni de push. Statut commercial TEST / HOLD.

## 2026-11-16 — Étude de composition Céramique littorale

- Lecture des deux planches et contrat de transposition : ports et niveau 6×6 prioritaires, jonctions/échelles incohérentes écartées.
- Scène isolée et neuf modèles originaux modifiables en TSCN, exports GLB relus ; toitures courbes, guichet, boîte articulée, rails et colis cohérents. Pas de découpe des références, nouveau niveau ou refonte généralisée.
- Seul point d'extension du contrôleur existant : fabrique de vue ; mêmes règles, données et suites. APK et sauvegarde d'étude séparés des références.
- Corrections vérifiées : marge des matières claires, sens des faces/normales, triangles dégénérés, enseignes non masquées, ombres sans stries et légendes du HUD agrandies.
- Dalles instanciées et décor statique regroupé après mesure : appels de dessin actifs ramenés de 520–521 à 250–251 dans les contextes testés, sans inférer un gain de FPS physique.
- Captures brutes avant/après, planche de modules, vidéos exécutées PC/Android émulateur ; recette et limites documentées. Évaluation artistique finale, Safari de cette étude et commercialisation toujours en HOLD.

## 2026-11-14 — Branche de test Web iPhone, sans extension du jeu

- Export Web Godot Compatibility sans threads/extensions/PWA depuis `108e2b04` ; modèles 4.7.2 déjà présents, presets natifs conservés.
- Adaptations Web conditionnelles : safe areas CSS, suspension/reprise explicite, persistance navigateur, audio et glyphes compatibles ; mêmes données, assets et règles.
- Vrai WASM exécuté avec toucher, réception, sauvegarde et redémarrage navigateur ; contexte Chrome de bureau distingué de Safari physique.
- Tunnel HTTPS Cloudflare temporaire protégé, explicitement autorisé par le propriétaire ; aucun GitHub/store, certificat iPhone ou pare-feu modifié.
- Campagne Safari SW01–SW05 séparée de la validation Android native maintenue ; fichiers joueurs vierges, voie iOS macOS/Xcode documentée si nécessaire.
- Accès, rotation, restauration après reload et affichage de reprise confirmés par le propriétaire sur iPhone 15 Pro ; déception artistique et démarrage lent consignés, sans durée inventée ni nouvelle refonte. Aucun joueur indépendant testé.

## 2026-11-14 — Correction ciblée P1/P2/P3 après revue critique

- Même niveau et moteur : aucun changement des données, règles, ports ou anciens runners.
- Guichet à flèche distinct de la boîte de réception ; tuiles coque/cap céramique, éclairage doux, voies et fleurs apaisées, textures existantes conservées.
- Objectif A → A / B → B, consigne unique par état et reprise explicite ; correction du minimum de label au chargement, pluriels naturels, HUD allégé et victoire sans boutons résiduels.
- Réception locale avec entrée du colis, clapet et sceau, équivalent instantané en mouvement réduit, sans retard logique ou blocage de Rejouer.
- APK V6 distinct, captures avant/après sur trois ratios Android et format compact ; vidéo native et reprise Home réellement vérifiées.
- Nouveaux contrôles d'états et de chargement précoce, QA critique et empreintes ; candidats rejetés et rapports conservés. Statut artistique humain et commercial : TEST / HOLD.

## 2026-11-14 — Stabilisation et référence de revue

- Gel du gameplay et des assets ; seconds regards artistique, UX et temporel distincts des auteurs, sans validation humaine inventée.
- Anomalies majeures/mineures documentées et kit externe léger : captures Android inchangées, vidéo réelle, grille vierge, limites et décisions humaines.
- Exclusions Git sensibles complétées et octets des preuves/entrées gelées protégés contre la conversion de fins de ligne.
- Commit local de référence sur la branche dédiée ; `main`, les anciens rapports, les prototypes et les sorties de recette sont conservés. Aucun push ni déploiement.

## 2026-11-14 — Tranche expérimentale Archipel Postal

- Scène jouable séparée de la mire, un niveau nouveau à double flux et modèle de puzzle déterministe typé.
- Rails droits/coudés à deux ports, rotation par quart de tour, sources/quais fixes, erreurs de raccord et boucle, annulation, remise à zéro et indice.
- Géométries natives réutilisables : porcelaine biseautée, rails émaillés, pavillons papier et colis A/cercle–B/triangle ; fonte Nunito Sans et notices conservées.
- HUD natif, mouvements et feedbacks réduisibles, pause/reprise, sons optionnels locaux et préparation persistée.
- Preset Android distinct et commandes de test/capture/export ; les outils, scènes et 36 contrôles bootstrap restent conservés.
- Tests automatisés séparés du gameplay et de l'interface ; captures et mesures réelles de recette, sans validation commerciale déduite.
- Recette Android principale 67/67 et complément multiformat 28/28 ; cinq formats Windows rendus, captures et vidéo authentiques conservées.
- Notices, manifeste d'assets, revue artistique avec réserves et archive source vérifiable ; aucune clé ou chaîne de signature commerciale incluse.
- Branche locale `feat/archipel-postal-vertical-slice` ; aucune publication distante.
