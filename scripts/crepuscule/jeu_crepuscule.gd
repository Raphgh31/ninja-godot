# « Crépuscule au hameau » : essai du style lisse et peint (d'après l'image de référence de Raph), jouable avec
# le ninja de l'étape 1 (même physique, mêmes commandes). Tout le décor est peint en code au lancement :
#   - fond (CanvasLayer -1) : ciel, nuages, oiseaux, deux chaînes de montagnes, le piton aux ruines, brumes,
#     collines boisées, hameau lointain (shaders + Peintre, en parallaxe) ;
#   - monde : sol, maisons, cerisiers, puits, bûches, clôtures, lanterne, pétales, poussières, lumières 2D ;
#   - premier plan (CanvasLayer 1) : herbes sombres ; finition (CanvasLayer 2) : étalonnage, rais, vignette, grain.
# Rendu à la résolution de la fenêtre (mode « canvas_items »), le monde gardant ses unités de 448 × 252.
extends "res://scripts/jeu.gd"

const G := 224.0            # le sol (rangée 14)
const LARGEUR := 1344.0

var fond: CanvasLayer
var couches: Array = []         # couches cuites : {sprite, fx, fy, derive, boucle}
var k_cuisson := 3.0            # pixels de texture par unité de jeu
var cuisson_en_cours := true    # (jeu.gd attend la fin de la cuisson avant de mesurer)
var voile: ColorRect            # fondu d'ouverture : cache la cuisson

func _enter_tree() -> void:
	var w := get_tree().root
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	w.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR

func _exit_tree() -> void:
	var w := get_tree().root
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	w.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
	w.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST

func _brancher_decor() -> void:
	ninja.arrondi = false
	camera.arrondi = false
	ninja.sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST     # le ninja reste en pixels nets
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ninja_crepuscule.gdshader")
	ninja.sprite.material = mat
	$Interface.layer = 3
	_fond()
	_monde()
	_premier_plan()
	if not "--sans-finition" in OS.get_cmdline_user_args():
		_finition()
	if "--sans-lumieres" in OS.get_cmdline_user_args():
		for l in find_children("*", "Light2D", true, false):
			l.queue_free()
	if "--sans-particules" in OS.get_cmdline_user_args():
		for p in find_children("*", "CPUParticles2D", true, false):
			p.queue_free()

func _process(d: float) -> void:
	super(d)
	for c in couches:
		var s: float = camera.cam.x * c.fx
		if c.derive > 0.0:
			s += fposmod(temps * c.derive, c.boucle)
		c.sprite.position = c.get("origine", Vector2.ZERO) + Vector2(-s, -camera.cam.y * c.fy)
	(ninja.sprite.material as ShaderMaterial).set_shader_parameter("sens", float(kage.facing))

# ---------------------------------------------------------------- outils ------------------------------------------

func plein_ecran(shader: String, params: Dictionary, parent: Node) -> ColorRect:
	var r := ColorRect.new()
	r.size = Vector2(448, 252)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	for k in params:
		m.set_shader_parameter(k, params[k])
	r.material = m
	parent.add_child(r)
	return r

## Une couche du paysage CUITE : le shader est rendu une seule fois (SubViewport) dans une longue bande à la
## résolution de l'écran, qu'on fait ensuite glisser. Le calculer à chaque image coûtait 5 images/s sur ce PC.
## derive : dérive lente (unités/s) des nuages et des brumes, sur une bande plus longue qui boucle.
func couche(shader: String, params: Dictionary, parent: Node, fx: float, fy: float, derive := 0.0) -> Sprite2D:
	var boucle := 1200.0 if derive > 0.0 else 0.0
	var largeur := ceilf(448.0 + LARGEUR * fx + boucle + 2.0)
	var vp := SubViewport.new()
	vp.size = Vector2i(int(largeur * k_cuisson), int(252 * k_cuisson))
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var r := ColorRect.new()
	r.size = Vector2(vp.size)
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	for cle in params:
		m.set_shader_parameter(cle, params[cle])
	m.set_shader_parameter("taille", Vector2(largeur, 252.0))
	m.set_shader_parameter("cam", Vector2.ZERO)
	m.set_shader_parameter("cam_x", 0.0)
	m.set_shader_parameter("vitesse", 0.0)
	r.material = m
	vp.add_child(r)
	add_child(vp)
	var s := Sprite2D.new()
	s.centered = false
	s.scale = Vector2.ONE / k_cuisson
	parent.add_child(s)
	couches.append({"sprite": s, "vp": vp, "fx": fx, "fy": fy, "derive": derive, "boucle": boucle})
	return s

