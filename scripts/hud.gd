# Interface : l'anneau d'énergie en haut à gauche (13, 13), toujours visible comme dans le jeu JS.
# Touche H (comme le JS) : zones de collision et de frappe, et le compteur d'images par seconde.
extends Node2D

var kage: Kage
var camera: CameraCam
var debug := false
var fps := 0.0
var barre := BarreVie.new(5)

func _physics_process(dt: float) -> void:
	if kage:
		barre.update(dt, kage.hp)

func _process(d: float) -> void:
	if d > 0.0 and d < 1.0:
		fps += (1.0 / d - fps) * 0.05     # (même lissage que perf.fps du JS)
	queue_redraw()

func _draw() -> void:
	if kage == null:
		return
	var o := Vector2(Ninja.rnd(camera.cam.x), Ninja.rnd(camera.cam.y))
	if kage.state != "death" and kage.state != "respawn":
		barre.draw(self, kage.x - o.x, kage.y - o.y - 31)
	kage.energy.draw(self, 13, 13)
	if not debug:
		return
	var b: Array = kage.box()
	draw_rect(Rect2(b[0] - o.x, b[1] - o.y, b[2], b[3]), Color(0.3, 1, 0.4, 0.8), false, 1.0)
	var f := kage.frappe()
	if f.size.x > 0:
		draw_rect(Rect2(f.position - o, f.size), Color(1, 0.3, 0.3, 0.8), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(392, 12), "%d i/s" % roundi(fps), HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	draw_string(ThemeDB.fallback_font, Vector2(30, 12), kage.state, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
