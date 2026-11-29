# Le peintre du crépuscule : dessine en code, une fois, les éléments du décor (unités de jeu, y vers le bas).
# Lumière : soleil bas à gauche → flancs gauches dorés, ombres lavande à droite. Chaque élément est tiré au
# sort avec une graine fixe : le décor est toujours le même, mais jamais « copié-collé ».
class_name Peintre
extends RefCounted

# palette du crépuscule
const OMBRE := Color("#3a3142")
const BOIS := Color("#4a3428")
const BOIS_CLAIR := Color("#8a6448")
const PLATRE := Color("#d9c6b6")
const PLATRE_OMBRE := Color("#a8979c")
const SHOJI := Color("#eadbc4")
const CHAUME := Color("#7d5e42")
const CHAUME_CLAIR := Color("#b99168")
const CHAUME_SOMBRE := Color("#4d3a2e")
const ROSE := [Color("#a0647e"), Color("#c98299"), Color("#e3a3b4"), Color("#f3c3cc"), Color("#fbe0e0")]
const HERBE := [Color("#2e3424"), Color("#454c30"), Color("#646a3e"), Color("#8f8a4e"), Color("#c3a764")]
const TERRE := [Color("#1d181b"), Color("#2a2225"), Color("#382d2e"), Color("#4a3c3a")]
const PIERRE := [Color("#544a55"), Color("#6e6470"), Color("#918694"), Color("#b3a8ae")]
const LUEUR := Color("#ffc77a")

var ci: CanvasItem
var rng := RandomNumberGenerator.new()

func _init(cible: CanvasItem, graine: int) -> void:
	ci = cible
	rng.seed = graine

func r(a: float, b: float) -> float:
	return rng.randf_range(a, b)

## Une forme pleine, aux bords adoucis (le MSAA 2D n'existe pas en mode Compatibilité : un fin contour anticrénelé
## de la même couleur fait le même effet).
func poly(pts: PackedVector2Array, c: Color) -> void:
	ci.draw_colored_polygon(pts, c)
	var bord := pts.duplicate()
	bord.append(pts[0])
	ci.draw_polyline(bord, c, 0.45, true)

func ligne(a: Vector2, b: Vector2, c: Color, w := 1.0) -> void:
	ci.draw_line(a, b, c, w, true)

func rond(p: Vector2, rr: float, c: Color) -> void:
	ci.draw_circle(p, rr, c, true, -1.0, true)

## Une forme irrégulière (blob) autour de p : un contour qui tremble, comme tracé à la main.
func tache(p: Vector2, rx: float, ry: float, c: Color, irr := 0.22, n := 14) -> void:
	var pts := PackedVector2Array()
	var ph := r(0, TAU)
	for i in n:
		var a := TAU * i / n
		var k := 1.0 + irr * (sin(a * 3.0 + ph) * 0.5 + r(-0.5, 0.5))
		pts.append(p + Vector2(cos(a) * rx, sin(a) * ry) * k)
	poly(pts, c)

# ---------------------------------------------------------------- sol --------------------------------------------

