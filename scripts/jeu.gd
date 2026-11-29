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
var temps := 0.0        # horloge du monde (level.time du JS) : nuages, oiseaux, fumées
var fx: Fx              # effets du JS (src/engine/fx.js) : poussière, étincelles, secousse, micro-arrêt

func _ready() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/kage/kage_donnees.json"))
	level = Niveau.depuis_cases(cases)
	kage = Kage.new(meta, level)
	kage.can_parry = true       # (dans le JS, seulement en arène : ici pour l'essayer)
	ninja.brancher(kage)
	camera.brancher(level, kage)
	hud.kage = kage
	hud.camera = camera
	fx = Fx.new()
	fx.name = "Fx"
	add_child(fx)
	move_child(fx, (get_node("Avant") if has_node("Avant") else ninja).get_index() + 1)
	var fond := get_node_or_null("Fond/Ville")
	if fond:
		fond.level = level
		fond.camera = camera
	_brancher_decor()
	args = OS.get_cmdline_user_args()
	if "--depart" in args:      # (essais : départ ailleurs, en px)
		kage.x = float(args[args.find("--depart") + 1])
		kage.y = sol_en(kage.x)
		camera.snap()
	if "--demo" in args or "--mesure-fps" in args:
		pilote = Pilote.new()
	if "--sans-vsync" in args:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if "--capture" in args:
		_capturer()
	if "--gif" in args:
		_enregistrer(args[args.find("--gif") + 1], int(args[args.find("--gif") + 2]))
	if "--mesure-fps" in args:
		_mesurer(float(args[args.find("--mesure-fps") + 1]))
	_afficher()

## Passe à une autre scène (le Potager le surcharge : il rend d'abord la fenêtre comme il l'a trouvée).
func changer_scene(chemin: String) -> void:
	get_tree().change_scene_to_file(chemin)

## Décor propre à une scène (le Potager le surcharge).
func _brancher_decor() -> void:
	pass

## Sol sous la colonne de x (première case pleine ou passerelle depuis le haut) : pour poser le ninja.
func sol_en(x: float) -> float:
	var tx := floori(x / 16.0)
	for ty in level.h:
		if level.solid(tx, ty) or level.ledge(tx, ty):
			return ty * 16.0
	return level.spawn.y

const SCENES := ["res://scenes/potager_zone01.tscn", "res://scenes/salle_essai.tscn"]

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match e.physical_keycode:
		KEY_H:      # (comme le JS) zones de collision et de frappe, images/s
			hud.debug = not hud.debug
		KEY_TAB:    # (essai) zone 1 du Potager ↔ salle d'essai (le crépuscule lisse, mis de côté : scenes/crepuscule.tscn)
			var i := SCENES.find(scene_file_path)
			changer_scene(SCENES[(i + 1) % SCENES.size()])
		KEY_F11:
			var plein := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if plein else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _physics_process(dt: float) -> void:
	if fx.frozen(dt):       # (micro-arrêt d'un coup : le jeu reste figé)
		return
	temps += dt
	entrees.debut_pas()
	var t_us := Time.get_ticks_usec()
	kage.update(dt, pilote.appuis(kage) if pilote else entrees)
	t_us = Time.get_ticks_usec() - t_us
	if t_us > 20000 and "--mesure-fps" in args:
		print("PAS LENT : kage.update %.1f ms (état %s, x=%.0f)" % [t_us / 1000.0, kage.state, kage.x])
	for e in kage.evenements:   # (les sons : plus tard)
		_effet(e[0], e[1])
	kage.evenements.clear()
	fx.update(dt)
	# retour à la lanterne : coupe franche plutôt qu'un long travelling (snapCamera)
	if kage.state == "respawn" and _etat_avant != "respawn":
		camera.snap()
	_etat_avant = kage.state
	camera.pas(dt)

func _process(_d: float) -> void:
	_afficher()

func _afficher() -> void:
	camera.afficher()
	camera.offset = fx.offset()     # (secousse de l'écran)
	ninja.afficher()

