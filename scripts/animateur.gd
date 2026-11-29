# Lecteur d'animation : portage d'Animator (src/engine/sprites.js du jeu JS).
# Durées par image en millisecondes, boucle partielle (loopStart) : ce que SpriteFrames ne sait pas faire.
# Le dessin est confié à un AnimatedSprite2D (kage_frames.tres), dont on règle l'image à la main.
class_name Animateur
extends RefCounted

var anims: Dictionary
var nom := ""
var frame := 0
var time := 0.0      # ms écoulées dans l'image en cours
var finished := false

func _init(animations: Dictionary) -> void:
	anims = animations

func play(n: String, restart := false) -> void:
	if not anims.has(n):
		push_error("animation inconnue : " + n)
		return
	if nom == n and not restart:
		return
	nom = n
	frame = 0
	time = 0.0
	finished = false

func anim() -> Dictionary:
	return anims[nom]

func update(dt: float) -> void:
	var a := anim()
	var durees: Array = a.durees
	time += dt * 1000.0
	while time >= durees[frame]:
		time -= durees[frame]
		if frame < durees.size() - 1:
			frame += 1
		elif a.loop:
			frame = a.loopStart
		else:
			finished = true
			time = 0.0
			break
