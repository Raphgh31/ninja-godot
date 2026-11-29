# Les particules que Godot ajoute (étape 3d), par-dessus les effets du JS (fx.gd, référence « A ») :
#   - ambiance, selon l'heure (CPUParticles2D, ou GPUParticles2D avec --particules-gpu) : poussières dorées le jour,
#     pétales et feuilles portés par le vent, brume basse qui se défait le matin, moucherons le soir, braises des
#     lanternes la nuit ;
#   - lucioles : certaines portent une vraie lumière (PointLight2D) qui éclaire le décor et le ninja ;
#   - le ninja : brins d'herbe soulevés à la course, poussière plus forte après une grande chute, traînée du dash
#     (images rémanentes), éclair de lumière sur la lame.
# Tout est au pixel (carrés de 1 ou 2 px, la grille de l'image de 448 × 252) ; ce qui est dans le monde est éclairé
# par la scène (teinte de l'heure, lanternes) ; ce qui luit (lucioles, braises) est sur un calque à part, non assombri.
# Variantes (planche 3d) : B sobre, C vivant, D généreux.
class_name Particules
extends Node2D

const REGLAGES := {
	"B": {"densite": 1.0, "lucioles": 10, "lucioles_lumiere": 3, "braises": 4, "remanence": 2, "herbes": 0, "reception": 0},
	"C": {"densite": 2.0, "lucioles": 22, "lucioles_lumiere": 4, "braises": 8, "remanence": 4, "herbes": 1, "reception": 1},
	"D": {"densite": 4.0, "lucioles": 40, "lucioles_lumiere": 10, "braises": 14, "remanence": 6, "herbes": 2, "reception": 2},
}
const W := 448.0
const H := 252.0

var jeu: Node
var lum: Lumiere
var v: Dictionary
var gpu := false
var lueurs: CanvasLayer          # ce qui luit : au-dessus du monde, sans la teinte de la nuit
var suit_camera: Array = []      # émetteurs qui couvrent la vue
var par_heure: Array = []        # [nœud, Callable → facteur 0..1]
var lucioles: Array = []         # Dictionary : x, y, vx, vy, p, lumiere
var dessin_lucioles: Node2D
var tex_luciole: GradientTexture2D
var remanences: Array = []       # [Sprite2D, âge]
var foyers: Array = []           # [PointLight2D, x] : feu dans l'âtre des fermes, la nuit
var _t_rem := 0.0
var _amorce := true       # (les émetteurs se remplissent une fois la caméra en place, pas autour de 0, 0)
var rng := RandomNumberGenerator.new()