## Le sol : terre sombre et ses pierres, bord herbeux éclairé en rasant, brins et petites fleurs.
func sol(x0: float, x1: float, g: float, bas: float) -> void:
	var haut := PackedVector2Array()
	var x := x0
	while x <= x1:
		haut.append(Vector2(x, g - 1.0 + sin(x * 0.07) * 0.6 + r(-0.4, 0.4)))
		x += 6.0
	var terre := haut.duplicate()
	terre.append(Vector2(x1, bas))
	terre.append(Vector2(x0, bas))
	poly(terre, TERRE[1])
	# strates et pierres de la terre
	for i in int((x1 - x0) * 0.35):
		var p := Vector2(r(x0, x1), r(g + 5, bas))
		var t := r(1.5, 4.5)
		tache(p, t * r(1.2, 2.0), t, TERRE[rng.randi_range(0, 2)].lerp(Color("#3b3040"), 0.2), 0.3, 9)
		if rng.randf() < 0.4:
			tache(p + Vector2(-t * 0.3, -t * 0.35), t * 0.7, t * 0.35, TERRE[3], 0.3, 8)
	# bande d'herbe : une lisière épaisse et irrégulière
	var herbe := haut.duplicate()
	for i in range(haut.size() - 1, -1, -1):
		herbe.append(haut[i] + Vector2(0, r(4.0, 7.0)))
	poly(herbe, HERBE[1])
	# brins : sombres dessous, dorés en pointe (le soleil rase)
	for i in int((x1 - x0) * 1.6):
		var bx := r(x0, x1)
		var h := r(2.5, 8.0)
		var pen := r(-1.5, 2.5)
		var base := Vector2(bx, g + r(1.0, 4.0))
		var tip := base + Vector2(pen, -h)
		ligne(base, base.lerp(tip, 0.6), HERBE[rng.randi_range(1, 2)], r(0.6, 1.1))
		ligne(base.lerp(tip, 0.55), tip, HERBE[rng.randi_range(2, 4)], r(0.5, 0.9))
	# fleurs des champs
	for i in int((x1 - x0) * 0.08):
		var p := Vector2(r(x0, x1), g - r(1.0, 5.0))
		ligne(p + Vector2(0, 5), p, HERBE[2], 0.6)
		rond(p, r(0.8, 1.3), [Color("#f3e6e0"), Color("#f2b8c6"), Color("#e8d27a")][rng.randi_range(0, 2)])

# ---------------------------------------------------------------- maison -----------------------------------------

