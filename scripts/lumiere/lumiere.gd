# La lumière du Potager : portage EXACT de Lights (src/game/daylight.js du jeu JS) sur la scène de la zone 1.
# Calques, dans l'ordre du JS :
#   fond (CanvasLayer -1) : ciel → [ciel de nuit, soleil bas, étoiles, lune] → plans (teintés la nuit) → voiles du
#                           jour (× jour) → brumes du matin ;
#   monde : tranches, objets (ryō, lanterne de sauvegarde), ombre, ninja, premier plan — avec la nuit du monde
#           (shader nuit_monde : ombre percée de flaques de lumière) ;
#   étalonnage (CanvasLayer 2, « produit ») → calque de lumière (CanvasLayer 3, « écran ») → vignette (4).
# Les données (rais, lune, étoiles, poussières, brumes, sources) viennent de l'export du vrai code JS.
class_name Lumiere
extends Node

const THEME := {
	"sun": Vector2(0.06, -0.06), "haze": Color8(204, 219, 245), "hazeK": 0.26, "deep": Color8(43, 77, 158), "deepK": 0.3,
	"sunCol": Color8(255, 226, 170), "sunK": 0.24, "raysK": 0.2, "mote": Color8(255, 244, 214),
}
const W := 448.0
const H := 252.0

var cycle := CycleJour.new()
var jeu: Node                  # la scène (jeu_potager.gd) : camera, kage, temps
var d: Dictionary              # potager.json → lumiere
var dossier: String
var vitesse := 1.0             # avance rapide (panneau de test)
var qualite := 2               # 2 : tout ; 1 : sans les rais ; 0 : ni rais ni poussières (comme le JS)
var lumieres_godot := false    # étape 3b : de vraies lumières 2D remplacent la nuit peinte et les halos
var lanternes_allumees := false
var halo_godot := 0.0           # étape 3b : halo des lanternes allumées (calque « écran »), force

var mat_nuit := ShaderMaterial.new()
var mat_plans := ShaderMaterial.new()
var ciel_nuit: ColorRect
var etoiles: Node2D
var lune: Sprite2D
var brumes_fond: Node2D
var objets: Node2D
var etalonnage: ColorRect
var calque: Node2D             # le calque de lumière, dessiné dans un SubViewport
var vue: SubViewport
var vignette: ColorRect
var tex_rais: Texture2D
var grad_rond: GradientTexture2D       # radial blanc 1 → 0
var grad_brume: GradientTexture2D      # 1 → 0,55 (55 %) → 0
var grad_bas: GradientTexture2D        # soleil bas : 1 → 0,357 (30 %) → 0
var grad_halo: GradientTexture2D       # halos des lanternes : 3 couleurs

# état calculé à chaque image (lu par les dessins)
var n := 0.0
var dk := 0.0
var jour := 1.0
var soleil = null              # {x, y, k, core, glow, hot, dawn}
var sources: Array = []        # {x, y, k, r} en coordonnées du monde
var pieces: Array = []         # {x, y, prise}
var fond_noeud: Node           # (le paysage : il peut sortir de la scène, posé dans la fenêtre, jeu_potager.gd)
var cam := Vector2.ZERO        # caméra exacte
var camr := Vector2.ZERO       # caméra arrondie (le monde)

static func grad(points: Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(points.map(func(p): return p[0]))
	g.colors = PackedColorArray(points.map(func(p): return p[1]))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 128
	t.height = 128
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

func installer(scene: Node, donnees: Dictionary, dos: String) -> void:
	jeu = scene
	d = donnees
	dossier = dos
	mat_nuit.shader = load("res://shaders/lumiere/nuit_monde.gdshader")
	mat_plans.shader = load("res://shaders/lumiere/teinte_plans.gdshader")
	tex_rais = load(dos + d.rais)
	grad_rond = grad([[0.0, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0)]])
	grad_brume = grad([[0.0, Color(1, 1, 1, 1)], [0.55, Color(1, 1, 1, 0.55)], [1.0, Color(1, 1, 1, 0)]])
	grad_bas = grad([[0.0, Color(1, 1, 1, 1)], [0.3, Color(1, 1, 1, 0.1 / 0.28)], [1.0, Color(1, 1, 1, 0)]])
	grad_halo = grad([[0.0, Color8(255, 190, 110, 255)], [0.35, Color(1.0, 160 / 255.0, 80 / 255.0, 0.45)], [1.0, Color(1.0, 150 / 255.0, 70 / 255.0, 0.0)]])
	var fin: float = scene.level.width
	for c in d.coins:
		if c.x < fin:
			pieces.append({"x": c.x, "y": c.y, "prise": false})
	fond_noeud = scene.get_node("Fond")
	_fond(fond_noeud)
	_monde(scene)
	_calques(scene)