func installer(scene: Node, l: Lumiere, variante: String, sur_gpu: bool) -> void:
	jeu = scene
	lum = l
	v = REGLAGES[variante]
	gpu = sur_gpu
	name = "Particules"
	scene.add_child(self)
	scene.move_child(self, scene.get_node("Fx").get_index())      # (sous les effets du ninja)
	lueurs = CanvasLayer.new()
	lueurs.name = "Lueurs"
	lueurs.layer = 1
	lueurs.follow_viewport_enabled = true
	scene.add_child(lueurs)
	var d: float = v.densite
	var c := lum.cycle
	# le jour : poussières dorées qui flottent sur place, chacune dans sa direction (pas de vent commun)
	_ambiance("Poussieres", roundi(30 * d), 6.0, ["#ffe9a8", "#f6d47a", "#fff3c4"], Vector2i(1, 1),
		{"vitesse": [0.5, 2.5], "direction": Vector2(0, -1), "ecart": 180.0, "gravite": Vector2.ZERO, "alpha": 1.0, "scintille": true},
		func(): return _jour())
	# pétales de cerisier et feuilles : seulement par rafales espacées (5 à 9 s), entrant par le bord, chacun sur
	# sa trajectoire (vitesse, freinage et courbure différents) : jamais un rideau qui tombe d'un seul mouvement
	for p in [["Petales", 14, ["#f7c6d0", "#e89bb0", "#fbe2e8", "#d77c98"], Vector2i(2, 2)], ["Feuilles", 5, ["#6aa84f", "#4f8a3c", "#9cc35a", "#c9b45a"], Vector2i(1, 1)]]:
		var r := _ambiance(p[0], roundi(p[1] * d), 6.0, p[2], p[3],
			{"vitesse": [14.0, 40.0], "direction": Vector2(1, 0.1), "ecart": 30.0, "gravite": Vector2(0, 7), "alpha": 1.0,
			"amorti": [1.0, 7.0], "courbe": 9.0, "dx": -W * 0.5 - 8, "etendue": Vector2(4, H * 0.42), "bande": [0.05, 0.9], "sans_avance": true},
			func(): return 1.0 - c.night())
		r.set_meta("rafale", {"debut": 1.0 + rng.randf() * 3.0, "fin": 0.0})
	# le matin : brume basse qui se défait (bande du bas de la vue, elle monte et s'efface)
	var brume := _ambiance("Brume", roundi(70 * d), 5.0, ["#e6edf3", "#d5e0ea"], Vector2i(2, 2),
		{"vitesse": [1.5, 4.0], "direction": Vector2(0.4, -1), "ecart": 50.0, "gravite": Vector2(0.6, -0.4), "alpha": 0.16,
		"bande": [0.62, 0.98]}, func(): return c.dawn())
	brume.z_index = 1
	# le soir : nuées de moucherons dans l'heure dorée, au-dessus des massifs
	var lv: Niveau = jeu.level
	var x := 120.0
	while x < lv.w * 16:
		var sol: float = jeu.sol_en(x)
		var m := _emetteur("Moucherons", maxi(2, roundi(5 * d)), 0.7, ["#2b2116", "#3a2c1c", "#ffd27a"], Vector2i(1, 1),
			{"vitesse": [6.0, 16.0], "direction": Vector2(1, 0), "ecart": 180.0, "gravite": Vector2.ZERO, "alpha": 1.0, "amorti": 18.0})
		m.position = Vector2(x, sol - 16)
		var nm := _fin(m)
		add_child(nm)
		par_heure.append([nm, func(): return c.eve() * (1.0 - c.night())])
		x += 170.0 / maxf(0.6, d)
	# la nuit : braises des lanternes (elles luisent : calque des lueurs)
	for cp in lum.d.checkpoints:
		var b := _emetteur("Braises", v.braises, 1.3, ["#fff3c4", "#ffd27a", "#ff9a3c", "#e0582c"], Vector2i(1, 1),
			{"vitesse": [5.0, 13.0], "direction": Vector2(0, -1), "ecart": 22.0, "gravite": Vector2(2, -5), "alpha": 1.0})
		b.position = Vector2(cp.x, cp.y - 27)
		var nb := _fin(b)
		lueurs.add_child(nb)
		par_heure.append([nb, func(): return c.night()])
	# lucioles
	tex_luciole = Lumiere.grad([[0.0, Color(1, 1, 1, 1)], [0.4, Color(1, 1, 1, 0.4)], [1.0, Color(1, 1, 1, 0)]])
	dessin_lucioles = Node2D.new()
	dessin_lucioles.name = "Lucioles"
	dessin_lucioles.draw.connect(_dessiner_lucioles)
	lueurs.add_child(dessin_lucioles)
	for i in v.lucioles:
		var f := {"x": 0.0, "y": 0.0, "vx": 0.0, "vy": 0.0, "p": rng.randf() * TAU, "lumiere": null}
		_placer(f, true)
		if i < v.lucioles_lumiere:
			# une lueur légère, qui ne traverse pas la matière (ombres sur les occulteurs du terrain, règle de Raph)
			var pl := PointLight2D.new()
			pl.texture = tex_luciole
			pl.texture_scale = 0.32
			pl.color = Color("#c8ff8a")
			pl.energy = 0.0
			pl.height = 12.0
			pl.range_item_cull_mask = 1 | 2
			pl.shadow_enabled = true
			pl.shadow_filter = Light2D.SHADOW_FILTER_PCF5
			pl.shadow_color = Color(0.02, 0.02, 0.06, 0.85)
			pl.shadow_item_cull_mask = 1
			scene.add_child(pl)
			f.lumiere = pl
		lucioles.append(f)
	# la nuit, un feu dans l'âtre des fermes : une faible lueur qui vacille au pied de la fumée, une braise de temps en temps
	for m in lum.d.get("maisons", []):
		var fl := PointLight2D.new()
		fl.texture = tex_luciole
		fl.texture_scale = 0.3
		fl.color = Color("#ff9a50")
		fl.energy = 0.0
		fl.height = 10.0
		fl.position = Vector2(m.x, m.y + 2)
		fl.range_item_cull_mask = 1
		scene.add_child(fl)
		foyers.append([fl, m.x])
		var b := _emetteur("BraisesAtre", 2, 1.6, ["#ffd27a", "#ff9a3c", "#e0582c"], Vector2i(1, 1),
			{"vitesse": [6.0, 12.0], "direction": Vector2(0.3, -1), "ecart": 20.0, "gravite": Vector2(3, -3), "alpha": 0.9})
		b.position = Vector2(m.x, m.y)
		b.emission_sphere_radius = 1.5
		var nb := _fin(b)
		lueurs.add_child(nb)
		par_heure.append([nb, func(): return c.night()])