## Maison à toit de chaume : murs de torchis à colombages, shoji, porte sombre, toit épais tressé.
## x : centre ; w : largeur des murs ; g : sol ; fenetre_eclairee : une lueur chaude derrière un shoji.
func maison(x: float, w: float, g: float, hmur := 34.0, fenetre_eclairee := false) -> void:
	var l := x - w / 2.0
	var rr := x + w / 2.0
	var haut := g - hmur
	# soubassement de pierre
	poly(PackedVector2Array([Vector2(l - 2, g - 4), Vector2(rr + 2, g - 4), Vector2(rr + 2, g + 1), Vector2(l - 2, g + 1)]), PIERRE[0])
	for i in int(w / 5.0):
		tache(Vector2(l + 2.5 + i * 5.0 + r(-0.5, 0.5), g - 1.6), 2.2, 1.3, PIERRE[rng.randi_range(1, 2)], 0.2, 8)
	# mur : platre, plus sombre à droite (ombre), dégradé vers le haut sous l'avant-toit
	poly(PackedVector2Array([Vector2(l, haut), Vector2(rr, haut), Vector2(rr, g - 4), Vector2(l, g - 4)]), PLATRE)
	poly(PackedVector2Array([Vector2(x + w * 0.18, haut), Vector2(rr, haut), Vector2(rr, g - 4), Vector2(x + w * 0.3, g - 4)]), PLATRE.lerp(PLATRE_OMBRE, 0.55))
	# taches du torchis
	for i in int(w * 0.6):
		var p := Vector2(r(l + 2, rr - 2), r(haut + 3, g - 6))
		tache(p, r(1, 3), r(0.6, 1.6), PLATRE.lerp(PLATRE_OMBRE, r(0.1, 0.7)).lerp(Color.WHITE, r(0, 0.1)), 0.3, 8)
	# colombages
	var poteaux := [l, l + w * 0.27, x + w * 0.02, rr - w * 0.27, rr]
	for px in poteaux:
		poly(PackedVector2Array([Vector2(px - 1.4, haut), Vector2(px + 1.4, haut), Vector2(px + 1.4, g - 4), Vector2(px - 1.4, g - 4)]), BOIS)
	ligne(Vector2(l, haut + 1.5), Vector2(rr, haut + 1.5), BOIS, 2.6)
	ligne(Vector2(l, g - 5.5), Vector2(rr, g - 5.5), BOIS, 1.8)
	# shoji à gauche et à droite, porte au milieu
	for k in 2:
		var a := l + 3.5 + k * (w * 0.73 - 0.5) if k == 0 else rr - w * 0.27 + 3.0
		var b := a + w * 0.27 - 6.5
		var y0 := haut + 7.0
		var y1 := g - 10.0
		var fond := SHOJI.lerp(PLATRE_OMBRE, 0.25 if k == 1 else 0.0)
		if fenetre_eclairee and k == 1:
			fond = LUEUR.lerp(SHOJI, 0.35)
		poly(PackedVector2Array([Vector2(a, y0), Vector2(b, y0), Vector2(b, y1), Vector2(a, y1)]), fond)
		var nx := 4
		var ny := 4
		for i in range(1, nx):
			ligne(Vector2(a + (b - a) * i / nx, y0), Vector2(a + (b - a) * i / nx, y1), BOIS.lerp(fond, 0.3), 0.6)
		for j in range(1, ny):
			ligne(Vector2(a, y0 + (y1 - y0) * j / ny), Vector2(b, y0 + (y1 - y0) * j / ny), BOIS.lerp(fond, 0.3), 0.6)
		ligne(Vector2(a, y0), Vector2(b, y0), BOIS, 1.0)
		ligne(Vector2(a, y1), Vector2(b, y1), BOIS, 1.0)
	var pl := x - w * 0.1
	var pr := x + w * 0.11
	poly(PackedVector2Array([Vector2(pl, haut + 9), Vector2(pr, haut + 9), Vector2(pr, g - 5), Vector2(pl, g - 5)]), Color("#1a1519"))
	poly(PackedVector2Array([Vector2(pl, haut + 9), Vector2(pr, haut + 9), Vector2(pr, haut + 13), Vector2(pl, haut + 13)]), Color("#0f0c10"))
	# ombre portée de l'avant-toit sur le mur
	poly(PackedVector2Array([Vector2(l, haut), Vector2(rr, haut), Vector2(rr, haut + 6), Vector2(l, haut + 4)]), Color(OMBRE, 0.55))
	# le toit de chaume : épais, à quatre pans, rebord arrondi
	var deb := 15.0
	var e := haut + 4.0                       # bas du rebord
	var t := haut - w * 0.42                  # faîte
	var fl := x - w * 0.16
	var fr := x + w * 0.16
	var toit := PackedVector2Array([Vector2(l - deb, e), Vector2(fl, t), Vector2(fr, t), Vector2(rr + deb, e),
		Vector2(rr + deb - 2, e + 3.5), Vector2(l - deb + 2, e + 3.5)])
	poly(toit, CHAUME)
	# pan droit dans l'ombre
	poly(PackedVector2Array([Vector2(x + w * 0.05, t), Vector2(fr, t), Vector2(rr + deb, e), Vector2(rr + deb - 2, e + 3.5), Vector2(x + w * 0.25, e + 3.5)]), CHAUME.lerp(CHAUME_SOMBRE, 0.5))
	# brins de chaume : des traits qui descendent du faîte vers le rebord
	for i in int(w * 9):
		var u := r(0.0, 1.0)
		var top := Vector2(lerpf(fl - 2, fr + 2, u), t + r(0, 3))
		var bot := Vector2(lerpf(l - deb + 2, rr + deb - 2, u), e + r(0.0, 3.5))
		var k := r(0.0, 1.0)
		var a2 := top.lerp(bot, k)
		var b2 := top.lerp(bot, minf(1.0, k + r(0.06, 0.18)))
		var lum := clampf(1.0 - u * 1.3 + r(-0.25, 0.25), 0.0, 1.0)
		var c := CHAUME_SOMBRE.lerp(CHAUME_CLAIR, lum)
		if rng.randf() < 0.08:
			c = c.lerp(Color("#6f8048"), 0.4)      # un peu de mousse
		ligne(a2, b2, c, r(0.5, 1.0))
	# rebord du chaume : la tranche épaisse, plus sombre dessous
	poly(PackedVector2Array([Vector2(l - deb, e), Vector2(rr + deb, e), Vector2(rr + deb - 2, e + 3.5), Vector2(l - deb + 2, e + 3.5)]), CHAUME_SOMBRE)
	for i in int(w * 1.5):
		var px := r(l - deb + 2, rr + deb - 2)
		ligne(Vector2(px, e + 0.5), Vector2(px + r(-0.4, 0.4), e + r(2.5, 4.2)), CHAUME.lerp(CHAUME_CLAIR, r(0, 0.5)), 0.6)
	# faîtage : une crête de paille liée et un petit ornement
	poly(PackedVector2Array([Vector2(fl - 3, t + 1), Vector2(fr + 3, t + 1), Vector2(fr + 1, t - 3), Vector2(fl - 1, t - 3)]), CHAUME_SOMBRE)
	for i in 6:
		var px := lerpf(fl, fr, (i + 0.5) / 6.0)
		ligne(Vector2(px, t - 3), Vector2(px, t + 1), BOIS, 0.8)
	ligne(Vector2(x - 2, t - 3), Vector2(x - 4, t - 9), BOIS, 1.0)
	ligne(Vector2(x + 2, t - 3), Vector2(x + 4, t - 9), BOIS, 1.0)
	ligne(Vector2(x, t - 3), Vector2(x, t - 7), BOIS, 1.2)