# ---------------------------------------------------------------- installation ------------------------------------

func _fond(fond: Node) -> void:
	# ciel de nuit et soleil bas, étoiles, lune : juste après le ciel du jour
	var ciel := fond.get_node("Ciel")
	ciel_nuit = ColorRect.new()
	ciel_nuit.name = "CielNuit"
	ciel_nuit.size = Vector2(W, H)
	ciel_nuit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lumiere/ciel_nuit.gdshader")
	ciel_nuit.material = m
	etoiles = _dessin("Etoiles", _dessiner_etoiles)
	lune = Sprite2D.new()
	lune.name = "Lune"
	lune.centered = false
	lune.texture = load(dossier + d.lune)
	var i := ciel.get_index()
	for nd in [ciel_nuit, etoiles, lune]:
		fond.add_child(nd)
		i += 1
		fond.move_child(nd, i)
	# les plans (nuages, oiseaux, chaînes, fumées, haie) : teintés la nuit, au matin, au soir
	for c in fond.get_children():
		if c in [ciel, ciel_nuit, etoiles, lune] or (c.get("role") == "voiles"):
			continue
		_teindre(c)
	# brumes basses du matin (sur le fond), après les voiles du jour
	brumes_fond = _dessin("BrumesMatin", _dessiner_brumes_fond)
	fond.add_child(brumes_fond)

func _teindre(n2: Node) -> void:
	if n2 is CanvasItem:
		n2.material = mat_plans
	for c in n2.get_children():
		if c is CanvasItem:
			c.use_parent_material = true

func _monde(scene: Node) -> void:
	# ryō et lanterne de sauvegarde (drawProps du JS), dessinés après le terrain arrière
	objets = _dessin("Objets", _dessiner_objets)
	scene.add_child(objets)
	scene.move_child(objets, scene.get_node("Caisses").get_index() + 1)
	# la nuit du monde : sur tout ce qui est peint dans le monde
	for chemin in ["Arriere", "Avant", "Caisses", "Ombre", "Objets", "Fx"]:
		var nd := scene.get_node(chemin)
		nd.material = mat_nuit
		for c in nd.get_children():
			c.use_parent_material = true
	for c in scene.get_children():
		if c.name.begins_with("Colline"):
			c.material = mat_nuit
	scene.get_node("Ninja/Sprite").material = mat_nuit
	var fore := scene.get_node("PremierPlan/Fore")
	fore.material = mat_nuit
	for c in fore.get_children():
		c.use_parent_material = true

func _calques(scene: Node) -> void:
	# étalonnage (« produit »)
	var l2 := CanvasLayer.new()
	l2.name = "Etalonnage"
	l2.layer = 2
	scene.add_child(l2)
	etalonnage = _plein("res://shaders/lumiere/etalonnage.gdshader")
	l2.add_child(etalonnage)
	# calque de lumière : dessiné dans un SubViewport à la taille de l'image, posé en « écran »
	vue = SubViewport.new()
	vue.name = "VueLumiere"
	vue.size = Vector2i(int(W), int(H))
	vue.transparent_bg = true
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vue.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	calque = _dessin("CalqueLumiere", _dessiner_calque)
	vue.add_child(calque)
	add_child(vue)
	var l3 := CanvasLayer.new()
	l3.name = "Lumiere"
	l3.layer = 3
	scene.add_child(l3)
	var ecran := _plein("res://shaders/lumiere/ecran.gdshader")
	(ecran.material as ShaderMaterial).set_shader_parameter("calque", vue.get_texture())
	l3.add_child(ecran)
	l3.visible = not "--sans-calque" in OS.get_cmdline_user_args()     # (essais)
	var l4 := CanvasLayer.new()
	l4.name = "Vignette"
	l4.layer = 4
	scene.add_child(l4)
	vignette = _plein("res://shaders/lumiere/vignette.gdshader")
	l4.add_child(vignette)
	scene.get_node("Interface").layer = 6

