# Portage EXACT de src/engine/fx.js : particules en pixel art (poussière, étincelles, débris), éclats de lumière,
# secousse de l'écran et micro-arrêt (« hit-stop »). C'est la référence « A » de la planche 3d.
# Dessiné dans le monde (après le décor avant : dans le JS, fx.draw vient après le premier plan ; ici il passe
# dessous, sans différence visible sur le sol) ; positions arrondies au pixel comme fillRect(Math.round(…)).
class_name Fx
extends Node2D

const COLORS := {
	"dust": ["#d9d2c2", "#c4bba6", "#ece6d8"],
	"spark": ["#fff6d8", "#f4e7b8", "#f0c25a"],
	"hit": ["#f2ede6", "#e6e0d4"],
	"straw": ["#e2d29d", "#c2ae78", "#8c7f57", "#e4d9b2"],
	"feather": ["#0a0b11", "#171b26", "#262c3c", "#33405a"],
	"dirt": ["#4a3322", "#6b4a2e", "#8a6844", "#3a281a"],
	"paper": ["#efe6cf", "#ddd0ad", "#b8322a"],
	"fire": ["#fff3c4", "#f6c453", "#e0782c", "#9b3b22"],
	"water": ["#a6eede", "#5ccdc8", "#e6fbf4"],
	"leaf": ["#2e8b57", "#4fae4e", "#83cf4c", "#1b4d3e"],
	"stone": ["#5c6f7b", "#7d9099", "#3a4a57", "#a3b3b6"],
	"glow": ["#c4fbff", "#6fd6ee", "#5f7fe6"],
	"heart": ["#ff8a80", "#d23c3c", "#ffd0c8", "#fff4ec"],
}

var parts: Array = []      # Dictionary : x, y, vx, vy, g, drag, life, t, size, color, sway
var flashes: Array = []
var shake_t := 0.0
var shake_amp := 0.0
var stop_t := 0.0
var rng := RandomNumberGenerator.new()

func _r() -> float:
	return rng.randf()

func _couleur(palette: String) -> Color:
	var l: Array = COLORS[palette]
	return Color(l[int(floor(_r() * l.size()))])

## Bouffée de poussière en (x, y) : n grains, poussés dans la direction dir (-1, 0, 1), plus ou moins vers le haut.
func dust(x: float, y: float, n := 4, o := {}) -> void:
	var dir: float = o.get("dir", 0)
	var spread: float = o.get("spread", 30)
	var up: float = o.get("up", 25)
	var life: float = o.get("life", 0.4)
	var palette: String = o.get("palette", "dust")
	for i in n:
		parts.append({"x": x + (_r() - 0.5) * 4, "y": y - _r() * 2,
			"vx": dir * (20 + _r() * spread) + (_r() - 0.5) * spread, "vy": -(_r() * up), "g": 60.0, "drag": 3.0,
			"life": life * (0.6 + _r() * 0.6), "t": 0.0, "size": 2 if _r() < 0.35 else 1, "color": _couleur(palette), "sway": 0.0})

## Gerbe d'étincelles (coup bloqué, impact).
func sparks(x: float, y: float, n := 6, o := {}) -> void:
	var dir: float = o.get("dir", 0)
	var speed: float = o.get("speed", 90)
	var palette: String = o.get("palette", "spark")
	for i in n:
		var a: float = _r() * PI * 2 if dir == 0 else (0.0 if dir > 0 else PI) + (_r() - 0.5) * 1.6
		var v := speed * (0.5 + _r() * 0.7)
		parts.append({"x": x, "y": y, "vx": cos(a) * v, "vy": sin(a) * v - 20, "g": 200.0, "drag": 1.0,
			"life": 0.15 + _r() * 0.15, "t": 0.0, "size": 1, "color": _couleur(palette), "sway": 0.0})

## Débris lents (plumes, papier, feuilles) : ils flottent et retombent en se balançant.
func drift(x: float, y: float, n := 4, o := {}) -> void:
	var palette: String = o.get("palette", "feather")
	var speed: float = o.get("speed", 50)
	var up: float = o.get("up", 30)
	var life: float = o.get("life", 1.1)
	var g: float = o.get("g", 40)
	for i in n:
		var a := _r() * PI * 2
		parts.append({"x": x + (_r() - 0.5) * 6, "y": y + (_r() - 0.5) * 6,
			"vx": cos(a) * speed * (0.4 + _r() * 0.6), "vy": -_r() * up, "g": g, "drag": 2.5,
			"life": life * (0.7 + _r() * 0.6), "t": 0.0, "size": 2 if _r() < 0.5 else 1, "sway": 6 + _r() * 6,
			"color": _couleur(palette)})