## Un dessin du Peintre CUIT : peint une seule fois dans un SubViewport (de x0 à x0 + largeur, 0 à hauteur), puis
## affiché comme une image. Des milliers de traits redessinés à chaque image coûtaient trop cher à la carte
## graphique de ce PC (comme les tranches peintes une fois du jeu JS). fx, fy : parallaxe (1 : dans le monde).
func peint_cuit(nom: String, f: Callable, parent: Node, graine: int, x0: float, largeur: float, hauteur := 270.0, fx := 1.0, fy := 1.0) -> Sprite2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(int(largeur * k_cuisson), int(hauteur * k_cuisson))
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	var d := DessinPeint.new()
	d.fonction = f
	d.graine = graine
	vp.add_child(d)
	add_child(vp)
	vp.canvas_transform = Transform2D(0.0, Vector2(k_cuisson, k_cuisson), 0.0, Vector2(-x0 * k_cuisson, 0.0))
	var s := Sprite2D.new()
	s.name = nom
	s.centered = false
	s.scale = Vector2.ONE / k_cuisson
	s.position = Vector2(x0, 0.0)
	parent.add_child(s)
	var c := {"sprite": s, "vp": vp, "fx": fx, "fy": fy, "derive": 0.0, "boucle": 0.0, "origine": Vector2(x0, 0.0)}
	if fx == 1.0 and fy == 1.0:
		c.fx = 0.0     # (dans le monde : la caméra s'en charge, l'image ne bouge pas)
		c.fy = 0.0
	couches.append(c)
	return s

## Récupère les bandes cuites (une image après leur création), puis libère les SubViewport et ouvre l'image.
func _cuire() -> void:
	var t0 := Time.get_ticks_msec()
	var noir := CanvasLayer.new()
	noir.layer = 10
	voile = ColorRect.new()
	voile.color = Color("#120f16")
	voile.size = Vector2(448, 252)
	noir.add_child(voile)
	add_child(noir)
	await RenderingServer.frame_post_draw
	for c in couches:
		if c.vp:
			c.sprite.texture = ImageTexture.create_from_image(c.vp.get_texture().get_image())
			c.vp.queue_free()
			c.vp = null
	print("cuisson du décor : %d couches en %d ms" % [couches.size(), Time.get_ticks_msec() - t0])
	cuisson_en_cours = false
	create_tween().tween_property(voile, "color:a", 0.0, 0.8)

func peint(nom: String, f: Callable, parent: Node, graine: int, fx := 1.0, fy := 1.0, origine := Vector2.ZERO) -> DessinPeint:
	var d := DessinPeint.new()
	d.name = nom
	d.fonction = f
	d.graine = graine
	d.fx = fx
	d.fy = fy
	d.origine = origine
	d.camera = camera
	parent.add_child(d)
	return d

# ---------------------------------------------------------------- le fond -----------------------------------------

