# Le fond du terrain d'essai : portage de la branche « sans décor peint » de Level.draw (src/game/level.js) —
# aplat gris-bleu, neuf silhouettes d'immeubles en parallaxe (×0,25), bande claire au pied.
# Dessiné dans l'image (CanvasLayer derrière le monde), avec la caméra arrondie.
extends Node2D

var level: Niveau
var camera: CameraCam

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	if camera == null:
		return
	var vw := 448
	var vh := 252
	var cx := Ninja.rnd(camera.cam.x)
	var cy := Ninja.rnd(camera.cam.y)
	draw_rect(Rect2(0, 0, vw, vh), Color("#8d99a8"))
	var ground := Ninja.rnd((level.h - 3) * 16 - cy)
	for i in 9:
		var m := float(vw + 80)
		var x := Ninja.rnd(fposmod(fmod(i * 97 - cx * 0.25, m) + m, m)) - 40
		var top := ground - 96 - (i % 3) * 18
		draw_rect(Rect2(x, top, 34 + (i % 4) * 9, vh + 200), Color("#7f8b9b"))
	draw_rect(Rect2(0, ground + 2, vw, vh + 200), Color("#a3adba"))