func _plein(shader: String) -> ColorRect:
	var r := ColorRect.new()
	r.size = Vector2(W, H)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	r.material = m
	return r

func _dessin(nom: String, f: Callable) -> Node2D:
	var nd := Node2D.new()
	nd.name = nom
	nd.set_script(load("res://scripts/lumiere/dessin_lumiere.gd"))
	nd.fonction = f
	return nd

# ---------------------------------------------------------------- chaque image ------------------------------------

func pas(dt: float) -> void:
	cycle.update(dt * vitesse)
	# les ryō ramassés (takeCoins de level.js)
	var b: Array = jeu.kage.box()
	for p in pieces:
		if not p.prise and b[0] < p.x + 4 and b[0] + b[2] > p.x - 4 and b[1] < p.y + 5 and b[1] + b[3] > p.y - 5:
			p.prise = true

## Le soleil bas du matin et du soir (lowSun) : place en pixels de l'image, couleur, force.
func soleil_bas():
	var dw := cycle.dawn()
	var ev := cycle.eve()
	if dw < 0.01 and ev < 0.01:
		return null
	if dw >= ev:
		var p := cycle.sunrise()
		return {"x": W * 0.13, "y": H * (0.4 - 0.26 * p), "k": dw, "core": Color8(255, 236, 186), "glow": Color8(255, 150, 64), "hot": 1.0, "dawn": true}
	var s := cycle.sunset()
	return {"x": W * 0.56, "y": H * (0.06 + 0.56 * s), "k": ev,
		"core": _mixc(Color8(255, 236, 188), Color8(255, 150, 92), s), "glow": _mixc(Color8(255, 196, 110), Color8(242, 104, 64), s),
		"hot": 1.0 - 0.55 * s, "dawn": false}

## mixC du JS : mélange arrondi à l'entier sur 0…255.
static func _mixc(a: Color, b: Color, k: float) -> Color:
	return Color8(roundi(a.r8 + (b.r8 - a.r8) * k), roundi(a.g8 + (b.g8 - a.g8) * k), roundi(a.b8 + (b.b8 - a.b8) * k))