func _fond() -> void:
	fond = CanvasLayer.new()
	fond.name = "FondPeint"
	fond.layer = -1
	add_child(fond)
	# k : la résolution de la fenêtre (3 pixels par unité en 1344 × 756 ; plus en plein écran)
	k_cuisson = clampf(ceilf(get_tree().root.size.y / 252.0), 2.0, 4.0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--k="):
			k_cuisson = float(a.substr(4))
	couche("res://shaders/ciel.gdshader", {}, fond, 0.0, 0.0)
	couche("res://shaders/nuages.gdshader", {"bande_y": 0.12, "bande_h": 0.24, "echelle": Vector2(0.017, 0.027),
		"couverture": 0.57, "droite": 1.0, "graine": 3.0, "opacite": 0.97}, fond, 0.02, 0.0, 1.2)
	couche("res://shaders/nuages.gdshader", {"bande_y": 0.27, "bande_h": 0.05, "echelle": Vector2(0.012, 0.1),
		"couverture": 0.5, "graine": 11.0, "opacite": 0.85}, fond, 0.02, 0.0, 2.0)
	var oiseaux := peint("Oiseaux", _oiseaux, fond, 5, 0.0, 0.0)
	oiseaux.anime = true
	couche("res://shaders/chaine.gdshader", {"base": 182.0, "amp": 150.0, "freq": 0.0075,
		"net": 0.85, "pics": 1.0, "graine": 2.0, "ligne_neige": 0.4, "lointain": 0.1, "pied": 0.6, "pied_h": 45.0,
		"ombre": Color("#5d5677"), "lumiere": Color("#efc9b4"), "brume": Color("#cdb9bf")}, fond, 0.035, 0.04)
	couche("res://shaders/nuages.gdshader", {"bande_y": 0.56, "bande_h": 0.04, "echelle": Vector2(0.015, 0.12),
		"couverture": 0.45, "graine": 21.0, "opacite": 0.8, "lumiere": Color("#f6e4d6")}, fond, 0.06, 0.0, 3.0)
	couche("res://shaders/chaine.gdshader", {"base": 198.0, "amp": 78.0, "freq": 0.011,
		"net": 0.6, "pics": 0.7, "graine": 9.0, "lointain": 0.12, "pied": 0.75, "pied_h": 34.0,
		"ombre": Color("#5c5468"), "lumiere": Color("#b8a2a0"), "brume": Color("#d2c2c4")}, fond, 0.1, 0.1)
	peint_cuit("Ruines", func(p): p.ruines(Vector2(318, 196), 1.05, Color("#b9a9b4"), 0.36), fond, 7, 180.0, 300.0, 252.0, 0.12, 0.1)
	couche("res://shaders/brume.gdshader", {"centre": 186.0, "epaisseur": 22.0, "couleur": Color("#e4d6d2"), "force": 0.7}, fond, 0.14, 0.0, 2.0)
	couche("res://shaders/chaine.gdshader", {"base": 210.0, "amp": 26.0, "freq": 0.011,
		"net": 0.15, "graine": 4.0, "arbres": 0.85, "taille_arbre": 7.5, "lointain": 0.28, "pied": 0.55, "pied_h": 22.0,
		"ombre": Color("#4f5649"), "lumiere": Color("#a7a27a"), "brume": Color("#cbbcbe")}, fond, 0.28, 0.25)
	peint_cuit("Hameau", _hameau, fond, 13, 0.0, 720.0, 252.0, 0.3, 0.25)
	couche("res://shaders/brume.gdshader", {"centre": 206.0, "epaisseur": 12.0, "couleur": Color("#ddd0cd"), "force": 0.5, "graine": 5.0}, fond, 0.4, 0.0, 3.0)
	couche("res://shaders/chaine.gdshader", {"base": 226.0, "amp": 18.0, "freq": 0.016,
		"net": 0.1, "graine": 14.0, "arbres": 1.0, "taille_arbre": 10.0, "lointain": 0.12, "pied": 0.35, "pied_h": 14.0,
		"ombre": Color("#384034"), "lumiere": Color("#7b7a52"), "brume": Color("#9c9290")}, fond, 0.55, 0.5)
	_cuire()
func _oiseaux(p: Peintre) -> void:
	var t := temps
	for f in 2:
		var x0 := fmod(70.0 + f * 40.0 + t * (3.0 + f), 560.0) - 40.0
		var y0 := 34.0 + f * 9.0 + sin(t * 0.4 + f) * 2.0
		for i in 3 + f * 2:
			var c := Vector2(x0 + i * 9.0 + sin(i * 1.7) * 3.0, y0 + i * 3.5 - (i % 2) * 5.0)
			var a := sin(t * 6.0 + i * 1.3) * 1.6
			var col := Color("#4a4255")
			p.ligne(c, c + Vector2(-3.2, -1.2 + a), col, 0.9)
			p.ligne(c, c + Vector2(3.2, -1.2 + a), col, 0.9)

func _hameau(p: Peintre) -> void:
	var voile := Color("#c7b8bc")
	for i in 14:
		var x := 30.0 + i * 46.0 + p.r(-10, 10)
		var y := 204.0 + p.r(-4, 3)
		if i % 3 == 1:
			p.maison_lointaine(Vector2(x, y), p.r(0.8, 1.1), voile, 0.4)
		else:
			p.arbre_rond(Vector2(x, y), p.r(0.8, 1.3), voile, 0.45)
		if i % 4 == 2:
			p.arbre_rond(Vector2(x + 14, y + 1), 1.1, voile, 0.42)

# ---------------------------------------------------------------- le monde ----------------------------------------

func _monde() -> void:
	var monde := Node2D.new()
	monde.name = "Monde"
	add_child(monde)
	move_child(monde, $Ombre.get_index())
	peint_cuit("Arriere", _peindre_arriere, monde, 101, -40.0, LARGEUR + 80.0, 270.0)
	# les pétales : chaque cerisier en laisse tomber (sa couronne, comme Peintre.cerisier), poussés par le vent
	for a in CERISIERS:
		var s: float = a[1]
		var lc := 56.0 * s
		var centre := Vector2(a[0] + 4.0 * s, G - 70.0 * s)
		monde.add_child(_petales(Rect2(centre - Vector2(lc, lc * 0.6), Vector2(lc * 2.0, lc * 1.2))))
	monde.add_child(_poussieres())
	# lumières chaudes : la fenêtre éclairée et la lanterne (Light2D de Godot)
	monde.add_child(_lumiere(Vector2(752, G - 20), Color("#ffb56a"), 1.3, 1.6))
	monde.add_child(_lumiere(Vector2(832, G - 22), Color("#ffc27a"), 1.6, 1.0))
	# préchauffage : une lumière presque éteinte près du départ, le temps de compiler la variante « éclairée » des
	# shaders pendant le chargement (sinon ~0,5 s d'à-coup quand la première lumière entre dans l'image)
	var chauffe := _lumiere(Vector2(kage.x, G - 20), Color.WHITE, 0.01, 1.0)
	monde.add_child(chauffe)
	get_tree().create_timer(0.6).timeout.connect(chauffe.queue_free)
	# le liseré doré du soleil sur l'herbe : une grande lumière rasante venue de la gauche
	var soleil := DirectionalLight2D.new()
	soleil.color = Color("#ffd2a0")
	soleil.energy = 0.12
	soleil.blend_mode = Light2D.BLEND_MODE_ADD
	monde.add_child(soleil)

const CERISIERS := [[205.0, 0.72], [445.0, 1.15], [935.0, 0.95], [1250.0, 0.8]]

func _peindre_arriere(p: Peintre) -> void:
	p.arbre_rond(Vector2(-6, G), 4.0, Color("#3c3a3a"), 0.0)
	p.maison(95.0, 104.0, G)
	p.cerisier(CERISIERS[0][0], G, CERISIERS[0][1])
	p.cloture(234.0, 282.0, G)
	p.buches(288.0, G)
	p.touffe(330.0, G, 9)
	p.cerisier(CERISIERS[1][0], G, CERISIERS[1][1])
	p.puits(560.0, G)
	p.paniers(612.0, G)
	p.maison(722.0, 112.0, G, 36.0, true)
	p.lanterne(832.0, G)
	p.touffe(850.0, G, 8)
	p.cerisier(CERISIERS[2][0], G, CERISIERS[2][1])
	p.maison(1065.0, 100.0, G)
	p.cloture(1128.0, 1196.0, G)
	p.cerisier(CERISIERS[3][0], G, CERISIERS[3][1])
	p.arbre_rond(Vector2(1350, G), 4.2, Color("#3c3a3a"), 0.0)
	p.sol(-20.0, LARGEUR + 20.0, G, 270.0)
	for x in [20, 180, 400, 520, 660, 880, 1010, 1180, 1300]:
		p.touffe(x + p.r(-10, 10), G, p.r(5, 9))

func _peindre_herbes(p: Peintre) -> void:
	for i in 40:
		var x := i * 52.0 + p.r(-12, 12)
		if i % 3 == 0:
			p.tache(Vector2(x, 262), p.r(14, 22), p.r(8, 14), Peintre.HERBE[0], 0.35, 12)
		p.touffe(x, 254.0, p.r(10, 26), true)

func _petale() -> Texture2D:
	var img := Image.create(7, 5, false, Image.FORMAT_RGBA8)
	for y in 5:
		for x in 7:
			var d := Vector2((x - 3.0) / 3.5, (y - 2.0) / 2.5).length()
			img.set_pixel(x, y, Color(1, 0.88, 0.9, clampf(1.2 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

func _petales(r: Rect2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = _petale()
	p.amount = int(r.size.x * 0.35)
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = r.size * Vector2(0.45, 0.35)
	p.position = r.get_center()
	p.direction = Vector2(1, 0.3)
	p.spread = 35.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector2(5.0, 7.0)
	p.angular_velocity_min = -160.0
	p.angular_velocity_max = 160.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.35
	p.scale_amount_max = 0.7
	p.damping_min = 1.0
	p.damping_max = 3.0
	var g := Gradient.new()
	g.set_color(0, Color("#f4b7c4"))
	g.set_color(1, Color("#fde3e6", 0.0))
	g.add_point(0.8, Color("#f7c8d1"))
	p.color_ramp = g
	p.color_initial_ramp = _rampe([Color("#e99aae"), Color("#fbd9de")])
	return p

func _rampe(c: Array) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, c[0])
	g.set_color(1, c[1])
	return g

func _poussieres() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	var img := Image.create(3, 3, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0.35))
	img.set_pixel(1, 1, Color(1, 1, 1, 1))
	p.texture = ImageTexture.create_from_image(img)
	p.amount = 140
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(LARGEUR / 2.0, 45.0)
	p.position = Vector2(LARGEUR / 2.0, G - 55.0)
	p.direction = Vector2(1, -0.2)
	p.spread = 180.0
	p.gravity = Vector2(1.5, -0.6)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.5
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.6
	var g := Gradient.new()
	g.set_color(0, Color("#ffd9a0", 0.0))
	g.add_point(0.3, Color("#ffe2b0", 0.7))
	g.add_point(0.7, Color("#ffd9a0", 0.5))
	g.set_color(1, Color("#ffd9a0", 0.0))
	p.color_ramp = g
	return p

func _lumiere(pos: Vector2, c: Color, energie: float, taille: float) -> PointLight2D:
	var l := PointLight2D.new()
	var gt := GradientTexture2D.new()
	gt.width = 128
	gt.height = 128
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = g
	l.texture = gt
	l.texture_scale = taille
	l.position = pos
	l.color = c
	l.energy = energie
	l.blend_mode = Light2D.BLEND_MODE_ADD
	return l

# ---------------------------------------------------------------- premier plan, finition --------------------------

func _premier_plan() -> void:
	var pp := CanvasLayer.new()
	pp.name = "PremierPlanPeint"
	pp.layer = 1
	add_child(pp)
	var herbes := peint_cuit("Herbes", _peindre_herbes, pp, 33, -30.0, 2200.0, 280.0, 1.25, 1.0)
	herbes.modulate = Color(0.55, 0.5, 0.58)

func _finition() -> void:
	var f := CanvasLayer.new()
	f.name = "Finition"
	f.layer = 2
	add_child(f)
	plein_ecran("res://shaders/finition.gdshader", {}, f)