## Les effets d'un événement du ninja : la part « fx » de player.onEvent (src/main.js), à l'identique.
func _effet(n: String, d: Dictionary) -> void:
	var f: int = d.facing
	match n:
		"jump":
			fx.dust(d.x, d.y, 5, {"spread": 25, "up": 15})
		"land":
			if d.speed > 140:
				var k := minf(1.0, d.speed / 420.0)
				fx.dust(d.x - 3, d.y, 3 + roundi(k * 4), {"dir": -1})
				fx.dust(d.x + 3, d.y, 3 + roundi(k * 4), {"dir": 1})
				if d.speed > 400:
					fx.shake(1, 0.12)
		"dash":
			fx.dust(d.x - d.dir * 4, d.y, 7, {"dir": -d.dir, "spread": 50, "up": 12})
		"step":
			if d.get("sprint", false):
				fx.dust(d.x - f * 4, d.y, 2, {"dir": -f, "up": 10, "life": 0.3})
		"skid_dust":
			fx.dust(d.x + f * 6, d.y, 2, {"dir": f, "spread": 40, "up": 10, "life": 0.3})
		"slide_dust":
			fx.dust(d.x - f * 2, d.y, 2, {"dir": -f, "spread": 20, "up": 12, "life": 0.35})
		"wall_slide":
			fx.dust(d.x + d.side * 5, d.y - 14, 1, {"dir": -d.side, "spread": 10, "up": -10, "life": 0.35})
		"wall_jump":
			fx.dust(d.x + d.side * 5, d.y - 12, 6, {"dir": -d.side, "spread": 40, "up": 20})
		"blade_glint":
			var dx: float = d.bx - kage.x
			var dy: float = d.by - kage.y
			var f0 := kage.facing
			fx.flash(d.bx, d.by, {"size": 6, "life": 0.22, "halo": 4, "follow": func(): return Vector2(kage.x + dx * kage.facing * f0 + (kage.facing if kage.anim.frame == 2 else 0), kage.y + dy)})
		"blade_flash":
			var dx: float = d.bx - kage.x
			var dy: float = d.by - kage.y
			var f0 := kage.facing
			fx.flash(d.bx, d.by, {"size": 15, "life": 0.34, "halo": 11, "follow": func(): return Vector2(kage.x + dx * kage.facing * f0, kage.y + dy)})
			fx.sparks(d.bx, d.by, 7, {"speed": 85})
			fx.shake(2, 0.22)
		"fall_death":
			fx.shake(2, 0.25)
			fx.dust(d.x, d.y, 8, {"spread": 30, "up": 14})
		"kick":
			if not d.air:
				fx.dust(d.x - f * 2, d.y, 2, {"dir": -f, "spread": 15, "up": 6, "life": 0.25})
		"hurt":
			fx.shake(2, 0.2)
			fx.sparks(d.x, d.y - 14, 6, {"palette": "hit", "dir": signf(d.x - d.get("from_x", d.x))})
		"drown":
			fx.sparks(d.x, d.y - 4, 12, {"palette": "water", "speed": 80})
		"death":
			fx.shake(2, 0.25)
	effet_godot(n, d)

## Les effets ajoutés par Godot (étape 3d) : la zone du Potager le surcharge.
func effet_godot(_n: String, _d: Dictionary) -> void:
	pass

# ---- outils : captures et mesures ----------------------------------------------------------------

func _capturer() -> void:
	var fichier := args[args.find("--capture") + 1]
	set_physics_process(false)
	if "--pose" in args:
		kage.x = float(args[args.find("--pose") + 1])
		kage.y = sol_en(kage.x)
		camera.snap()
		camera.cam.x = Ninja.rnd(camera.cam.x)   # (caméra au pixel entier, comme capture_js.mjs)
	temps = 1.0 / 120.0
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	image_jeu().save_png(fichier)
	if "--verbeux" in args:
		for n in get_tree().root.find_children("*", "Node2D", true, false):
			if n is PlanParallaxe: print("%s : position=%s" % [n.name, n.position])
	print("capture %s : ninja à (%.1f, %.1f), caméra (%d, %d)" % [fichier, kage.x, kage.y, camera.position.x, camera.position.y])
	get_tree().quit()

## Enregistre n images (000.png…) à 24 images/s, pour une planche animée (tools/gif.mjs). Le temps du jeu avance
## exactement de 5 pas (1/24 s) par image, quelle que soit la durée de l'enregistrement : les variantes restent synchrones.
func _enregistrer(dossier: String, n: int) -> void:
	DirAccess.make_dir_recursive_absolute(dossier)
	set_physics_process(false)
	await get_tree().create_timer(0.5).timeout
	while get("cuisson_en_cours") == true:
		await get_tree().process_frame
	Engine.max_fps = 24
	for i in n:
		for s in 5:
			_physics_process(1.0 / 120.0)
		await RenderingServer.frame_post_draw
		image_jeu().save_png(dossier.path_join("%03d.png" % i))
	get_tree().quit()

func _mesurer(duree: float) -> void:
	await get_tree().create_timer(1.0).timeout    # (le premier affichage passé)
	while get("cuisson_en_cours") == true:     # (le décor cuit au chargement : on mesure le jeu, pas le chargement)
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	var images := 0
	var pire := 0.0
	var t0 := Time.get_ticks_usec()
	var avant := t0
	while Time.get_ticks_usec() - t0 < duree * 1e6:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		pire = maxf(pire, (now - avant) / 1000.0)
		if (now - avant) / 1000.0 > 50.0:
			print("A-COUP %.0f ms à t=%.2f s : ninja %s x=%.0f, caméra x=%.0f, images %d ; calcul : process %.1f ms, physique %.1f ms ; objets %d, textures %.0f Mo" % [
				(now - avant) / 1000.0, (now - t0) / 1e6, kage.state, kage.x, camera.cam.x, images,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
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
		if "--pilote-immobile" in OS.get_cmdline_user_args():
			return self
		var phase := fmod(t, 8.0)
		var d := "right" if phase < 4.0 or "--pilote-droite" in OS.get_cmdline_user_args() else "left"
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

## L'image affichée, paysage compris : la fenêtre entière (le jeu peut être dans une sous-vue, jeu_potager.gd),
## recadrée sur l'image du jeu et ramenée à 448 × 252 (au pixel de jeu, comme les captures du JS), sauf avec
## --pleine-resolution (la résolution de la fenêtre : pour voir le paysage glisser au pixel d'écran).
func image_jeu() -> Image:
	var root := get_tree().root
	var img := root.get_texture().get_image()
	var t := root.get_final_transform()
	var k := t.get_scale().x
	if root.content_scale_mode != Window.CONTENT_SCALE_MODE_CANVAS_ITEMS or k <= 1.0:      # (mode « viewport » : déjà 448 × 252)
		return img
	img = img.get_region(Rect2i(Vector2i(t.origin), Vector2i(roundi(448 * k), roundi(252 * k))))
	if not "--pleine-resolution" in args:
		img.resize(448, 252, Image.INTERPOLATE_NEAREST)
	return img