func _process(_delta: float) -> void:
	if jeu == null:
		return
	cam = jeu.camera.cam
	camr = Vector2(Ninja.rnd(cam.x), Ninja.rnd(cam.y))
	n = cycle.night()
	dk = cycle.dusk()
	soleil = soleil_bas()
	jour = (1.0 - n) * (1.0 - 0.85 * dk)
	var time: float = jeu.temps
	# sources de lumière (lightSources de main.js)
	sources.clear()
	for c in d.checkpoints:
		sources.append({"x": c.x, "y": c.y - 28.0, "k": 1.0 if lanternes_allumees else 0.5, "r": 1.0})
	for s in d.sources_fixes:
		sources.append(s)
	for p in pieces:
		if not p.prise:
			sources.append({"x": p.x, "y": p.y, "k": 0.3, "r": 0.32})
	# --- le fond ---
	var nuit_ou_soleil := n >= 0.01 or soleil != null
	var mc := ciel_nuit.material as ShaderMaterial
	mc.set_shader_parameter("nuit", n if nuit_ou_soleil else 0.0)
	if soleil != null:
		var s: Dictionary = soleil
		var sset := 0.0 if s.dawn else cycle.sunset()
		mc.set_shader_parameter("soleil_a", s.k)
		mc.set_shader_parameter("soleil", Vector2(s.x, s.y))
		mc.set_shader_parameter("chaud", s.hot)
		mc.set_shader_parameter("haut", Color8(150, 140, 205) if s.dawn else _mixc(Color8(120, 110, 190), Color8(70, 52, 120), sset))
		mc.set_shader_parameter("milieu", Color8(255, 196, 176) if s.dawn else _mixc(Color8(255, 182, 130), Color8(228, 110, 96), sset))
		mc.set_shader_parameter("bas", Color8(255, 214, 150) if s.dawn else _mixc(Color8(255, 196, 110), Color8(255, 132, 70), sset))
		mc.set_shader_parameter("coeur", s.core)
		mc.set_shader_parameter("halo", s.glow)
	else:
		mc.set_shader_parameter("soleil_a", 0.0)
	lune.visible = nuit_ou_soleil and n > 0.0
	lune.modulate.a = minf(1.0, n * 1.2)
	var o: float = d.lune_o
	lune.position = Vector2(Ninja.rnd(W * 0.74 - cam.x * 0.003) - o, Ninja.rnd(H * (0.46 - 0.3 * n)) - o)
	mat_plans.set_shader_parameter("a_nuit", 0.68 * pow(n, 1.6) if nuit_ou_soleil else 0.0)
	if soleil != null:
		mat_plans.set_shader_parameter("a_rose", 0.2 * soleil.k * soleil.hot)
		mat_plans.set_shader_parameter("rose", Color("#ffa98a") if soleil.dawn else Color("#ff8a5c"))
	else:
		mat_plans.set_shader_parameter("a_rose", 0.0)
	fond_noeud.jour = jour
	# --- la nuit du monde ---
	mat_nuit.set_shader_parameter("nuit", 0.0 if lumieres_godot else n)
	mat_nuit.set_shader_parameter("sombre", 0.66 * pow(n, 1.6))
	var arr := PackedVector4Array()
	for s in sources:
		var x: float = s.x - camr.x
		var y: float = s.y - camr.y
		var R: float = 52.0 * s.r
		if x < -R or x > W + R or y < -R or y > H + R or arr.size() >= 48:
			continue
		var fl := 0.93 + 0.07 * sin(cycle.t * 7.0 + s.x)
		arr.append(Vector4(x, y, R, s.k * fl))
	mat_nuit.set_shader_parameter("nb", arr.size())
	if arr.size() > 0:
		mat_nuit.set_shader_parameter("sources", arr)
	jeu.get_node("Ombre").nuit = n
	# --- étalonnage ---
	var dw := cycle.dawn()
	var ev := cycle.eve()
	etalonnage.visible = dw > 0.01 or ev > 0.01
	if etalonnage.visible:
		var top: Color
		var low: Color
		var k: float
		if dw >= ev:
			top = Color8(255, 238, 230); low = Color8(255, 214, 162); k = dw
		else:
			var s := cycle.sunset()
			top = _mixc(Color8(255, 232, 214), Color8(168, 140, 200), s * s); low = _mixc(Color8(255, 204, 146), Color8(214, 128, 104), s); k = ev
		var em := etalonnage.material as ShaderMaterial
		em.set_shader_parameter("haut", _mixc(Color.WHITE, top, k))
		em.set_shader_parameter("bas", _mixc(Color.WHITE, low, k))
	for nd in [etoiles, brumes_fond, objets, calque]:
		nd.queue_redraw()

# ---------------------------------------------------------------- les dessins -------------------------------------

func _dessiner_etoiles(ci: CanvasItem) -> void:
	if n <= 0.0:
		return
	var time: float = jeu.temps
	for s in d.etoiles:
		var a: float = n * (0.35 + 0.65 * s.b) * (0.55 + 0.45 * sin(time * (1.1 + s.b) + s.p))
		if a < 0.05:
			continue
		var x := Ninja.rnd(fposmod(s.x * W - cam.x * 0.004, W))
		var y := Ninja.rnd(s.y * H)
		var col := Color("#fff6dc") if s.big else Color("#dfe6ff")
		ci.draw_rect(Rect2(x, y, 1, 1), Color(col, minf(1.0, a)))
		if s.big and a > 0.6:
			ci.draw_rect(Rect2(x - 1, y, 3, 1), Color(col, a * 0.35))
			ci.draw_rect(Rect2(x, y - 1, 1, 3), Color(col, a * 0.35))

