# Barre de vie fine au-dessus d'un personnage : portage de HealthBar (src/game/healthbar.js du jeu JS).
class_name BarreVie
extends RefCounted

const PER_HP := 3
const ALPHA := 0.75
const GREEN_ALPHA := 0.92
const GREEN := Color("#86d374")
const TRAIL := Color("#f2ede6")
const EMPTY := Color(27 / 255.0, 30 / 255.0, 39 / 255.0, 0.7)
const EDGE := Color(6 / 255.0, 7 / 255.0, 10 / 255.0, 0.55)
const FOLLOW := 12.0
const TRAIL_DELAY := 0.35
const TRAIL_DRAIN := 0.9

var max_hp: int
var shown := 1.0
var trail := 1.0
var last := 1.0
var since_hit := 99.0

func _init(m: int) -> void:
	max_hp = m

func update(dt: float, hp: int) -> void:
	var target := clampf(float(hp) / max_hp, 0.0, 1.0)
	since_hit += dt
	if target < last - 1e-4:
		since_hit = 0.0
	last = target
	if target > shown:
		shown = target
		trail = maxf(trail, target)
	else:
		shown += (target - shown) * minf(1.0, dt * FOLLOW)
		if shown - target < 0.002:
			shown = target
	if since_hit > TRAIL_DELAY and trail > shown:
		trail = maxf(shown, trail - TRAIL_DRAIN * dt)

func _a(c: Color, k: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * k)

## Centrée sur cx, bord haut en y (pixels de jeu).
func draw(ci: CanvasItem, cx: float, y: float) -> void:
	var w := int(Ninja.rnd(max_hp * PER_HP))
	var x := int(Ninja.rnd(cx - w / 2.0))
	var yy := int(Ninja.rnd(y))
	ci.draw_rect(Rect2(x, yy - 1, w, 1), _a(EDGE, ALPHA))
	ci.draw_rect(Rect2(x, yy + 1, w, 1), _a(EDGE, ALPHA))
	ci.draw_rect(Rect2(x - 1, yy, 1, 1), _a(EDGE, ALPHA))
	ci.draw_rect(Rect2(x + w, yy, 1, 1), _a(EDGE, ALPHA))
	ci.draw_rect(Rect2(x, yy, w, 1), _a(EMPTY, ALPHA))
	var tw := int(Ninja.rnd(trail * w))
	var gw := int(Ninja.rnd(shown * w))
	if tw > gw:
		ci.draw_rect(Rect2(x + gw, yy, tw - gw, 1), _a(TRAIL, ALPHA))
	if gw > 0:
		ci.draw_rect(Rect2(x, yy, gw, 1), _a(GREEN, GREEN_ALPHA))