func _jour() -> float:
	var c := lum.cycle
	return (1.0 - c.night()) * (1.0 - 0.6 * maxf(c.eve(), c.dawn()))

## Un émetteur qui couvre la vue (il suit la caméra ; ses grains restent dans le monde).
func _ambiance(nom: String, nb: int, vie: float, couleurs: Array, taille: Vector2i, o: Dictionary, facteur: Callable) -> Node2D:
	var e := _emetteur(nom, nb, vie, couleurs, taille, o)
	e.preprocess = 0.0 if o.get("sans_avance", false) else vie
	var bande: Array = o.get("bande", [0.0, 1.0])
	var h: float = (bande[1] - bande[0]) * H
	e.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	e.emission_rect_extents = o.get("etendue", Vector2(W * 0.5 + 60, h * 0.5 + 10))
	var n := _fin(e)
	n.set_meta("dy", (bande[0] + bande[1]) * 0.5 * H)
	n.set_meta("dx", o.get("dx", 0.0))
	add_child(n)
	suit_camera.append(n)
	par_heure.append([n, facteur])
	return n

func _emetteur(nom: String, nb: int, vie: float, couleurs: Array, taille: Vector2i, o: Dictionary) -> CPUParticles2D:
	var e := CPUParticles2D.new()
	e.name = nom
	e.amount = maxi(1, nb)
	e.lifetime = vie
	e.preprocess = vie
	e.local_coords = false
	var img := Image.create(taille.x, taille.y, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	e.texture = ImageTexture.create_from_image(img)
	e.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	e.emission_sphere_radius = 6.0
	e.direction = o.direction
	e.spread = o.ecart
	e.gravity = o.gravite
	e.initial_velocity_min = o.vitesse[0]
	e.initial_velocity_max = o.vitesse[1]
	var am = o.get("amorti", 0.0)
	e.damping_min = am[0] if am is Array else am
	e.damping_max = am[1] if am is Array else am
	var cb: float = o.get("courbe", 0.0)      # (accélération tangentielle au hasard : des trajectoires qui s'incurvent)
	e.tangential_accel_min = -cb
	e.tangential_accel_max = cb
	# couleur tirée au hasard dans la palette (paliers nets, pas de mélange)
	var gi := Gradient.new()
	gi.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var ofs := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in couleurs.size():
		ofs.append(float(i) / couleurs.size())
		cols.append(Color(couleurs[i]))
	gi.offsets = ofs
	gi.colors = cols
	e.color_initial_ramp = gi
	# apparition et disparition en fondu
	var a: float = o.alpha
	var gr := Gradient.new()
	if o.get("scintille", false):      # (elle s'allume et s'éteint plusieurs fois : un grain qui accroche la lumière)
		gr.offsets = PackedFloat32Array([0.0, 0.08, 0.18, 0.3, 0.42, 0.55, 0.68, 0.8, 0.9, 1.0])
		var al := [0.0, a, 0.15, a, 0.1, a, 0.2, a, 0.1, 0.0]
		gr.colors = PackedColorArray(al.map(func(x): return Color(1, 1, 1, x)))
	else:
		gr.offsets = PackedFloat32Array([0.0, 0.15, 0.75, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, a), Color(1, 1, 1, a), Color(1, 1, 1, 0)])
	e.color_ramp = gr
	return e