# ---------------------------------------------------------------- cerisier ----------------------------------------

## Cerisier en fleurs : tronc tordu, branches, puis une couronne de touffes roses (ombre → lumière vers le soleil).
## Rend le rectangle de la couronne (pour y faire tomber les pétales).
func cerisier(x: float, g: float, s: float) -> Rect2:
	var hc := 70.0 * s       # hauteur jusqu'au centre de la couronne
	var lc := 56.0 * s       # demi-largeur de la couronne
	var centre := Vector2(x + 4 * s, g - hc)
	# tronc : deux bords courbes qui s'affinent
	var pts_g := PackedVector2Array()
	var pts_d := PackedVector2Array()
	var n := 10
	for i in n + 1:
		var t := float(i) / n
		var cx := x + sin(t * 2.6 + 0.4) * 5.0 * s + t * 6 * s
		var y := g - t * hc * 0.82
		var lw := lerpf(6.5, 2.0, t) * s
		pts_g.append(Vector2(cx - lw, y))
		pts_d.append(Vector2(cx + lw, y))
	# empattement des racines
	pts_g[0] += Vector2(-5 * s, 0)
	pts_d[0] += Vector2(5 * s, 0)
	var tronc := pts_g.duplicate()
	for i in range(pts_d.size() - 1, -1, -1):
		tronc.append(pts_d[i])
	poly(tronc, BOIS)
	# lumière sur le flanc gauche du tronc
	for i in n:
		ligne(pts_g[i] + Vector2(1.2, 0), pts_g[i + 1] + Vector2(1.2, 0), BOIS_CLAIR, 1.2 * s)
	# branches
	var top := (pts_g[n] + pts_d[n]) / 2.0
	for k in 5:
		var a := lerpf(-2.6, -0.5, k / 4.0) + r(-0.15, 0.15)
		var lb := r(26, 40) * s
		var p1 := top + Vector2(cos(a), sin(a)) * lb * 0.5 + Vector2(0, r(-3, 3))
		var p2 := top + Vector2(cos(a), sin(a)) * lb
		ligne(top, p1, BOIS, 2.4 * s)
		ligne(p1, p2, BOIS, 1.4 * s)
	# couronne : quelques grappes rondes (comme des nuages), faites de petites touffes ; on peint de l'ombre
	# (dessous, à droite) vers la lumière (dessus, côté soleil), et les touffes claires se décalent vers le soleil
	var grappes := []
	for i in 5 + int(s * 2):
		var a := r(PI * 0.95, TAU * 1.02)
		var d := r(0.25, 0.75)
		grappes.append([centre + Vector2(cos(a) * lc * d, sin(a) * lc * 0.5 * d + lc * 0.05), r(0.38, 0.55) * lc])
	grappes.append([centre, lc * 0.6])
	var soleil := Vector2(-0.78, -0.62)
	for pass_i in 4:
		for gr in grappes:
			var gc: Vector2 = gr[0]
			var gr_r: float = gr[1]
			var nb := int(gr_r * gr_r * 0.055) + 6
			for i in nb:
				var a := r(0, TAU)
				var d := sqrt(r(0, 1))
				var p := gc + Vector2(cos(a), sin(a) * 0.8) * gr_r * d
				var v := (p - gc) / gr_r
				var lum := clampf(0.45 + v.dot(soleil) * 0.55 + (centre.y - p.y) / lc * 0.25 + r(-0.12, 0.12), 0.0, 1.0)
				var seuil: float = [0.0, 0.35, 0.55, 0.78][pass_i]
				if lum < seuil:
					continue
				var idx: int = pass_i
				if pass_i == 3 and lum > 0.93:
					idx = 4
				var rr := r(2.6, 4.6) * s * (1.0 - pass_i * 0.12)
				tache(p + soleil * pass_i * 0.8 * s, rr * r(0.95, 1.25), rr * r(0.75, 0.95), ROSE[idx], 0.18, 16)
	# trouées : on devine les branches, sombres, entre les grappes
	for i in int(5 * s):
		var gr: Array = grappes[rng.randi_range(0, grappes.size() - 1)]
		var p: Vector2 = gr[0] + Vector2(r(-6, 6), r(4, 10)) * s
		tache(p, 2.2 * s, 1.4 * s, ROSE[0].lerp(BOIS, 0.45), 0.3, 10)
		ligne(p + Vector2(0, 1), p + Vector2(r(-4, 4), r(4, 7)) * s, BOIS, 1.0 * s)
	var touffes := []
	for gr in grappes:
		touffes.append(gr[0])	# pétales posés au sol sous l'arbre
	for i in int(30 * s):
		rond(Vector2(x + r(-lc, lc), g + r(-1.0, 2.5)), r(0.5, 0.9), ROSE[rng.randi_range(2, 4)])
	return Rect2(centre - Vector2(lc, lc * 0.6), Vector2(lc * 2, lc * 1.2))

