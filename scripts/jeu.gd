# Une scène de jeu (salle d'essai, zone du Potager) : relie la grille, le ninja, la caméra et l'interface,
# et fait tourner le pas fixe de 120 Hz (comme frame() puis update() de src/main.js).
# Options (après `--` sur la ligne de commande) :
#   --capture <fichier.png> [--pose x]   photographie l'image après 1 s (ninja posé à x px), puis quitte ;
#   --mesure-fps <s> [--sans-vsync]      parcours automatique, puis images/s moyennes et pire image ;
#   --demo                               parcours automatique sans fin.
extends Node2D

@onready var cases: TileMapLayer = $Cases
@onready var ninja: Ninja = $Ninja
@onready var camera: CameraCam = $Camera
@onready var entrees: Entrees = $Entrees
@onready var hud = $Interface/Hud

var level: Niveau
var kage: Kage
var args := PackedStringArray()
var pilote = null       # parcours automatique (mesures, démo)
var _etat_avant := ""

func _ready() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/kage/kage_donnees.json"))
	level = Niveau.depuis_cases(cases)
	kage = Kage.new(meta, level)
	kage.can_parry = true       # (dans le JS, seulement en arène : ici pour l'essayer)
	ninja.brancher(kage)
	camera.brancher(level, kage)
	hud.kage = kage
	hud.camera = camera
	var fond := get_node_or_null("Fond/Ville")
	if fond:
		fond.level = level
		fond.camera = camera
	args = OS.get_cmdline_user_args()
	if "--demo" in args or "--mesure-fps" in args:
		pilote = Pilote.new()
	if "--sans-vsync" in args:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if "--capture" in args:
		_capturer()
	if "--mesure-fps" in args:
		_mesurer(float(args[args.find("--mesure-fps") + 1]))
	_afficher()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_H:
		hud.debug = not hud.debug

func _physics_process(dt: float) -> void:
	entrees.debut_pas()
	kage.update(dt, pilote.appuis(kage) if pilote else entrees)
	kage.evenements.clear()     # (sons et poussière : plus tard)
	# retour à la lanterne : coupe franche plutôt qu'un long travelling (snapCamera)
	if kage.state == "respawn" and _etat_avant != "respawn":
		camera.snap()
	_etat_avant = kage.state
	camera.pas(dt)

func _process(_d: float) -> void:
	_afficher()

func _afficher() -> void:
	camera.afficher()
	ninja.afficher()

# ---- outils : captures et mesures ----------------------------------------------------------------

func _capturer() -> void:
	var fichier := args[args.find("--capture") + 1]
	set_physics_process(false)
	if "--pose" in args:
		kage.x = float(args[args.find("--pose") + 1])
		kage.y = level.spawn.y
		camera.snap()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(fichier)
	print("capture %s : ninja à (%.1f, %.1f), caméra (%d, %d)" % [fichier, kage.x, kage.y, camera.position.x, camera.position.y])
	get_tree().quit()

func _mesurer(duree: float) -> void:
	await get_tree().create_timer(1.0).timeout    # (le premier affichage passé)
	var images := 0
	var pire := 0.0
	var t0 := Time.get_ticks_usec()
	var avant := t0
	while Time.get_ticks_usec() - t0 < duree * 1e6:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		pire = maxf(pire, (now - avant) / 1000.0)
		avant = now
		images += 1
	var s := (Time.get_ticks_usec() - t0) / 1e6
	print("MESURE images/s=%.1f pire_image=%.1fms vsync=%s rendu=%s gpu=%s" % [images / s, pire,
		"non" if "--sans-vsync" in args else "oui", RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name()])
	get_tree().quit()

## Parcours automatique : court, saute, dashe, revient (pour mesurer les images/s en mouvement).
class Pilote:
	var t := 0.0
	var held := {}
	var pressed := {}
	func appuis(_k: Kage) -> Pilote:
		t += 1.0 / 120.0
		held.clear()
		pressed.clear()
		var phase := fmod(t, 8.0)
		var d := "right" if phase < 4.0 else "left"
		held[d] = true
		if fmod(t, 1.3) < 1.0 / 120.0:
			pressed["jump"] = true
		if fmod(t, 1.3) < 0.25:
			held["jump"] = true
		if fmod(t + 0.6, 2.9) < 1.0 / 120.0:
			pressed["dash_" + d] = true
		if fmod(t, 3.7) > 2.0:
			held["sprint"] = true
		return self
	func is_held(a: String) -> bool:
		return held.has(a)
	func was_pressed(a: String) -> bool:
		return pressed.has(a)
