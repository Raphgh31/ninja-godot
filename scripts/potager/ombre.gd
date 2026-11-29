# L'ombre douce sous les pieds du ninja quand il est au sol (main.js, draw : ellipse 9 × 1,8, #0c0e22, 22 %).
extends Node2D

var kage: Kage
var nuit := 0.0          # (main.js : 0,22 × (1 − 0,5 × nuit))

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	if kage == null or not kage.on_ground:
		return
	var c := Vector2(Ninja.rnd(kage.x), Ninja.rnd(kage.y)) - global_position
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * 9.0, sin(a) * 1.8))
	draw_colored_polygon(pts, Color("#0c0e22", 0.22 * (1.0 - 0.5 * nuit)))