# ---------------------------------------------------------------- petits décors ------------------------------------

func buches(x0: float, g: float) -> void:
	# pile de bûches (2 cases de large, 1 de haut : on peut monter dessus)
	var rangs := [[4, 3.9], [3, 3.9]]
	var y := g - 4.0
	for rg in rangs:
		var nb: int = rg[0]
		var rr: float = rg[1]
		var largeur := nb * rr * 2.0
		var d := x0 + 16 - largeur / 2.0 + rr
		for i in nb:
			var c := Vector2(d + i * rr * 2.0, y)
			rond(c, rr, BOIS)
			rond(c + Vector2(-0.3, -0.3), rr - 0.8, Color("#9b7556"))
			rond(c + Vector2(-0.6, -0.6), rr * 0.55, Color("#b88e66"))
			ci.draw_arc(c, rr * 0.35, 0, TAU, 12, Color("#7c5a40"), 0.5, true)
			rond(c, 0.6, Color("#5a4030"))
		y -= rr * 1.75

func cloture(x0: float, x1: float, g: float) -> void:
	var x := x0
	while x <= x1:
		poly(PackedVector2Array([Vector2(x - 1.2, g - 20), Vector2(x + 1.2, g - 21), Vector2(x + 1.2, g), Vector2(x - 1.2, g)]), BOIS)
		ligne(Vector2(x - 0.6, g - 20), Vector2(x - 0.6, g - 1), BOIS_CLAIR, 0.6)
		x += r(11, 14)
	ligne(Vector2(x0, g - 16), Vector2(x1, g - 15), BOIS, 1.8)
	ligne(Vector2(x0, g - 8), Vector2(x1, g - 8.5), BOIS, 1.6)
	ligne(Vector2(x0, g - 16.7), Vector2(x1, g - 15.7), BOIS_CLAIR, 0.5)

