# Compte-rendu des étapes 1 et 2 : Godot face au jeu JavaScript

Référence : jeu JS `raphgh31/ninja-video-game`, commit `7ff2c4b`. Godot 4.7.2, rendu « Compatibilité », PC de Raph (Intel UHD Graphics, écran 60 Hz).

## 1. La sensation du ninja

- `scripts/kage.gd` est un portage ligne à ligne de `player.js` : mêmes constantes, mêmes états, même ordre de calcul, et la même collision par cases (pas `move_and_slide`).
- **Preuve chiffrée** : les mêmes appuis, pas par pas, sont rejoués dans le **vrai** `player.js` (Node, et navigateur pour le Potager) et dans Godot (sans fenêtre).
  - **Étape 1, terrain d'essai** : 18 scénarios, 3 808 pas (saut plein et coupé, course, sprint, dash au sol et en l'air, glissade, saut mural, salto avant et arrière, coup du salto, sabre, coup de pied, dérapage, sprint de 10 s, parade). Écart de position maximal : **5 × 10⁻¹² px**, **0** état différent (`tests/comparaison.md`).
  - **Étape 2, zone 1 du Potager** : 6 pilotes, dont deux qui traversent toute la zone, fossé final compris. Trajectoires identiques (écart de 5 × 10⁻¹² px, 0 état différent), **aucune mort, aucun blocage** (`tests/comparaison_parcours.md`).
- Valeurs réelles du JS, que Godot reproduit exactement : saut plein **49,32 px** (et non environ 50,6), dash **57,67 px** (et non environ 60), saut en course 61,6 px, en sprint 89,8 px, glissade 53,4 px, salto 43,4 px de haut et 0,92 s en l'air.
- **Piège trouvé** : `Vector2` et `Rect2` de Godot sont en 32 bits. Une boîte de collision en `Rect2` faisait passer y = 304 à 303,99998, et le ninja changeait de case. Correction : nombres 64 bits partout dans la logique.
- **Pas encore porté** : lianes, corde, shurikens, ennemis et dégâts reçus, pentes, plateformes mobiles, sons et poussières, pause.
- **Parade** : activée dans la salle d'essai pour qu'on puisse l'essayer (dans le JS, seulement en arène).
- **Manette** : dash L2/R2, sprint au stick à fond (0,93/0,8), « haut » franc (0,68). Valeurs reprises de `gamepad.js`, **à essayer en vrai**.

## 2. L'image

Planches côte à côte (JS à gauche, Godot à droite, ×2) et cartes des écarts (rose vif : écart visible, plus de 6/255 ; rose pâle : arrondi invisible) dans `docs/etape1/` et `docs/etape2/`.

