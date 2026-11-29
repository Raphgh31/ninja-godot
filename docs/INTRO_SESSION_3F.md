Bonjour. On continue l'essai Godot de The Ninja Adventure (projet C:\Jeux\ninja-godot). Tout le contexte est dans
le CLAUDE.md du projet (règles, outils, ce qui est fait de l'étape 0 à 3e) : lis-le d'abord, en entier.

Où on en est : étapes 3a à 3e faites et poussées (dernier commit : 756bf3d). Par défaut dans le jeu : lumière
Godot variante D, relief « mélange » + décor, particules C, végétation C, brume C, rais A (ceux du JS), paysage à la
résolution de l'écran. L'eau n'est pas faite (pas d'eau dans la zone 1).

Ma façon de travailler maintenant (aussi dans CLAUDE.md) :
- Tu vérifies PEU : pas de captures ni de mesures après chaque retouche. Une seule passe en fin d'étape, limitée à
  l'essentiel (ça se lance sans erreur, une planche, une mesure d'images/s courte jour et nuit). Je vérifie le reste
  en jouant.
- Tu choisis toi-même la variante la plus cohérente de chaque planche, tu l'intègres par défaut, tu me montres les
  planches à la fin ; je te dis ce qu'il faut changer.
- Le PC est sur secteur et je laisse la fenêtre de Godot visible pendant les enregistrements.
- Commit, push et MICRO-RÉSUMÉ à la fin de l'étape, puis tu t'arrêtes.

À faire maintenant : ÉTAPE 3f — L'IMAGE ET LA SENSATION
- Halo des sources lumineuses (glow ou bloom) : vérifie ce que la version 4.7 offre avec le rendu Compatibilité ;
  sinon, un bloom maison à la résolution du jeu, sans flou visible sur les pixels.
- Étalonnage final par heure (table de couleurs ou shader plein écran), vignette très légère : à proposer, pas à
  imposer.
- Les coups (de combat.js) : micro-arrêt, éclair blanc en shader (silhouette.js), secousse seulement des coups
  lourds ; garde exactement le dosage du JS, puis propose une variante un peu plus marquée.
- Transitions : entrée dans la zone, réapparition après une mort, passage d'un intérieur (serre) à l'extérieur ;
  fondus de lumière travaillés, jamais une coupe brute (sauf là où le JS en a une voulue).
- Skins : un shader de changement de palette (kage_sheet_index.png + assets\characters\kage\skins\*.json), au moins
  Encre et un autre skin, compatible avec les normal maps.
- PLANCHE 3f : l'ensemble, A = JS contre B = Godot complet, aux quatre heures.

Ensuite viendront 3g (performance et qualité automatique, essai téléphone) et 3h (compte-rendu final
docs/COMPTE_RENDU_ETAPE3.md, avec ton avis franc : Godot ou JS).