## Le puits (2 cases de large, margelle d'une case : on peut monter dessus), son petit toit et son seau.
func puits(x0: float, g: float) -> void:
	var l := x0 + 1.0
	var rr := x0 + 31.0
	poly(PackedVector2Array([Vector2(l, g - 16), Vector2(rr, g - 16), Vector2(rr, g), Vector2(l, g)]), PIERRE[0])
	for j in 3:
		for i in 5:
			var off := 3.0 if j % 2 else 0.0
			var c := Vector2(l + 3 + i * 6.2 + off, g - 2.5 - j * 5.2)
			if c.x > rr - 2:
				continue
			tache(c, 2.8, 2.1, PIERRE[rng.randi_range(1, 3)] if i < 2 else PIERRE[rng.randi_range(0, 1)], 0.18, 8)
	poly(PackedVector2Array([Vector2(l - 1, g - 17.5), Vector2(rr + 1, g - 17.5), Vector2(rr + 1, g - 15.5), Vector2(l - 1, g - 15.5)]), PIERRE[2])
	# poteaux, traverse, toit
	for px in [l + 2, rr - 2]:
		poly(PackedVector2Array([Vector2(px - 1.3, g - 50), Vector2(px + 1.3, g - 50), Vector2(px + 1.3, g - 16), Vector2(px - 1.3, g - 16)]), BOIS)
	ligne(Vector2(l, g - 40), Vector2(rr, g - 40), BOIS, 2.0)
	ligne(Vector2(x0 + 16, g - 40), Vector2(x0 + 16, g - 26), Color("#8c7a62"), 0.6)
	poly(PackedVector2Array([Vector2(x0 + 12.5, g - 26), Vector2(x0 + 19.5, g - 26), Vector2(x0 + 18.5, g - 19), Vector2(x0 + 13.5, g - 19)]), BOIS_CLAIR)
	ligne(Vector2(x0 + 12.5, g - 26), Vector2(x0 + 19.5, g - 26), BOIS, 0.8)
	var t := PackedVector2Array([Vector2(l - 9, g - 47), Vector2(x0 + 16, g - 60), Vector2(rr + 9, g - 47), Vector2(rr + 7, g - 45), Vector2(l - 7, g - 45)])
	poly(t, Color("#3d3640"))
	poly(PackedVector2Array([Vector2(x0 + 16, g - 60), Vector2(rr + 9, g - 47), Vector2(rr + 7, g - 45), Vector2(x0 + 16, g - 46)]), Color("#2c2730"))
	for i in 9:
		var px := lerpf(l - 7, rr + 7, i / 8.0)
		ligne(Vector2(px, g - 45.5), Vector2(lerpf(px, x0 + 16, 0.85), lerpf(g - 45.5, g - 59, 0.85)), Color("#58505c"), 0.5)

func paniers(x: float, g: float) -> void:
	for k in 2:
		var cx := x + k * 15.0
		var h := 9.0 - k * 2.0
		var w := 7.0 - k
		poly(PackedVector2Array([Vector2(cx - w, g - h), Vector2(cx + w, g - h), Vector2(cx + w - 1, g), Vector2(cx - w + 1, g)]), Color("#8a6845"))
		for i in 6:
			ligne(Vector2(cx - w + i * w / 3.0, g - h), Vector2(cx - w + 1 + i * w / 3.0, g), Color("#5f4632"), 0.5)
		for j in 3:
			ligne(Vector2(cx - w, g - h + j * h / 3.0 + 1), Vector2(cx + w, g - h + j * h / 3.0 + 1), Color("#a8845a"), 0.5)
		# feuillage et fleurs
		for i in 10:
			tache(Vector2(cx + r(-w, w), g - h - r(1, 6)), r(1.5, 3), r(1, 2), HERBE[rng.randi_range(1, 3)], 0.3, 7)
		for i in 7:
			var p := Vector2(cx + r(-w, w), g - h - r(3, 9))
			for a in 5:
				rond(p + Vector2(cos(a * TAU / 5), sin(a * TAU / 5)) * 1.1, 0.8, Color("#f4e8e4") if k == 0 else Color("#f0b9c8"))
			rond(p, 0.6, Color("#e5c46a"))