- **Terrain d'essai** : fond, cases et ninja **identiques au pixel près**. Seuls diffèrent les éléments non portés (TATE, WARA, compteur de shurikens) et un contour semi-transparent de la barre de vie (1/255).
- **Zone 1 du Potager** (décor exporté du vrai code de peinture, à midi, sans les calques de lumière de l'étape 3) : terrain, maisons, potager, épouvantail, colline, six plans du paysage, nuages, oiseaux et fumées sont **à la même place**. Écarts visibles : **0,6 à 0,7 %** des pixels à x = 120 et 600, **4,3 %** à x = 1300.
  - Les pièces de ryō, les papillons et les animations vivantes du Potager ne sont pas portés.
  - Paysage au demi-pixel : le JS peint son paysage sur un calque à la résolution de l'écran, et les montagnes lointaines glissent au demi- ou au tiers de pixel. Godot (mode « viewport ») les arrondit au pixel de jeu. À x = 1300, les montagnes sont donc décalées d'un pixel. Godot peut faire pareil (mode d'étirement « canvas_items » avec nos propres arrondis, ou un second viewport pour le paysage) : c'est à décider.
  - Le ciel et le paysage diffèrent de 1 à 2/255 : arrondis des dégradés de la brume du jour, invisibles.
- **Pas encore là** : les calques de lumière du JS (soleil bas du matin, rais, poussières dorées, vignette, étalonnage, nuit). Le jeu JS démarre au matin ; la comparaison est faite à midi.

## 3. Fluidité sur ce PC

Mesures sur 10 à 15 s, ninja en mouvement automatique. Le JS est mesuré dans Edge en fenêtre (le Chromium de Playwright ne démarre pas en fenêtre ici).

| Scène | Godot (vsync) | JS (vsync) | Godot sans limite | JS sans limite |
|---|---|---|---|---|
| Terrain d'essai | 60 i/s, pire image 20 ms | 60 i/s, pire image 17 ms | **717 i/s** | 456 i/s |
| Zone 1 du Potager | 60 i/s, pire image **21 ms** | 59,7 i/s, pire image **83 ms** | **484 i/s** | 149 i/s |

- Les deux tiennent la fréquence de l'écran.
- Le JS a des **à-coups** quand il peint une tranche de décor pendant le jeu (83 ms, soit 5 images perdues d'un coup). Godot n'en a pas : tout est chargé d'avance.
- La marge de calcul est de 1,6 à 3 fois plus grande dans Godot. Ce n'est pas tout à fait équitable : le JS dessine en plus ses calques de lumière. Il faudra refaire la mesure quand Godot aura sa lumière (étape 3).
- Le calcul du ninja coûte environ 65 µs par pas dans Godot sans fenêtre, soit moins de 1 % d'une image.

## 4. Travailler avec Godot

**Ce qui a bien marché**
- **Le connecteur Godot (MCP)** : lancer une scène, lire sa sortie et ses erreurs, l'arrêter. Utile pour vérifier chaque scène, mais limité : pas de capture d'écran, pas d'appui de touche simulé, pas d'inspection de la scène en cours. Les captures, mesures et tests passent par mes propres scripts (`--capture`, `--mesure-fps`, `tests/`).
- **Tout se fait par scripts** relançables (`tools/*.gd` sans fenêtre) : import du ninja, construction des scènes, réglages du projet. Après chaque `npm run sprites` ou changement du décor JS, on relance et tout se met à jour.
- **Dans l'éditeur**, Raph peut ouvrir `scenes/potager_zone01.tscn` et voir chaque couche : ciel, plans, tranches, ninja, premier plan. Il peut régler les coefficients d'un plan dans l'inspecteur, et **repeindre la grille** de collision (TileMapLayer `Cases`) : le ninja suit.
- **Les 33 animations** sont dans un `SpriteFrames` visible dans l'éditeur.

**Ce qui a coûté**
- Les pièges de Godot : nombres 32 bits, `ease` déjà pris, nouvelles classes à réimporter, et Parallax2D qui s'ancre au centre de l'écran. Ce dernier ne suit pas la formule du JS : les plans sont des nœuds calculés.
- Le portage est du travail à la main. Il reste `main.js` (2 200 lignes), les ennemis, les chapitres, l'arène, le jeu à plusieurs, les menus, la police en pixels et les sons synthétisés.

## 5. Ce que Godot permettrait de plus (direction Hollow Knight)

- **Lumière 2D** : `PointLight2D` et `DirectionalLight2D`, ombres portées par les décors, cartes de normales sur les sprites, `CanvasModulate` pour le jour et la nuit. Les lanternes, la nuit et les grottes deviennent des lumières réelles, calculées par la carte graphique, au lieu de calques peints à la main.
- **Particules** (`GPUParticles2D`, `CPUParticles2D`) : poussière, étincelles, pétales, pluie, braises, en grand nombre et sans coût sur le processeur.
- **Shaders** :
  - échange de palette pour les skins, directement sur la planche d'index déjà importée ;
  - eau, vent dans les herbes, éclair blanc, flou de vitesse, distorsion d'impact ;
  - tout en pixels nets.
- **Caméra et mise en scène** : `AnimationPlayer` et `Tween` pour les cinématiques, les ralentis et les zooms du duel, les boss.
- **Son** : bus audio avec réverbération (grottes), filtres, sons positionnés.
- **Sortie** : export natif Windows, Linux, macOS, Android, iOS et Steam Deck depuis le même projet (Steam via GodotSteam), sans Electron ni Capacitor. Les modèles d'export sont à télécharger une fois.
- **Plus tard** : niveaux plus grands chargés par morceaux, navigation pour les ennemis, physique si besoin.

## 6. En résumé

- Godot reproduit le jeu **exactement**, pour le ninja et pour le décor.
- Il le fait tourner avec **plus de marge** et **sans à-coups**.
- Il ouvre la voie à la lumière, aux particules et aux shaders, qui coûtent cher à faire à la main en Canvas.
- **Le prix** : porter le reste du jeu et maintenir deux chaînes.
  - La forge des sprites et la peinture du décor restent en JS et servent d'outils d'export, ce qui marche bien, comme le montrent ces deux étapes.
  - Le code de jeu, lui, serait réécrit en GDScript.
- L'étape 3 (la lumière) dira si le gain visuel est net.
