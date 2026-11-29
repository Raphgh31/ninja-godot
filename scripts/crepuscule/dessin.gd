# Un calque peint par le Peintre (une fois), éventuellement en parallaxe : position = -caméra × (fx, fy) + origine.
class_name DessinPeint
extends Node2D

var fonction: Callable      # fonction(peintre: Peintre)
var graine := 1
var fx := 1.0
var fy := 1.0
var origine := Vector2.ZERO
var camera: CameraCam
var anime := false          # redessiné à chaque image (herbes au vent)

func _draw() -> void:
	fonction.call(Peintre.new(self, graine))

func _process(_d: float) -> void:
	# (calques en parallaxe : posés dans un CanvasLayer, donc en coordonnées d'écran)
	if camera and (fx != 1.0 or fy != 1.0):
		position = origine - camera.cam * Vector2(fx, fy)
	if anime:
		queue_redraw()