## Éclat de lumière en pixels nets : halo rond, cœur blanc et huit rayons qui s'allongent puis s'éteignent.
func flash(x: float, y: float, o := {}) -> void:
	flashes.append({"x": Ninja.rnd(x), "y": Ninja.rnd(y), "t": 0.0, "life": o.get("life", 0.32), "size": o.get("size", 14),
		"halo": o.get("halo", 10), "follow": o.get("follow", Callable())})

func shake(amp: float, time: float) -> void:
	if amp >= shake_amp or shake_t <= 0:
		shake_amp = amp
		shake_t = time

func hit_stop(time: float) -> void:
	stop_t = maxf(stop_t, time)

## true tant que le jeu doit rester figé (micro-arrêt).
func frozen(dt: float) -> bool:
	if stop_t <= 0:
		return false
	stop_t -= dt
	return true

func update(dt: float) -> void:
	shake_t = maxf(0.0, shake_t - dt)
	for f in flashes:
		f.t += dt
	flashes = flashes.filter(func(f): return f.t < f.life)
	for p in parts:
		p.t += dt
		p.vy += p.g * dt
		p.vx -= p.vx * minf(1.0, p.drag * dt)
		p.x += (p.vx + (sin(p.t * 7 + p.sway) * p.sway if p.sway else 0.0)) * dt
		p.y += p.vy * dt
		if p.sway:
			p.vy = minf(p.vy, 22.0)
	parts = parts.filter(func(p): return p.t < p.life)

## Décalage de caméra dû à la secousse (en pixels entiers).
func offset() -> Vector2:
	if shake_t <= 0:
		return Vector2.ZERO
	var a := ceilf(shake_amp * minf(1.0, shake_t * 8))
	return Vector2(Ninja.rnd((_r() * 2 - 1) * a), Ninja.rnd((_r() * 2 - 1) * a))

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	for f in flashes:
		var k: float = f.t / f.life
		var grow := 1.0 - pow(1.0 - minf(1.0, k * 3), 2)
		var fade := 1.0 - k
		if f.follow.is_valid():
			var at: Vector2 = f.follow.call()
			f.x = Ninja.rnd(at.x)
			f.y = Ninja.rnd(at.y)
		var x: float = f.x
		var y: float = f.y
		var r := Ninja.rnd(f.halo * (0.6 + 0.4 * grow))
		var c := Color("#ffe9a8", 0.28 * fade)
		for dy in range(-r, r + 1):
			var w := floorf(sqrt(r * r - dy * dy))
			draw_rect(Rect2(x - w, y + dy, 2 * w + 1, 1), c)
		var L := Ninja.rnd(f.size * grow)
		var l := Ninja.rnd(f.size * 0.45 * grow)
		c = Color("#f6d47a", fade)
		draw_rect(Rect2(x - L, y, 2 * L + 1, 1), c)
		draw_rect(Rect2(x, y - L, 1, 2 * L + 1), c)
		for i in range(1, int(l) + 1):
			for ab in [[1, 1], [1, -1], [-1, 1], [-1, -1]]:
				draw_rect(Rect2(x + ab[0] * i, y + ab[1] * i, 1, 1), c)
		var cc := Ninja.rnd(L * 0.45)
		c = Color("#fff6d8", fade)
		draw_rect(Rect2(x - cc, y, 2 * cc + 1, 1), c)
		draw_rect(Rect2(x, y - cc, 1, 2 * cc + 1), c)
		var s := 1 if k < 0.35 else 0
		draw_rect(Rect2(x - 1 - s, y - 1 - s, 3 + 2 * s, 3 + 2 * s), Color(1, 1, 1, fade))
	for p in parts:
		draw_rect(Rect2(Ninja.rnd(p.x), Ninja.rnd(p.y), p.size, p.size), Color(p.color, maxf(0.0, 1.0 - p.t / p.life)))