## drawMists : nappes de brume (ellipses aplaties à 12 %), qui dérivent.
func brumes(ci: CanvasItem, camx: float, time: float, col: Color, y0: float, y1: float, f: float, alpha: float) -> void:
	if alpha < 0.01:
		return
	for m in d.brumes:
		var span := W * 1.8
		var mw: float = W * m.w
		var x := fposmod(m.x * span - camx * f + time * 2.2 * m.s, span) - mw * 0.4
		var y: float = y0 + (y1 - y0) * m.y + sin(time * 0.2 * m.s + m.p) * 2.0
		var a: float = alpha * (0.55 + 0.45 * sin(time * 0.13 * m.s + m.p))
		ci.draw_texture_rect(grad_brume, Rect2(x - mw / 2.0, y - mw / 2.0 * 0.12, mw, mw * 0.12), false, Color(col, a))

func _dessiner_brumes_fond(ci: CanvasItem) -> void:
	if soleil == null:
		return
	var time: float = jeu.temps
	var a: float = soleil.k
	if soleil.dawn:
		brumes(ci, cam.x, time, Color8(255, 218, 190), H * 0.5, H * 0.6, 0.12, 0.42 * a)
		brumes(ci, cam.x + 300.0, time * 0.8, Color8(255, 230, 210), H * 0.64, H * 0.74, 0.3, 0.34 * a)
	else:
		brumes(ci, cam.x, time, Color8(255, 176, 150), H * 0.44, H * 0.56, 0.1, 0.3 * a * (1.0 - cycle.sunset() * 0.6))

func _dessiner_objets(ci: CanvasItem) -> void:
	var time: float = jeu.temps
	# fumée des fermes (Live.smoke de live.js : 7 bouffées qui montent, grossissent et s'effacent)
	for m in d.get("maisons", []):
		if absf(m.x - camr.x - W * 0.5) > W * 0.5 + 60:
			continue
		for i in 7:
			var t := fmod(time * 0.35 + i / 7.0, 1.0)
			var px: float = m.x + sin(t * 5 + i) * 3 + t * 10
			var py: float = m.y - t * 40
			var s := 2.0 + roundf(t * 4)
			ci.draw_rect(Rect2(Ninja.rnd(px), Ninja.rnd(py), s, s), Color("#eef0ec", 0.55 * (1 - t)))
	# ryō : petite pièce d'or percée d'un trou carré, qui tourne
	for p in pieces:
		if p.prise:
			continue
		var cy: float = p.y + sin(time * 3.0 + p.x) * 1.2
		var sx := Ninja.rnd(p.x)
		var sy := Ninja.rnd(cy - camr.y) + camr.y
		var w: int = [3, 2, 1, 2][int(floor(time * 6.0 + p.x / 16.0)) % 4]
		ci.draw_rect(Rect2(sx - w - 1, sy - 4, w * 2 + 2, 8), Color("#7a5a1c"))
		ci.draw_rect(Rect2(sx - w, sy - 3, w * 2, 6), Color("#e8b93c"))
		ci.draw_rect(Rect2(sx - w, sy - 3, 1, 3), Color("#f7dc84"))
		if w > 1:
			ci.draw_rect(Rect2(sx - 1, sy - 1, 2, 2), Color("#7a5a1c"))
	# lanternes de sauvegarde (andon sur poteau) ; allumées : la lueur peinte du JS (lit)
	var lit := lanternes_allumees
	for c in d.checkpoints:
		var sx: float = c.x
		var sy: float = c.y
		if lit and not lumieres_godot:
			var glow := 0.75 + 0.25 * sin(time * 4.0)
			var rr := 22
			while rr > 4:
				ci.draw_rect(Rect2(sx - rr, sy - 30 - rr * 0.8, rr * 2 + 1, rr * 1.6), Color(1.0, 200 / 255.0, 110 / 255.0, (0.035 + (22 - rr) * 0.004) * glow))
				rr -= 4
		var papier := "#f6d27a" if lit else "#b8ad92"
		var clair := "#fff1c4" if lit else "#d6cdb6"
		var filet := "#e09a3c" if lit else "#8f8672"
		for r in [[-1, -22, 3, 22, "#4a3220"], [-1, -22, 1, 22, "#6b4a2b"], [-4, -2, 9, 2, "#3a2c22"], [-4, -33, 9, 11, papier],
				[-3, -32, 3, 9, clair], [-4, -29, 9, 1, filet], [-4, -25, 9, 1, filet], [-4, -34, 9, 1, "#2a2420"],
				[-4, -22, 9, 1, "#2a2420"], [-6, -36, 13, 2, "#3a3f4f"], [-4, -38, 9, 2, "#3a3f4f"], [0, -40, 1, 2, "#3a3f4f"]]:
			ci.draw_rect(Rect2(sx + r[0], sy + r[1], r[2], r[3]), Color(r[4]))

