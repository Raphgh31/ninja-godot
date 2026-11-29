# Un plan du paysage du Potager (far, mid, foot, village, near, fore), réglable dans l'inspecteur, dont la place suit
# EXACTEMENT drawStrip / planeY / drawFore de src/game/potager/backdrop.js.
# (Parallax2D essayé : il s'ancre au centre de l'écran et ajoute son décalage d'écran même avec
# ignore_camera_scroll ; ses arrondis des demi-pixels diffèrent aussi de Math.round du JS. Un Node2D calculé suffit.)
@tool
class_name PlanParallaxe
extends Node2D

const GROUND_ROW := 19
const GROUND_AT := 0.86

@export var fx := 0.5          # défilement horizontal
@export var fy := 0.5          # défilement vertical
@export var off := 0.0         # base du plan par rapport au sol
@export var base := 0.0        # ligne de base dans la bande
@export var hauteur := 0.0     # hauteur de la bande
@export var premier_plan := false   # « fore » : collé en bas de l'image (drawFore)

## Pixels d'écran par pixel de jeu (bgK du JS) : le paysage est dessiné à la résolution de la fenêtre et arrondi au
## pixel d'écran (Backdrop.q), pour glisser sans paliers. 1 : arrondi au pixel de jeu (option --paysage-jeu).
static var k := 1.0

static func q(v: float) -> float:
	return floorf(v * k + 0.5) / k      # (Math.round du JS : demi vers le haut, aussi pour les négatifs)

var camera: CameraCam
var view := Vector2(448, 252)

## Base du plan à l'écran (planeY), k = 1 pixel d'écran par pixel de jeu.
func plane_y(cam_y: float) -> float:
	var gy := GROUND_ROW * 16.0 - cam_y
	var ref := view.y * GROUND_AT
	return q(ref + off + (gy - ref) * fy) - base

func _process(_d: float) -> void:
	if camera == null:
		return
	var c := camera.cam         # (le paysage prend la caméra exacte, comme lights.backdrop du JS)
	if premier_plan:
		position = Vector2(-Ninja.rnd(Ninja.rnd(c.x) * fx), view.y - hauteur + 6)
	else:
		position = Vector2(-q(c.x * fx), plane_y(c.y))
