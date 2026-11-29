# Énergie de KAGE : portage de src/game/energy.js du jeu JS (mêmes valeurs, même calcul).
class_name Energie
extends RefCounted

const COST := 0.68
const E := {
	"runDrain": 0.04 * COST,
	"sprintDrain": 0.16 * COST,
	"regen": 0.55,
	"walkRegen": 0.55 * 0.6,
	"regenDelay": 0.35,
	"dash": (1.0 / 3.0) * COST,
	"jump": 0.1 * COST,
	"attack": 0.12 * COST,
	"kick": 0.15 * COST,
	"parry": 0.1 * COST,
	"parryGain": 0.25,
	"hitGain": 0.06,
	"recover": 0.4,
	"tolerance": 0.15,
}
const RING_OUTER := 8
const RING_INNER := 5
const COLORS := {
	"full": Color("#9fd98b"), "exhausted": Color("#e2674e"),
	"track": Color("#1b1e27"), "edge": Color("#06070a"),
}

var value := 1.0
var exhausted := false
var idle := 0.0
var flash := 0.0
var shown := 0.0
var full_for := 1.0

func reset() -> void:
	value = 1.0
	exhausted = false
	idle = 0.0
	flash = 0.0
	shown = 0.0
	full_for = 1.0

## Dépense obligatoire (saut) : toujours acceptée.
func spend(cost: float) -> void:
	value = maxf(0.0, value - cost)
	idle = 0.0
	if value <= 0.0:
		exhausted = true

func gain(v: float) -> void:
	value = minf(1.0, value + v)
	if value >= E.recover:
		exhausted = false

## Dépense soumise à condition (dash, sabre) : refusée s'il n'y a pas assez d'énergie.
func try_spend(cost: float) -> bool:
	if exhausted or value + 1e-6 < cost * (1.0 - E.tolerance):
		flash = 0.5
		return false
	spend(cost)
	return true

func update(dt: float, running: bool, sprinting: bool, resting: bool, walking: bool) -> void:
	flash = maxf(0.0, flash - dt)
	if running:
		spend((E.sprintDrain if sprinting else E.runDrain) * dt)
	elif resting or walking:
		idle += dt
		var rate: float = E.regen if resting else E.walkRegen
		if idle >= E.regenDelay:
			value = minf(1.0, value + rate * dt)
	else:
		idle = 0.0
	if exhausted and value >= E.recover:
		exhausted = false
	full_for = full_for + dt if value >= 1.0 else 0.0
	var target := 1.0 if full_for < 0.6 else 0.0
	shown += signf(target - shown) * minf(absf(target - shown), dt * 4.0)

## L'anneau, pixel par pixel (draw de energy.js) : `ci` est un CanvasItem qui dessine.
func draw(ci: CanvasItem, cx: int, cy: int) -> void:
	var red := exhausted or (flash > 0.0 and int(floor(flash * 12.0)) % 2 == 0)
	var fill := value * TAU
	var r := RING_OUTER + 1
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var d := Vector2(x + 0.5, y + 0.5).length()
			if d > RING_OUTER + 1 or d < RING_INNER - 1:
				continue
			var col: Color
			if d > RING_OUTER or d < RING_INNER:
				col = COLORS.edge
			else:
				var a := atan2(x + 0.5, -(y + 0.5))
				if a < 0.0:
					a += TAU
				col = (COLORS.exhausted if red else COLORS.full) if a <= fill else COLORS.track
			ci.draw_rect(Rect2(cx + x, cy + y, 1, 1), col)
