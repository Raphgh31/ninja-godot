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
- **Lumière cohérente avec la matière** (décision de Raph, étape 3b) : une lumière ne doit pas traverser la terre ni les blocs pleins comme s'ils n'existaient pas ; elle peut y entrer un peu (ombre partielle), jamais de façon « abusée ». S'applique à toutes les lumières (lanternes, lucioles, braises, soleil bas…).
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
- **Chaîne d'import** (après un changement du jeu JS) :
  1. `tools\import_kage.cmd` : KAGE → `assets/kage/` (planche Encre recolorée comme `applySkin`, contrôlée au pixel contre `kage_sheet.png` ; `kage_frames.tres` = 33 animations ; `kage_donnees.json` = ancrage, boîtes, zones de frappe, durées, `loopStart`) ;
  2. `node tools\export_cartes.mjs terrain` : cartes de `maps.js` → `assets/niveaux/<id>.json` ;
  3. `tools\construire_scenes.cmd` : cases (`cases.png`, `cases.tres`), `scenes/ninja.tscn`, `scenes/salle_essai.tscn`.
  Après l'ajout d'un script à `class_name` : `Godot --headless --path . --import` (sinon « Identifier not declared »).
- **Code du ninja** : `scripts/kage.gd` = portage fidèle de `player.js` (logique sans nœud) ; `niveau.gd` (grille, `level.js`), `energie.gd`, `animateur.gd` (`Animator`), `barre_vie.gd`, `entrees.gd` (`input.js` + `gamepad.js`), `camera_cam.gd` (`CAM` de `main.js`), `ninja.gd` (affichage), `jeu.gd` (scène de jeu, pas fixe, captures, mesures). La collision vient de la **TileMapLayer** `Cases` (`Niveau.depuis_cases`, donnée « case ») : la repeindre dans l'éditeur change le niveau.
- **Vérification de fidélité** (à relancer après toute retouche de `kage.gd`) : `node tests\mesure_js.mjs` (le vrai `player.js`), `Godot --headless --path . --script res://tests/mesure_godot.gd`, `node tests\comparer.mjs` → `tests/comparaison.md` (échec si écart > 1 px ou état différent). Scénarios : `tests/scenarios.json`.
- **Captures et images/s** : `Godot --path . --quit-after 600 -- --capture <png> --pose <x>` ; `node tools\export_potager\capture_js.mjs <url> <sortie> <x…>` (serveur `npx vite` du clone lancé) ; `tools/comparer_images.gd` (planche + écarts) ; `-- --mesure-fps 10 [--sans-vsync]` (Godot) et `tools\export_potager\mesure_fps_js.mjs` (Edge en fenêtre ; le Chromium de Playwright ne démarre qu'en mode sans fenêtre ici).
- **Potager (étape 2)** : `tools\export_potager\export.mjs <zone> <marge>` (serveur `npx vite --port 5173` du clone lancé) fait tourner le vrai code de peinture du jeu JS dans Chromium (page `export-godot/` du clone, **exclue de Git** par `.git/info/exclude`, copie de référence dans `tools/export_potager/page/`) → `assets/potager/<zone>/` (tranches `back_i`/`front_i` de World, colline, ciel, plans far…fore et leurs coefficients, nuages, fumées, caisse, carte, zones, départ) ; puis `tools\construire_scenes.cmd` → `scenes/potager_zone01.tscn` (`scripts/potager/` : `jeu_potager.gd`, `fond_potager.gd` dans l'ordre de `Backdrop.draw`, `plan.gd` = place exacte de `drawStrip`/`planeY`/`drawFore`, `ombre.gd`). Parcours de fidélité : `node tests\parcours_js.mjs`, `Godot --headless --path . --script res://tests/parcours_godot.gd`, `node tests\comparer_parcours.mjs`.
- **Lumière (étape 3a)** : `scripts/lumiere/` = portage EXACT de `daylight.js` — `cycle_jour.gd` (`DayCycle` : night, dawn, sunrise, eve, sunset, dusk ; `regler("matin"|"jour"|"soir"|"nuit")`), `lumiere.gd` (`Lights` : ciel de nuit, soleil bas, étoiles, lune, plans teintés, voiles × jour, brumes, nuit du monde, étalonnage, calque de lumière, vignette ; ryō et lanterne de sauvegarde), `panneau_test.gd` (icônes Matin/Jour/Soir/Nuit, avance ×1/×10/×60, images/s ; caché : F1 en version de développement, ou `-- --test`). Shaders `shaders/lumiere/` : `nuit_monde` (ombre percée de flaques, « source-atop » = matériau sur ce qui est le monde), `teinte_plans`, `ciel_nuit`, `etalonnage` (blend_mul = « produit »), `ecran` (« écran » : fond + lumière × (1 − fond), calque dessiné dans un SubViewport 448×252), `vignette`. Rais, lune, étoiles, poussières, brumes et sources sont EXPORTÉS du vrai code JS (`potager.json` → `lumiere`). Options : `--heure <h>`, `--sans-lumiere`, `--sans-calque`. Capture JS : `capture_js.mjs <url> <sortie> --lumiere --heure <h> <x>`. Mesures : `tools\mesurer_lumiere.ps1`.
- **Lumière dynamique (étape 3b)** : `scripts/lumiere/lumiere_godot.gd` (`--variante B|C|D`, réglages `REGLAGES`) : `CanvasModulate` (teinte du monde par heure ; un second sur le premier plan), `PointLight2D` lanternes et ryō (vacillement), `DirectionalLight2D` lune / soleil bas, `LightOccluder2D` poteaux et ninja ; masques : le ninja est sur le calque de lumière 2, éclairé mais sans recevoir d'ombre (`shadow_item_cull_mask = 1`). Halo des lanternes allumées en « écran » (`halo_godot`). Options : `--lanterne` (lanternes de sauvegarde allumées), `--lumiere-ecran` (mode `canvas_items`), `--test-ombre`. Vérifié sur ce PC : lumières ET ombres 2D marchent en Compatibilité ; MSAA 2D et HDR 2D non. Planches : `tools/planche.gd <sortie> <k> <colonnes> <zone|-> <étiquette>=<image>…`.
- **Volume (étape 3c)** : `tools/normales.gd -- kage|decor` génère SANS retouche les normal maps (convention OpenGL, vert = haut) : ninja `assets/kage/kage_n_{silhouette,zones,melange}.png` + `kage_brillance.png` (relief et brillance par partie, lus dans `kage_index.png` : `PARTIES`), décor `assets/potager/01/<tranche>_n.png` (luminosité + bords). Branchés par `scripts/lumiere/relief.gd` (CanvasTexture : couleur + relief + brillance ; `--relief <méthode>`, `--relief-decor`). Essais : `--lumiere-test dx,dy` (lumière qui suit le ninja), `--etat <anim>,<image>`. Coût mesuré : ~0,4 ms. **Retenu par Raph : « mélange » + relief du décor, par défaut** (sauf `--variante A`) ; `--relief aucun|silhouette|zones`, `--sans-relief-decor` pour comparer. Avec le relief, les lumières ont une hauteur (`HAUTEUR` 40 px, astre 0,6) et un gain (`GAIN_RELIEF` 1,5), sinon tout s'assombrit. Le générateur ira dans la forge du jeu JS (conversation principale).
- **Particules (étape 3d)** : `scripts/effets/fx.gd` (`Fx`) = portage EXACT de `src/engine/fx.js` (poussière, étincelles, débris, éclats, secousse par `Camera2D.offset`, micro-arrêt) ; `jeu.gd::_effet` = la part « fx » de `player.onEvent` (`main.js`), puis `effet_godot()`. `scripts/effets/particules.gd` (`Particules`, `--particules A|B|C|D`, **C vivant retenu par Raph, par défaut** (A = effets du JS seuls) ; `REGLAGES`) : ambiance par heure en `CPUParticles2D` converties en `GPUParticles2D` (`convert_from_particles`), retenues car plus fluides ici (`--particules-cpu` pour comparer) : poussières dorées qui scintillent, pétales 2×2 et feuilles au vent, brume basse le matin, moucherons le soir, braises des lanternes la nuit ; lucioles (certaines avec une `PointLight2D`) ; ce qui luit est sur le `CanvasLayer` « Lueurs » (calque 1, suit la caméra, non teinté par la nuit) ; ninja : brins d'herbe, réception forte, traînée du dash (images rémanentes), éclair de lumière de la lame. Les émetteurs qui suivent la vue sont amorcés (`restart`) une fois la caméra en place. GIF : `-- --gif <dossier> <n>` (5 pas de 1/120 s par image, 24 i/s) puis `node tools\gif.mjs <sortie.gif> <k> <colonnes> <zone|-> <cs> <étiquette>=<dossier>…` (sans dépendance) ; planche : `tools\planche_3d.ps1` ; mesures : `tools\mesurer_particules.ps1`.
- **Retouches de Raph après 3d** : fumée des fermes portée de `live.js` (`lumiere.gd::_dessiner_objets`, positions `lumiere.maisons` de l'export ; ferme lointaine `far` : sur la cheminée, 30 px à gauche du JS, qui la fait sortir à côté) ; la nuit, feu dans l'âtre (faible `PointLight2D` qui vacille + braises) ; lucioles plus faibles (énergie 0,55, rayon 0,32) avec ombres ; jour : poussières qui flottent sur place, pétales et feuilles par rafales espacées (entrée par la gauche, trajectoires variées : `amorti`, `courbe`) ; pièces : lumière 0,35 × rayon 0,25, éteinte une fois prise.
- **Paysage à la résolution de l'écran** (comme `.bg-layer` du JS, demande de Raph) : `jeu_potager.gd::_paysage_ecran` passe la fenêtre en `canvas_items` et met la scène dans une sous-vue 448×252 (`Habillage/ImageDuJeu/Cadre/Jeu`, pixels de jeu nets) ; restent dans la fenêtre, à sa résolution : `Fond` et les calques ≥ 2 (étalonnage, lumière « écran », vignette, interface, panneau). Plans arrondis au pixel d'écran : `PlanParallaxe.k` / `q()` (= `Backdrop.q`, bgK). Changer de scène : `changer_scene()` (la scène revient dans la fenêtre, sinon Godot ne la libère pas). Captures : `image_jeu()` (fenêtre ramenée à 448×252 ; `--pleine-resolution` pour la garder). `--paysage-jeu` : l'ancien affichage. Coût : ~+2,8 ms la nuit (mesuré sur batterie). En cours de jeu, ne jamais chercher le fond par `get_node("Fond")` (`lumiere.fond_noeud`).
- **La matière (étape 3e)** (`scripts/matiere/`, `shaders/matiere/` ; Raph laisse Claude choisir, puis revoit) : **par défaut végétation C, brume C, rais A** ;
  - végétation `--vegetation A|B|C|D` (`vegetation.gd`, `vegetation.gdshader` sur les tranches `Arriere`/`Avant` à la place de `mat_nuit`, sans effet avec la lumière de Godot) : un brin = pixels où le vert domine, racine sur du plein, moins de 15 px de haut ; couché d'un nombre ENTIER de px vers la pointe (deux vagues lentes, phase selon la position) ; écarté par le ninja ; D : le feuillage du premier plan (`feuillage.gdshader`) ondule aussi. Dans un shader, `TEXTURE` n'existe pas hors de `fragment()` : la passer en `sampler2D`.
  - brume `--brume A|B|C|D` (`brume.gd`, `brume.gdshader`) : nappes de bruit dans le `Fond`, juste devant `Mid`/`Foot`/`Village`, parallaxe du plan, couleur du bas du ciel selon l'heure, plus denses au loin et le matin, en paliers nets.
  - rais `--rais A|B|C|D` (`rais.gd`, `rais.gdshader`, calque 1 de l'habillage, masque = transparence de l'image du jeu) : visibilité de l'astre le long du chemin, tramage Bayer 4×4. Dans la zone 1, ils n'ont pas battu les rais peints du JS (soleil au-dessus des obstacles, pas de serre ni de grange) : A retenu ; à réessayer avec des ouvertures.
  - eau : la zone 1 n'en a pas (à faire avec une zone qui en a, ex. 03).
  - planches : `tools\planche_3e.ps1` → `docs/etape3e/`.
- **Mots réservés GDScript 4.7** : `trait` (et `ease` est une fonction intégrée) : ne pas les employer comme noms.
- **Piège des shaders 2D** : dans `fragment()`, `COLOR` contient DÉJÀ texture × teinte ; ne pas remultiplier par `texture(TEXTURE, UV)` (couleurs au carré, image assombrie).
- **Nombres 64 bits** : dans la logique (`kage.gd`, `niveau.gd`), jamais de `Vector2`/`Rect2` (32 bits : 304 devient 303,99998 et change de case) ; boîtes en `Array` [x, y, l, h].
- **Lancer pour jouer** : `Jouer.cmd` (ou le raccourci du Bureau « Ninja Godot (essai) ») ; version réglages : `Jouer (réglages).cmd` / raccourci « Ninja Godot (réglages) » (`-- --test` : panneau d'heure et de vitesse visible ; y ajouter zone, chapitre, mode quand ils existeront) ; Tab : zone 1 ↔ salle d'essai ; F11 : plein écran ; H : zones de collision et images/s.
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