## Lanterne de pierre (tōrō) : la lumière chaude de sa fenêtre est posée par la scène (une Light2D).
func lanterne(x: float, g: float) -> void:
	var c := PIERRE[1]
	poly(PackedVector2Array([Vector2(x - 7, g - 3), Vector2(x + 7, g - 3), Vector2(x + 8, g), Vector2(x - 8, g)]), c)
	poly(PackedVector2Array([Vector2(x - 2.5, g - 16), Vector2(x + 2.5, g - 16), Vector2(x + 2.5, g - 3), Vector2(x - 2.5, g - 3)]), c)
	poly(PackedVector2Array([Vector2(x - 6, g - 18), Vector2(x + 6, g - 18), Vector2(x + 5, g - 16), Vector2(x - 5, g - 16)]), PIERRE[2])
	poly(PackedVector2Array([Vector2(x - 4.5, g - 26), Vector2(x + 4.5, g - 26), Vector2(x + 4.5, g - 18), Vector2(x - 4.5, g - 18)]), c)
	poly(PackedVector2Array([Vector2(x - 2.2, g - 24.5), Vector2(x + 2.2, g - 24.5), Vector2(x + 2.2, g - 19.5), Vector2(x - 2.2, g - 19.5)]), LUEUR)
	poly(PackedVector2Array([Vector2(x - 9, g - 27), Vector2(x, g - 33), Vector2(x + 9, g - 27), Vector2(x + 8, g - 25.5), Vector2(x - 8, g - 25.5)]), PIERRE[2])
	poly(PackedVector2Array([Vector2(x, g - 33), Vector2(x + 9, g - 27), Vector2(x + 8, g - 25.5), Vector2(x, g - 26)]), PIERRE[0])
	rond(Vector2(x, g - 34.5), 1.6, PIERRE[1])
	ligne(Vector2(x - 6.5, g - 17.5), Vector2(x - 2.5, g - 17.5), PIERRE[3], 0.6)

func touffe(x: float, g: float, h: float, sombre := false) -> void:
	for i in int(h * 1.3):
		var base := Vector2(x + r(-h * 0.4, h * 0.4), g + 1)
		var tip := base + Vector2(r(-h * 0.5, h * 0.6), -r(h * 0.5, h))
		var mid := base.lerp(tip, 0.5) + Vector2(r(-1.5, 1.5), 0)
		var c: Color = HERBE[0] if sombre else HERBE[rng.randi_range(1, 3)]
		ligne(base, mid, c, r(0.7, 1.4))
		ligne(mid, tip, c if sombre else HERBE[rng.randi_range(2, 4)], r(0.5, 1.0))

# ---------------------------------------------------------------- lointains ---------------------------------------

## Arbre lointain (boule de feuillage) teinté par la brume.
func arbre_rond(p: Vector2, s: float, voile: Color, k: float) -> void:
	ligne(p, p + Vector2(0, -6 * s), Color("#3d3538").lerp(voile, k), 1.2 * s)
	for i in 5:
		var c := p + Vector2(r(-5, 5), r(-12, -6)) * s
		tache(c, r(4, 6) * s, r(3, 5) * s, Color("#4c5638").lerp(voile, k * r(0.85, 1.1)), 0.3, 10)
	tache(p + Vector2(-2, -11) * s, 3.5 * s, 2.5 * s, Color("#7d7f55").lerp(voile, k), 0.3, 9)

## Maison lointaine, simplifiée (silhouette de toit de chaume, mur clair), voilée.
func maison_lointaine(p: Vector2, s: float, voile: Color, k: float) -> void:
	var w := 16.0 * s
	var h := 7.0 * s
	poly(PackedVector2Array([p + Vector2(-w / 2, -h), p + Vector2(w / 2, -h), p + Vector2(w / 2, 0), p + Vector2(-w / 2, 0)]), PLATRE.lerp(voile, k))
	poly(PackedVector2Array([p + Vector2(-w / 2 - 3 * s, -h + 1), p + Vector2(-w * 0.15, -h - 8 * s), p + Vector2(w * 0.15, -h - 8 * s), p + Vector2(w / 2 + 3 * s, -h + 1)]), CHAUME.lerp(voile, k))
	poly(PackedVector2Array([p + Vector2(-1.5 * s, -h * 0.7), p + Vector2(1.5 * s, -h * 0.7), p + Vector2(1.5 * s, 0), p + Vector2(-1.5 * s, 0)]), Color("#2a2328").lerp(voile, k))

