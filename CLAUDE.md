# ninja-godot

Essai de **The Ninja Adventure** sous Godot 4.7 (GDScript), pour le comparer au jeu actuel en JavaScript + Canvas
et décider si l'on continue avec Godot. Répondre en français.

## Le jeu de référence (lecture seule)
- Clone : `C:\Jeux\ninja-video-game` (dépôt `raphgh31/ninja-video-game`).
- **Ne jamais le modifier** : ni commit, ni push, ni fichier suivi par Git changé. On y lit, on y copie (images, sons) ; on y lance seulement les outils qui écrivent hors du dépôt ou dans des fichiers ignorés.
- **Avant chaque étape, relire** : `CLAUDE.md` et `docs/REPRISE.md` (§ 1 à 4, § 8, § 10), puis les fichiers du sujet (`src/main.js`, `src/game/player.js`, `src/engine/input.js`, `src/engine/gamepad.js`…).
- Avant de copier depuis le clone : `git -C C:\Jeux\ninja-video-game pull` pour partir de la dernière version, et noter le commit de référence dans le micro-résumé.

## Règles de Raph
- Appliquer **exactement** ce qui est demandé ; pas d'initiative de design non demandée (la signaler plutôt).
- Quand il hésite : une **planche de comparaison** (3 ou 4 options côte à côte).
- Avant tout nouveau personnage ou ennemi : une **planche de design**.
- Captures ou GIF : **les regarder soi-même d'abord** (et zoomer), avant de les montrer.
- Rendu « **jeu indé soigné** », jamais générique ; **pixels nets** partout (aucun flou, aucune mise à l'échelle non entière).
- **Menus sobres**, sans phrase d'aide ni consigne en petit.
- **Son toujours actif** : ni bouton ni touche pour le couper.
- Le ninja **n'a pas de nom à l'écran** (« KAGE » seulement dans le code).
- **Commits et documentation en français.**

## Sprites
- Les sprites viennent de la **forge du jeu JS** (`tools/kage_forge/`, `npm run sprites` dans le clone) : on ne les retouche **jamais à la main** dans Godot. Pour un changement : modifier la forge (dans une copie hors du clone si besoin, à voir avec Raph), régénérer, **réimporter** dans `assets/` avec les scripts de `tools/`.
- Filtre « Nearest » partout (réglage du projet) ; ne pas le changer par image.

## Projet
- Godot : `C:\Users\Raphael\Desktop\Godot_v4.7.2-stable_win64.exe` ; connecteur MCP `godot` (lancer, lire la sortie, scènes).
- Réglages de `project.godot` faits par **`tools/configurer_projet.gd`** (à modifier plutôt que l'éditeur, puis relancer) :
  `Godot --headless --path C:\Jeux\ninja-godot --script res://tools/configurer_projet.gd`
  - image 448×252, fenêtre 1344×756, stretch `viewport` / `keep` / `integer` ;
  - filtre Nearest, snap 2D au pixel (transformations et sommets) ;
  - rendu `gl_compatibility` (aussi mobile) ;
  - physique 120 Hz (pas fixe du jeu JS), sans interpolation, 12 pas au plus par image (0,1 s), sans « jitter fix » ;
  - affichage **non plafonné** (`max_fps = 0`) + vsync : à la fréquence de l'écran, comme `requestAnimationFrame`.
- À faire plus tard : la « qualité automatique » du JS (`perf.slow`, `lights.quality`) allège la lumière, jamais le jeu, sous 48 images/s.
- Commandes (actions) : `gauche droite haut bas saut sabre coup_de_pied shuriken dash_gauche dash_droite sprint parade pause`, touches physiques et manette copiées de `input.js` et `gamepad.js`. **À faire dans le script du joueur** (la carte ne sait pas le dire) : dash au double appui ←← / →→ (0,25 s), sprint au stick à fond (0,93, relâché sous 0,8), « haut » au stick seulement s'il est plus vertical qu'horizontal, Rond = retour dans les menus.
- Arborescence : `assets/` (images importées), `scenes/`, `scripts/`, `tools/` (conversion depuis le jeu JS, réglages), `tests/`, `docs/` (captures et notes par étape : `docs/etape0/`…).
- Vérifier l'affichage : `Godot --path C:\Jeux\ninja-godot -- --capture <fichier.png>` (avec la scène de mire `scenes/main.tscn` tant qu'elle est la scène principale).
- Dépôt : `raphgh31/ninja-godot` (privé). `.godot/` est ignoré ; les fichiers `.import` sont gardés.

## Fin de chaque étape : MICRO-RÉSUMÉ
Dans un bloc à copier, 15 lignes au plus :
- Étape et commit (identifiant court) ;
- Fait ;
- Mesures ou comparaisons (chiffres) ;
- Écarts avec le jeu JS, problèmes, choix faits seul ;
- Questions pour la conversation principale (la session cloud qui connaît le jeu JS) ;
- Prochaine étape proposée.
Puis s'arrêter et attendre la suite.
