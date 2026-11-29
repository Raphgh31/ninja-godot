# Règle project.godot : image, rendu, physique et carte des commandes, fidèles au jeu JS.
# À relancer après toute modification de ce fichier :
#   Godot --headless --path C:\Jeux\ninja-godot --script res://tools/configurer_projet.gd
#
# Sources dans le jeu JS (C:\Jeux\ninja-video-game) :
#   - image 448×252, mise à l'échelle entière : CLAUDE.md (« Pile ») ;
#   - pas fixe de 120 Hz : src/main.js (STEP = 1 / 120) ;
#   - clavier : src/engine/input.js (KEYMAP, par position physique des touches : e.code) ;
#   - manette : src/engine/gamepad.js (disposition standard, seuils PAD).
#
# Ce que la carte des commandes ne sait pas dire (à faire dans le script du joueur) :
#   - dash au clavier = double appui rapide sur gauche ou droite (DOUBLE_TAP = 0,25 s) ;
#   - sprint à la manette = stick poussé à fond sur le côté (0,93, relâché sous 0,8) ;
#   - « haut » au stick seulement s'il est plus vertical qu'horizontal ;
#   - dans les menus, Rond (B) sert de retour (Échap) au lieu du coup de pied.
extends SceneTree

const K_GAUCHE := 4194319
const K_HAUT := 4194320
const K_DROITE := 4194321
const K_BAS := 4194322
const K_ECHAP := 4194305
const K_ENTREE := 4194309
const K_MAJ := 4194325

# Boutons de la disposition standard dans Godot (SDL) :
# A/Croix 0, B/Rond 1, X/Carré 2, Y/Triangle 3, Options/Start 6, L1 9, R1 10, croix 11 à 14.
const J_CROIX := 0
const J_ROND := 1
const J_CARRE := 2
const J_TRIANGLE := 3
const J_OPTIONS := 6
const J_L1 := 9
const J_R1 := 10
const J_HAUT := 11
const J_BAS := 12
const J_GAUCHE := 13
const J_DROITE := 14

func _init() -> void:
	var s := {
		"application/config/name": "The Ninja Adventure (Godot)",
		"application/run/main_scene": "res://scenes/potager_zone01.tscn",
		# image interne du jeu JS, fenêtre de départ ×3
		"display/window/size/viewport_width": 448,
		"display/window/size/viewport_height": 252,
		"display/window/size/window_width_override": 1344,
		"display/window/size/window_height_override": 756,
		"display/window/stretch/mode": "viewport",
		"display/window/stretch/aspect": "keep",
		"display/window/stretch/scale_mode": "integer",
		"display/window/vsync/vsync_mode": 1,
		# pixels nets
		"rendering/textures/canvas_textures/default_texture_filter": 0,
		"rendering/2d/snap/snap_2d_transforms_to_pixel": true,
		"rendering/2d/snap/snap_2d_vertices_to_pixel": true,
		# moteur « Compatibilité » partout
		"rendering/renderer/rendering_method": "gl_compatibility",
		"rendering/renderer/rendering_method.mobile": "gl_compatibility",
		# physique au pas fixe du jeu JS (src/main.js, frame()) : 120 Hz, sans interpolation,
		# au plus 0,1 s rattrapée d'un coup (12 pas), aucun lissage du rythme des pas
		"physics/common/physics_ticks_per_second": 120,
		"physics/common/max_physics_steps_per_frame": 12,
		"physics/common/physics_interpolation": false,
		"physics/common/physics_jitter_fix": 0.0,
		# affichage à la fréquence de l'écran (requestAnimationFrame) : pas de plafond, vsync
		"application/run/max_fps": 0,
		# lumières 2D (étape 3d) : jusqu'à 16 lumières sur un même objet (une tranche du décor reçoit la lanterne, les
		# ryō et les lucioles ; à 8, Godot en ignorait et la lanterne pouvait s'éteindre)
		"rendering/limits/opengl/max_lights_per_object": 16,
	}
	for k in s:
		ProjectSettings.set_setting(k, s[k])

	# on repart de zéro : seules nos actions existent
	for p in ProjectSettings.get_property_list():
		var n: String = p.name
		if n.begins_with("input/"):
			ProjectSettings.clear(n)

	action("gauche", 0.32, [touche(K_GAUCHE), touche(KEY_A), touche(KEY_Q), bouton(J_GAUCHE), axe(JOY_AXIS_LEFT_X, -1.0)])
	action("droite", 0.32, [touche(K_DROITE), touche(KEY_D), bouton(J_DROITE), axe(JOY_AXIS_LEFT_X, 1.0)])
	action("haut", 0.68, [touche(K_HAUT), touche(KEY_E), bouton(J_HAUT), axe(JOY_AXIS_LEFT_Y, -1.0)])
	action("bas", 0.5, [touche(K_BAS), touche(KEY_S), bouton(J_BAS), axe(JOY_AXIS_LEFT_Y, 1.0)])
	action("saut", 0.5, [touche(KEY_SPACE), touche(KEY_L), bouton(J_CROIX)])
	action("sabre", 0.5, [touche(KEY_X), touche(KEY_W), touche(K_ENTREE), bouton(J_CARRE)])
	action("coup_de_pied", 0.5, [touche(KEY_B), touche(KEY_N), bouton(J_ROND)])
	action("shuriken", 0.5, [touche(KEY_C), touche(KEY_V), bouton(J_TRIANGLE)])
	# gâchettes à mi-course ; au clavier, double appui (script du joueur)
	action("dash_gauche", 0.45, [axe(JOY_AXIS_TRIGGER_LEFT, 1.0)])
	action("dash_droite", 0.45, [axe(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	# Maj gauche et Maj droite ; à la manette, stick à fond (script du joueur)
	action("sprint", 0.5, [touche(K_MAJ, KEY_LOCATION_LEFT), touche(K_MAJ, KEY_LOCATION_RIGHT)])
	action("parade", 0.5, [touche(KEY_F), touche(KEY_G), bouton(J_L1), bouton(J_R1)])
	action("pause", 0.5, [touche(K_ECHAP), bouton(J_OPTIONS)])

	var err := ProjectSettings.save()
	print("project.godot enregistré" if err == OK else "ERREUR %d" % err)
	quit(err)

func action(nom: String, zone_morte: float, events: Array) -> void:
	ProjectSettings.set_setting("input/" + nom, {"deadzone": zone_morte, "events": events})

func touche(code: int, cote: int = KEY_LOCATION_UNSPECIFIED) -> InputEventKey:
	var e := InputEventKey.new()
	e.device = -1   # tous les appareils, comme l'éditeur
	e.physical_keycode = code   # position physique, comme e.code dans le jeu JS
	e.location = cote
	return e

func bouton(i: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = -1   # toutes les manettes
	e.button_index = i
	return e

func axe(a: int, sens: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.device = -1
	e.axis = a
	e.axis_value = sens
	return e
