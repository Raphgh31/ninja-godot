# Les commandes : portage d'Input (src/engine/input.js) et de Gamepads (src/engine/gamepad.js) du jeu JS.
# Le ninja lit des actions aux noms du jeu JS (left, right, up, down, jump, attack, kick, throw, parry,
# sprint, dash_left, dash_right, escape) : is_held(a) = tenue, was_pressed(a) = appuyée depuis le pas d'avant.
# La carte des commandes de Godot (project.godot) donne les touches et les boutons ; ce qu'elle ne sait pas
# dire est ici : dash au double appui du clavier, sprint au stick à fond, « haut » franc au stick.
class_name Entrees
extends Node

const DOUBLE_TAP := 0.25   # s (input.js)
# seuils de gamepad.js (PAD)
const PAD_DEAD := 0.32
const PAD_DOWN := 0.5
const PAD_UP := 0.68
const PAD_SPRINT := 0.93
const PAD_SPRINT_BACK := 0.8

# action du jeu JS → action de Godot
const ACTIONS := {
	"left": "gauche", "right": "droite", "down": "bas", "jump": "saut", "attack": "sabre",
	"kick": "coup_de_pied", "throw": "shuriken", "parry": "parade", "escape": "pause",
}

var held := {}
var pressed := {}
var _tap := {"left": -1.0, "right": -1.0}
var _dash_clavier := {}      # dash au double appui, en attente du prochain pas
var _sprint_pad := false

func _input(e: InputEvent) -> void:
	# double appui rapide (clavier seulement, comme press() d'input.js ; le stick passe par setHeld, sans dash)
	if e is InputEventKey and e.pressed and not e.echo:
		for a in ["left", "right"]:
			if e.is_action(ACTIONS[a]):
				var now := Time.get_ticks_usec() / 1e6
				if now - _tap[a] < DOUBLE_TAP:
					_dash_clavier["dash_" + a] = true
					_tap[a] = -1.0      # un triple appui ne relance pas un 2e dash
				else:
					_tap[a] = now

## À appeler au début de chaque pas de physique (comme pads.poll() puis les événements clavier du JS).
func debut_pas() -> void:
	var avant := held.duplicate()
	pressed.clear()
	var pad := _manette()
	var ax := 0.0
	var ay := 0.0
	if pad >= 0:
		ax = Input.get_joy_axis(pad, JOY_AXIS_LEFT_X)
		ay = Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y)
	for a in ACTIONS:
		held[a] = Input.is_action_pressed(ACTIONS[a])
		if Input.is_action_just_pressed(ACTIONS[a]):
			pressed[a] = true
	# haut : touches et croix ; au stick, franc (plus vertical qu'horizontal) — gamepad.js
	var up := Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_E)
	if pad >= 0:
		up = up or Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_UP) or (ay < -PAD_UP and absf(ay) > absf(ax))
	held["up"] = up
	# sprint : Maj, ou le stick poussé presque à fond sur le côté (avec retour sous 0,8)
	var side := Vector2(ax, ay).length() if absf(ax) > absf(ay) else 0.0
	if not _sprint_pad and side >= PAD_SPRINT:
		_sprint_pad = true
	elif _sprint_pad and side < PAD_SPRINT_BACK:
		_sprint_pad = false
	held["sprint"] = Input.is_action_pressed("sprint") or _sprint_pad
	# un appui = une action qui devient tenue (setHeld) ou un appui clavier vu entre deux pas
	for a in held:
		if held[a] and not avant.get(a, false):
			pressed[a] = true
	# dash : gâchettes à mi-course (R2 droite, L2 gauche), ou double appui au clavier
	if Input.is_action_just_pressed("dash_droite") or _dash_clavier.has("dash_right"):
		pressed["dash_right"] = true
	if Input.is_action_just_pressed("dash_gauche") or _dash_clavier.has("dash_left"):
		pressed["dash_left"] = true
	_dash_clavier.clear()

func _manette() -> int:
	var l := Input.get_connected_joypads()
	return l[0] if l.size() > 0 else -1

func is_held(a: String) -> bool:
	return held.get(a, false)

func was_pressed(a: String) -> bool:
	return pressed.get(a, false)