## Le piton aux ruines : rocher, aqueduc à arches, deux portiques ruinés, quelques pins. Voilé par la distance.
func ruines(p: Vector2, s: float, voile: Color, k: float) -> void:
	var roc := PackedVector2Array([p + Vector2(-60, 0) * s, p + Vector2(-38, -30) * s, p + Vector2(-20, -52) * s, p + Vector2(-8, -60) * s,
		p + Vector2(10, -56) * s, p + Vector2(24, -40) * s, p + Vector2(40, -22) * s, p + Vector2(70, 0) * s])
	poly(roc, Color("#6f6670").lerp(voile, k))
	poly(PackedVector2Array([p + Vector2(-8, -60) * s, p + Vector2(10, -56) * s, p + Vector2(24, -40) * s, p + Vector2(40, -22) * s, p + Vector2(70, 0) * s, p + Vector2(4, 0) * s]), Color("#5a525e").lerp(voile, k))
	poly(PackedVector2Array([p + Vector2(-60, 0) * s, p + Vector2(-38, -30) * s, p + Vector2(-20, -52) * s, p + Vector2(-16, -40) * s, p + Vector2(-34, -18) * s]), Color("#9a8a8a").lerp(voile, k))
	# aqueduc sur la droite du piton
	var y0 := p.y - 36 * s
	var c := Color("#7a7078").lerp(voile, k * 1.05)
	poly(PackedVector2Array([Vector2(p.x + 4 * s, y0 - 6 * s), Vector2(p.x + 92 * s, y0 - 6 * s), Vector2(p.x + 92 * s, y0 - 2 * s), Vector2(p.x + 4 * s, y0 - 2 * s)]), c)
	for i in 6:
		var ax := p.x + (8 + i * 14) * s
		var bas := minf(p.y, y0 + (10 + i * 7) * s)
		poly(PackedVector2Array([Vector2(ax, y0 - 2 * s), Vector2(ax + 3 * s, y0 - 2 * s), Vector2(ax + 3 * s, bas), Vector2(ax, bas)]), c)
		ci.draw_arc(Vector2(ax + 8.5 * s, y0 + 3 * s), 5.5 * s, PI, TAU, 10, c, 1.4 * s, true)
	# portiques ruinés au sommet
	for g2 in [[-14.0, 1.0], [6.0, 0.8]]:
		var gx: float = p.x + g2[0] * s
		var gs: float = g2[1] * s
		var gy := p.y - 58 * s
		poly(PackedVector2Array([Vector2(gx - 7 * gs, gy - 20 * gs), Vector2(gx - 5 * gs, gy - 20 * gs), Vector2(gx - 5 * gs, gy), Vector2(gx - 7 * gs, gy)]), c)
		poly(PackedVector2Array([Vector2(gx + 5 * gs, gy - 16 * gs), Vector2(gx + 7 * gs, gy - 16 * gs), Vector2(gx + 7 * gs, gy), Vector2(gx + 5 * gs, gy)]), c)
		poly(PackedVector2Array([Vector2(gx - 10 * gs, gy - 22 * gs), Vector2(gx + 9 * gs, gy - 21 * gs), Vector2(gx + 9 * gs, gy - 19 * gs), Vector2(gx - 10 * gs, gy - 20 * gs)]), c)
	# pins accrochés
	for i in 7:
		var q := p + Vector2(r(-50, 30), r(-48, -6)) * s
		tache(q, r(4, 7) * s, r(2, 3) * s, Color("#3f4a3c").lerp(voile, k), 0.3, 9)