func _dessiner_calque(ci: CanvasItem) -> void:
	var time: float = jeu.temps
	# le soleil de midi et ses rais (accrochés au ciel)
	if jour > 0.01:
		var sx: float = THEME.sun.x * W
		var sy: float = THEME.sun.y * H
		var R := maxf(W, H) * 0.85
		ci.draw_texture_rect(grad_rond, Rect2(sx - R, sy - R, R * 2, R * 2), false, Color(THEME.sunCol, THEME.sunK * jour))
		if qualite >= 2:
			ci.draw_texture_rect(tex_rais, Rect2(0, 0, W, H), false, Color(1, 1, 1, THEME.raysK * jour * (0.8 + 0.2 * sin(time * 0.35))))
	# le soleil bas
	if soleil != null:
		var a: float = soleil.k * soleil.hot
		var R := maxf(W, H) * 0.6
		ci.draw_texture_rect(grad_bas, Rect2(soleil.x - R, soleil.y - R, R * 2, R * 2), false, Color(soleil.glow, 0.28 * a))
		if soleil.dawn:
			brumes(ci, camr.x + 700.0, time, Color8(255, 200, 150), H * 0.74, H * 0.86, 0.9, 0.14 * soleil.k)
	# étape 3b : la lueur de la flamme des lanternes allumées, posée en « écran » (la nuit du monde ne l'éteint pas)
	if lumieres_godot and lanternes_allumees:
		for c in d.checkpoints:
			var x: float = c.x - camr.x
			var y: float = c.y - 28.0 - camr.y
			var fl := 0.9 + 0.1 * sin(time * 6.3 + c.x * 0.1) * sin(time * 3.1 + c.y)
			for k in 2:
				var R := 46.0 if k == 0 else 14.0
				ci.draw_texture_rect(grad_halo, Rect2(x - R, y - R, R * 2, R * 2), false, Color(1, 1, 1, halo_godot * fl * (0.55 if k == 0 else 1.0) * (0.3 + 0.7 * n)))
	# halos des lanternes (étape 3b : remplacés par les PointLight2D)
	for s in ([] if lumieres_godot else sources):
		var x: float = s.x - camr.x
		var y: float = s.y - camr.y
		var R: float = (18.0 + 18.0 * n) * s.r * 1.6
		if x < -R or x > W + R or y < -R or y > H + R:
			continue
		var fl := 0.9 + 0.1 * sin(time * 6.3 + s.x * 0.1) * sin(time * 3.1 + s.y)
		var a: float = (0.2 + 0.34 * n) * s.k * fl
		ci.draw_texture_rect(grad_halo, Rect2(x - R, y - R, R * 2, R * 2), false, Color(1, 1, 1, a))
	# poussières dorées le jour, lucioles la nuit (au pixel, avec un petit halo)
	if qualite >= 1:
		for m in d.poussieres:
			var x := Ninja.rnd(fposmod(m.x * W * 1.3 - camr.x * m.f + sin(time * 0.3 * m.s + m.p) * 14.0 + time * 3.0 * m.s, W))
			var y := Ninja.rnd(m.y * H + sin(time * 0.5 * m.s + m.p * 2.0) * 8.0 - fmod(camr.y * m.f * 0.2, 20.0))
			var tw := 0.5 + 0.5 * sin(time * (2.2 if n > 0.5 else 1.2) * m.s + m.p)
			var a: float = (jour * 0.45 + n * 0.85) * tw
			if a < 0.05:
				continue
			var col: Color = Color8(220, 255, 140) if n > 0.5 else THEME.mote
			ci.draw_rect(Rect2(x - 2, y - 2, 5, 5), Color(col, a * 0.25))
			ci.draw_rect(Rect2(x, y, 1, 1), Color(col, a))
