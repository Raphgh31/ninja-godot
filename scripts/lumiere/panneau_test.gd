# Le panneau de test (comme le bouton « Réglages » de la version test du jeu JS) : Matin · Jour · Soir · Nuit,
# avance rapide du temps (×1, ×10, ×60), compteur d'images par seconde. Dessiné en pixels, sans texte :
# des icônes. Caché dans la version joueur (F1 seulement dans une version de développement, ou `-- --test`).
extends Node2D

var lumiere: Lumiere
var hud
var fps := 60.0
const X0 := 300
const Y0 := 4
const B := 13       # taille d'un bouton
const HEURES := ["matin", "jour", "soir", "nuit"]
const VITESSES := [1.0, 10.0, 60.0]

# chiffres 3 × 5
const CHIFFRES := ["111101101101111", "010110010010111", "111001111100111", "111001111001111", "101101111001001",
	"111100111001111", "111100111101111", "111001001001001", "111101111101111", "111101111001111"]

func _process(d: float) -> void:
	if d > 0.0 and d < 1.0:
		fps += (1.0 / d - fps) * 0.05
	queue_redraw()

func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
	for i in 5:
		if Rect2(X0 + i * (B + 2), Y0, B, B).has_point(p):
			if i < 4:
				lumiere.cycle.regler(HEURES[i])
			else:
				lumiere.vitesse = VITESSES[(VITESSES.find(lumiere.vitesse) + 1) % VITESSES.size()]
			get_viewport().set_input_as_handled()

func _draw() -> void:
	var fond := Color(0.06, 0.06, 0.09, 0.75)
	draw_rect(Rect2(X0 - 3, Y0 - 2, 5 * (B + 2) + 24, B + 4), fond)
	for i in 5:
		var o := Vector2(X0 + i * (B + 2), Y0)
		var actif: bool = i < 4 and _heure_courante() == HEURES[i]
		draw_rect(Rect2(o, Vector2(B, B)), Color(0.24, 0.22, 0.3) if actif else Color(0.14, 0.13, 0.18))
		var c := o + Vector2(6, 6)
		match i:
			0:  # matin : demi-soleil sur l'horizon
				_disque(c + Vector2(0, 2), 3, Color("#ffb070"), true)
				draw_rect(Rect2(o.x + 2, o.y + 8, 9, 1), Color("#d9c7a0"))
			1:  # jour : soleil et rayons
				_disque(c, 2, Color("#ffe39a"), false)
				for a in 8:
					var v := Vector2(cos(a * TAU / 8), sin(a * TAU / 8)) * 4.5
					draw_rect(Rect2((c + v).floor(), Vector2.ONE), Color("#ffe39a"))
			2:  # soir : soleil rouge bas
				_disque(c + Vector2(0, 3), 3, Color("#e86a4a"), true)
				draw_rect(Rect2(o.x + 2, o.y + 9, 9, 1), Color("#8a5a6a"))
			3:  # nuit : croissant
				_disque(c, 4, Color("#dfe6ff"), false)
				_disque(c + Vector2(2, -1), 3, Color(0.14, 0.13, 0.18) if not actif else Color(0.24, 0.22, 0.3), false)
			4:  # avance rapide : ▶ ▶▶ ▶▶▶
				var nb: int = VITESSES.find(lumiere.vitesse) + 1
				for k in nb:
					for y in 5:
						draw_rect(Rect2(o.x + 2 + k * 3, o.y + 4 + y, 1 + mini(y, 4 - y), 1), Color("#cfd6e6"))
	# images par seconde, en chiffres de 3 × 5
	var s := str(roundi(fps))
	for k in s.length():
		var g: String = CHIFFRES[int(s[k])]
		for j in 15:
			if g[j] == "1":
				draw_rect(Rect2(X0 + 5 * (B + 2) + 2 + k * 4 + j % 3, Y0 + 4 + j / 3, 1, 1), Color("#cfe6a0"))

func _disque(c: Vector2, r: int, col: Color, demi: bool) -> void:
	for y in range(-r, r + 1):
		if demi and y > 0:
			break
		var h := int(sqrt(r * r - y * y + 0.5))
		draw_rect(Rect2(c.x - h, c.y + y, h * 2 + 1, 1), col)

func _heure_courante() -> String:
	var c := lumiere.cycle
	if c.night() > 0.5:
		return "nuit"
	if c.dawn() > 0.3:
		return "matin"
	if c.eve() > 0.3:
		return "soir"
	return "jour"