## CPU ou GPU (même réglage : GPUParticles2D.convert_from_particles).
func _fin(e: CPUParticles2D) -> Node2D:
	if not gpu:
		return e
	var g := GPUParticles2D.new()
	g.convert_from_particles(e)
	g.name = e.name
	g.texture = e.texture
	g.position = e.position
	g.preprocess = e.preprocess
	g.local_coords = false
	e.free()
	return g

func _placer(f: Dictionary, partout: bool) -> void:
	var cam: Vector2 = jeu.camera.position
	f.x = cam.x + rng.randf() * W if partout else cam.x + (W + 20 if rng.randf() < 0.5 else -20)
	f.y = cam.y + H * (0.5 + rng.randf() * 0.4)
	f.vx = rng.randf_range(-6, 6)
	f.vy = rng.randf_range(-3, 3)

func _process(dt: float) -> void:
	if jeu == null:
		return
	var cam: Vector2 = jeu.camera.position
	for e in suit_camera:
		e.position = cam + Vector2(W * 0.5 + e.get_meta("dx"), e.get_meta("dy"))
		if _amorce:
			e.restart()
	_amorce = false
	var t: float = jeu.temps
	for ph in par_heure:
		var k: float = clampf(ph[1].call(), 0.0, 1.0)
		ph[0].modulate.a = k
		var actif := k > 0.02
		if ph[0].has_meta("rafale"):      # (une rafale de 1,5 à 2,5 s, puis 5 à 9 s de calme)
			var r: Dictionary = ph[0].get_meta("rafale")
			if t >= r.debut and r.fin <= r.debut:
				r.fin = t + rng.randf_range(1.5, 2.5)
			if r.fin > r.debut and t >= r.fin:
				r.debut = t + rng.randf_range(5.0, 9.0)
			actif = actif and t >= r.debut and t < r.fin
		ph[0].emitting = actif
	for fo in foyers:
		fo[0].energy = 0.35 * lum.cycle.night() * (0.8 + 0.12 * sin(t * 9.0 + fo[1]) + 0.08 * sin(t * 23.0 + fo[1] * 0.3))
	# lucioles : vol errant, lueur qui pulse ; elles se replacent quand elles sortent de la vue
	var n: float = lum.cycle.night()
	for f in lucioles:
		f.vx = clampf(f.vx + rng.randf_range(-20, 20) * dt, -9, 9)
		f.vy = clampf(f.vy + rng.randf_range(-20, 20) * dt, -6, 6)
		f.x += f.vx * dt
		f.y += f.vy * dt
		if f.x < cam.x - 30 or f.x > cam.x + W + 30 or f.y < cam.y + H * 0.4 or f.y > cam.y + H * 0.95:
			# (sortie par le bord : elle revient par un bord ; loin de la vue, après une coupe : n'importe où dedans)
			_placer(f, f.x < cam.x - 120 or f.x > cam.x + W + 120 or absf(f.y - cam.y - H * 0.6) > H)
		if f.lumiere:
			f.lumiere.position = Vector2(Ninja.rnd(f.x), Ninja.rnd(f.y))
			f.lumiere.energy = 0.55 * n * _pulse(f, t)
	dessin_lucioles.visible = n > 0.05
	dessin_lucioles.queue_redraw()
	# traînée du dash : une image rémanente toutes les 1/40 s, qui s'efface en 0,2 s
	_t_rem -= dt
	if v.remanence > 0 and jeu.kage.state == "dash" and _t_rem <= 0:
		_t_rem = 1.0 / 40.0
		_remanence()
	for r in remanences:
		r[1] += dt
		r[0].modulate.a = 0.55 * maxf(0.0, 1.0 - r[1] / 0.2)
	while remanences.size() > 0 and (remanences[0][1] >= 0.2 or remanences.size() > v.remanence):
		remanences[0][0].queue_free()
		remanences.pop_front()

