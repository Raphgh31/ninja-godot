# Le fond du Potager (calque derrière le monde) : relie les plans à la caméra et dessine ce qui s'anime entre
# eux, comme Backdrop.draw de src/game/potager/backdrop.js puis la brume du jour de daylight.js (à midi) :
#   ciel → nuages hauts → far → oiseaux → nuages bas → mid → foot → village + fumées → near + haie → voiles du jour.
# Chaque étape est un nœud enfant (l'ordre des enfants = l'ordre de dessin) ; ce script dessine les étapes
# « dessinées » par son enfant Dessin* via dessiner(role, ci).
extends CanvasLayer

var d: Dictionary            # potager.json
var camera: CameraCam
var jeu: Node                # (son horloge : jeu.temps, comme level.time)
var nuages: Array = []
var view := Vector2(448, 252)
var jour := 1.0         # (daylight.js : les voiles du jour × (1 − nuit) × (1 − 0,85 × matin/soir))

func brancher(donnees: Dictionary, cam: CameraCam, j: Node, dossier: String) -> void:
	d = donnees
	camera = cam
	jeu = j
	for n in d.nuages:
		nuages.append({"tex": load(dossier + n.image), "n": n})
	for c in get_children():
		if c is PlanParallaxe:
			c.camera = cam

func _process(_dt: float) -> void:
	for c in get_children():
		if c.has_method("queue_redraw"):
			c.queue_redraw()

func q(v: float) -> float:
	return Ninja.rnd(v)

func plane_y(nom: String) -> float:
	var p: Dictionary = d.plans[nom]
	var gy: float = 19 * 16.0 - camera.cam.y
	var ref := view.y * 0.86
	return Ninja.rnd(ref + p.off + (gy - ref) * p.fy) - p.base

func dessiner(role: String, ci: CanvasItem) -> void:
	if camera == null:
		return
	var cam := camera.cam
	var time: float = jeu.temps
	match role:
		"nuages_hauts", "nuages_bas":
			var high := role == "nuages_hauts"
			var span := 1900.0
			for e in nuages:
				var c: Dictionary = e.n
				if c.high != high:
					continue
				var x := fposmod(fmod(c.x + time * c.speed - cam.x * c.f, span) + span, span) - 200.0
				var t: Texture2D = e.tex
				if x > view.x or x + t.get_width() < 0:
					continue
				var y: float = c.y + Ninja.rnd((view.y - 270) * 0.3) if high else plane_y("mid") + d.plans.mid.base - 64 + c.dy
				ci.draw_texture(t, Vector2(q(x), q(y)), Color(1, 1, 1, 1.0 if high else 0.82))
		"oiseaux":
			var col := Color(d.constantes.oiseaux)
			for f in 3:
				var period := 70.0 + f * 23
				var t := fmod(time + f * 31, period) / period
				var x0 := q(view.x + 60 - t * (view.x + 160) - cam.x * 0.02)
				var y0 := 30.0 + f * 26 + sin(time * 0.3 + f) * 4
				for i in 3 + f * 2:
					var side := 1 if i % 2 else -1
					var k := ceili(i / 2.0)
					var x := x0 + k * 7
					var y := Ninja.rnd(y0 + side * k * 4)
					var up := sin(time * 9 + i) > 0
					ci.draw_rect(Rect2(x - 2, y + (-1 if up else 0), 2, 1), col)
					ci.draw_rect(Rect2(x, y, 1, 1), col)
					ci.draw_rect(Rect2(x + 1, y + (-1 if up else 0), 2, 1), col)
		"fumees":
			var vy := plane_y("village")
			var sx0 := q(cam.x * d.plans.village.fx)
			for c in d.fumees:
				var x: float = c.x - sx0
				var y: float = vy + c.y
				if x < -10 or x > view.x + 10:
					continue
				for i in 6:
					var t := fmod(time * 0.22 + i / 6.0 + c.x * 0.013, 1.0)
					var sz := 1 + Ninja.rnd(t * 3)
					ci.draw_rect(Rect2(x + Ninja.rnd(sin(t * 4 + c.x) * 2 + t * 8), y + Ninja.rnd(-2 - t * 26), sz, sz), Color(d.constantes.fumee, 0.45 * (1 - t)))
		"haie":
			var bottom: float = plane_y("near") + d.plans.near.h
			if bottom < view.y:
				ci.draw_rect(Rect2(0, bottom - 1, view.x, view.y - bottom + 1), Color(d.constantes.haie))
		"voiles":
			# la brume des lointains (jusqu'à 82 % de la hauteur) et le haut du ciel qui fonce (32 %), à midi
			_degrade(ci, Color8(204, 219, 245), 0.26 * jour, view.y * 0.82)
			_degrade(ci, Color8(43, 77, 158), 0.3 * jour, view.y * 0.32)

func _degrade(ci: CanvasItem, c: Color, a: float, h: float) -> void:
	var haut := Color(c, a)
	var bas := Color(c, 0.0)
	ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(view.x, 0), Vector2(view.x, h), Vector2(0, h)]),
		PackedColorArray([haut, haut, bas, bas]))