func _pulse(f: Dictionary, t: float) -> float:
	return clampf(0.5 + 0.5 * sin(t * 2.4 + f.p) + 0.25 * sin(t * 7.1 + f.p * 3.0), 0.0, 1.0)

func _dessiner_lucioles() -> void:
	var n: float = lum.cycle.night()
	var t: float = jeu.temps
	for f in lucioles:
		var k := _pulse(f, t) * n
		var p := Vector2(Ninja.rnd(f.x), Ninja.rnd(f.y))
		dessin_lucioles.draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color(0.78, 1.0, 0.54, 0.22 * k))
		dessin_lucioles.draw_rect(Rect2(p, Vector2(1, 1)), Color(0.9, 1.0, 0.62, k))

func _remanence() -> void:
	var sp: AnimatedSprite2D = jeu.ninja.sprite
	var s := Sprite2D.new()
	s.texture = sp.sprite_frames.get_frame_texture(sp.animation, sp.frame)
	s.centered = sp.centered
	s.offset = sp.offset
	s.scale = sp.scale
	s.position = jeu.ninja.position + sp.position
	s.light_mask = 2
	s.modulate = Color(0.55, 0.75, 1.0, 0.55)
	add_child(s)
	remanences.append([s, 0.0])

## Les effets du ninja ajoutés par Godot (appelé après ceux du JS, pour chaque événement).
func evenement(nom: String, d: Dictionary) -> void:
	var fx: Fx = jeu.fx
	var f: int = d.facing
	match nom:
		"step":     # brins d'herbe soulevés (le Potager : on court sur l'herbe)
			for i in v.herbes:
				fx.drift(d.x - f * 3, d.y - 1, 1, {"palette": "leaf", "speed": 22, "up": 34, "life": 0.55, "g": 110})
		"jump":
			if v.herbes > 0:
				fx.drift(d.x, d.y - 1, v.herbes, {"palette": "leaf", "speed": 26, "up": 30, "life": 0.6, "g": 100})
		"land":     # poussière plus forte après une grande chute
			if v.reception > 0 and d.speed > 260:
				var k := minf(1.0, (d.speed - 260) / 300.0)
				fx.dust(d.x - 4, d.y, roundi((2 + k * 6) * v.reception), {"dir": -1, "spread": 50, "up": 18, "life": 0.5})
				fx.dust(d.x + 4, d.y, roundi((2 + k * 6) * v.reception), {"dir": 1, "spread": 50, "up": 18, "life": 0.5})
				fx.drift(d.x, d.y - 2, roundi(1 + k * 2 * v.reception), {"palette": "leaf", "speed": 40, "up": 40, "life": 0.6, "g": 120})
		"dash":
			if v.reception > 1:
				fx.dust(d.x - d.dir * 6, d.y, 6, {"dir": -d.dir, "spread": 70, "up": 8, "life": 0.45})
		"blade_flash":   # l'éclat de la lame éclaire vraiment la scène un instant
			_eclair(Vector2(d.bx, d.by), Color("#ffe9a8"), 1.4, 0.25)

func _eclair(p: Vector2, c: Color, energie: float, duree: float) -> void:
	var l := PointLight2D.new()
	l.texture = tex_luciole
	l.texture_scale = 1.6
	l.color = c
	l.energy = energie
	l.height = 20.0
	l.position = p
	l.range_item_cull_mask = 1 | 2
	jeu.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "energy", 0.0, duree)
	tw.tween_callback(l.queue_free)
