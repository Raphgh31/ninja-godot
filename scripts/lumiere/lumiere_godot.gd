# La lumière DYNAMIQUE de Godot (étape 3b), posée sur la référence fidèle (lumiere.gd) : elle remplace la nuit
# peinte du JS (ombre percée de flaques) et ses halos par de vraies lumières 2D.
#   - CanvasModulate : la teinte du monde selon l'heure (le fond garde sa propre nuit : autre canevas) ;
#   - PointLight2D : lanterne de sauvegarde (flamme qui vacille), petites lumières des ryō ;
#   - DirectionalLight2D : la lune la nuit, le soleil bas le soir (angle et couleur selon l'heure) ;
#   - LightOccluder2D : ombres portées par le terrain (cases pleines), le poteau de la lanterne et le ninja ;
#   - masques de lumière : seul le monde est éclairé (le paysage est sur d'autres canevas : la lanterne ne touche
#     pas la montagne ; le premier plan sombre non plus).
# Variantes (planche 3b) : B discrète, C affirmée, D (la plus belle selon Claude). Option --lumiere-ecran : la lumière
# calculée à la résolution de l'écran (mode d'étirement « canvas_items ») au lieu de celle du jeu (448 × 252).
class_name LumiereGodot
extends Node

const REGLAGES := {
	# B discrète : la nuit du JS, mais la lanterne éclaire vraiment le décor (lumière additive), sans ombres
	"B": {"nuit": Color(0.42, 0.46, 0.7), "soir": Color(1.0, 0.9, 0.84), "lanterne": 0.9, "portee": 1.7, "pieces": 0.5,
		"ombres": false, "filtre": Light2D.SHADOW_FILTER_NONE, "lune": 0.0, "soleil": 0.0, "halo": 0.25},
	# C affirmée : nuit profonde, lanterne qui découpe le décor, ombres portées nettes (terrain, poteau, ninja)
	"C": {"nuit": Color(0.2, 0.23, 0.42), "soir": Color(0.88, 0.72, 0.66), "lanterne": 1.5, "portee": 2.0, "pieces": 0.9,
		"ombres": true, "filtre": Light2D.SHADOW_FILTER_NONE, "lune": 0.2, "soleil": 0.45, "halo": 0.5},
	# D (choix de Claude) : comme C, ombres au bord adouci d'un pixel (PCF5), lune froide qui dessine les reliefs,
	# halo additif plus large autour de la flamme
	"D": {"nuit": Color(0.18, 0.21, 0.4), "soir": Color(0.86, 0.7, 0.66), "lanterne": 1.6, "portee": 2.3, "pieces": 0.35,
		"ombres": true, "filtre": Light2D.SHADOW_FILTER_PCF5, "lune": 0.28, "soleil": 0.5, "halo": 0.8},
}

const HAUTEUR := 40.0      # hauteur des lumières ponctuelles au-dessus du plan (px), pour le relief

var gain := 1.0      # énergie en plus quand le relief est posé (la lumière éclaire de biais : il faut la compenser)
var lum: Lumiere
var jeu: Node
var v: Dictionary
var variante := "C"
var modulation: CanvasModulate
var modulation_avant: CanvasModulate
var lanternes: Array = []       # [PointLight2D, x, y]
var pieces: Array = []          # [pièce, PointLight2D] (pas un dictionnaire : la pièce change quand elle est prise)
var astre: DirectionalLight2D
var tex_flamme: GradientTexture2D

func installer(scene: Node, l: Lumiere, var_: String) -> void:
	jeu = scene
	lum = l
	variante = var_
	v = REGLAGES[variante]
	# la nuit peinte du JS et ses halos laissent la place aux vraies lumières
	lum.mat_nuit.set_shader_parameter("nb", 0)
	lum.lumieres_godot = true
	lum.halo_godot = v.halo
	modulation = CanvasModulate.new()
	modulation.name = "TeinteHeure"
	scene.add_child(modulation)
	modulation_avant = CanvasModulate.new()           # (le premier plan sombre est sur son propre canevas)
	scene.get_node("PremierPlan").add_child(modulation_avant)
	tex_flamme = Lumiere.grad([[0.0, Color(1, 1, 1, 1)], [0.25, Color(1, 1, 1, 0.75)], [0.6, Color(1, 1, 1, 0.22)], [1.0, Color(1, 1, 1, 0)]])
	for c in lum.d.checkpoints:
		var lt := _lumiere(Vector2(c.x, c.y - 28.0), Color("#ffb468"), v.lanterne, v.portee)
		lanternes.append([lt, c.x, c.y])
	for p in lum.pieces:
		pieces.append([p, _lumiere(Vector2(p.x, p.y), Color("#ffd27a"), v.pieces, 0.25)])
	astre = DirectionalLight2D.new()
	astre.name = "Astre"
	astre.blend_mode = Light2D.BLEND_MODE_ADD
	astre.shadow_enabled = false
	astre.height = 0.6
	scene.add_child(astre)
	if v.ombres:
		_occulteurs()

func _lumiere(pos: Vector2, c: Color, energie: float, portee: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = tex_flamme
	l.texture_scale = portee
	l.position = pos
	l.color = c
	l.energy = energie
	l.blend_mode = Light2D.BLEND_MODE_ADD
	l.height = HAUTEUR      # (relief : la lumière vient d'au-dessus du décor, pas à plat, sinon tout s'éteint)
	l.shadow_enabled = v.ombres
	l.shadow_filter = v.filtre
	l.shadow_filter_smooth = 1.0
	l.shadow_color = Color(0.02, 0.02, 0.06, 0.7)
	# masques : la lumière éclaire le décor (calque 1) et le ninja (calque 2) ; seul le décor reçoit les ombres
	# (le ninja ne doit pas être dans sa propre ombre)
	l.range_item_cull_mask = 1 | 2
	l.shadow_item_cull_mask = 1
	jeu.add_child(l)
	return l

## Ombres portées : les poteaux des lanternes et le ninja, sur le décor derrière eux. (Le terrain n'en projette
## pas : peint dans les mêmes tranches que le décor, il s'ombrerait lui-même et se zébrerait.)
func _occulteurs() -> void:
	var oc := Node2D.new()
	oc.name = "Occulteurs"
	jeu.add_child(oc)
	jeu.get_node("Ninja/Sprite").light_mask = 2
	if "--test-ombre" in OS.get_cmdline_user_args():     # (essai : un grand bloc qui doit projeter une ombre)
		oc.add_child(_occ(Rect2(1684, 250, 12, 30)))
	# le sol : une fine ligne (2 px) juste sous chaque surface où l'on marche (case pleine sous de l'air). La lumière
	# éclaire l'herbe et la tranche du dessus, mais n'entre presque plus dans la terre (règle de Raph : elle peut
	# y entrer un peu, jamais de façon abusée ; l'ombre est partielle : shadow_color alpha 0,7)
	var lv: Niveau = jeu.level
	for ty in range(1, lv.h):
		var tx := 0
		while tx < lv.w:
			if not (lv.solid(tx, ty) and not lv.solid(tx, ty - 1)):
				tx += 1
				continue
			var a := tx
			while tx < lv.w and lv.solid(tx, ty) and not lv.solid(tx, ty - 1):
				tx += 1
			oc.add_child(_occ(Rect2(a * 16, ty * 16 + 3, (tx - a) * 16, 2)))
	# les parois (case pleine à côté du vide : bord d'un fossé, d'un muret) : la même ligne, verticale, 3 px derrière
	# la face, pour que la lumière éclaire la paroi sans passer dans la terre par le côté
	for cote in [-1, 1]:
		for tx in lv.w:
			var ty := 0
			while ty < lv.h:
				if not (lv.solid(tx, ty) and not lv.solid(tx + cote, ty)):
					ty += 1
					continue
				var a := ty
				while ty < lv.h and lv.solid(tx, ty) and not lv.solid(tx + cote, ty):
					ty += 1
				var x := tx * 16 + (3 if cote < 0 else 11)
				oc.add_child(_occ(Rect2(x, a * 16 + 3, 2, (ty - a) * 16 - 3)))
	for c in lum.d.checkpoints:
		oc.add_child(_occ(Rect2(c.x - 1, c.y - 22, 3, 22)))
	# le ninja : sa boîte de collision (9 × 22), qui suit le sens où il regarde
	var o := LightOccluder2D.new()
	o.name = "OmbreNinja"
	var p := OccluderPolygon2D.new()
	p.polygon = PackedVector2Array([Vector2(-4, -22), Vector2(5, -22), Vector2(5, 0), Vector2(-4, 0)])
	p.cull_mode = OccluderPolygon2D.CULL_DISABLED
	o.occluder = p
	jeu.get_node("Ninja").add_child(o)

func _rangee_pleine(lv: Niveau, a: int, b: int, ty: int) -> bool:
	for x in range(a, b):
		if not lv.solid(x, ty):
			return false
	return true

func _occ(r: Rect2) -> LightOccluder2D:
	var o := LightOccluder2D.new()
	var p := OccluderPolygon2D.new()
	p.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	o.occluder = p
	return o

func _process(_d: float) -> void:
	if lum == null:
		return
	var n := lum.n
	var ev := lum.cycle.eve()
	var dw := lum.cycle.dawn()
	var t: float = jeu.temps
	# teinte du monde selon l'heure : jour blanc ; soir et matin chauds ; nuit bleue
	var c := Color.WHITE.lerp(v.soir, maxf(ev, dw) * (1.0 - n))
	c = c.lerp(v.nuit, n)
	modulation.color = c
	modulation_avant.color = c
	# les flammes vacillent (deux sinus lents et un rapide, jamais synchrones d'une lanterne à l'autre)
	for e in lanternes:
		var l: PointLight2D = e[0]
		var fl := 0.92 + 0.05 * sin(t * 7.3 + e[1]) + 0.03 * sin(t * 13.1 + e[1] * 0.7)
		l.energy = v.lanterne * gain * fl * (0.35 + 0.65 * n)
		l.texture_scale = v.portee * (0.98 + 0.02 * sin(t * 5.1 + e[1]))
	for e in pieces:
		e[1].visible = not e[0].prise
		e[1].energy = v.pieces * gain * (0.3 + 0.7 * n)
	# l'astre : la lune la nuit (froide, haute), le soleil bas le soir (chaud, rasant)
	if n > 0.5:
		astre.color = Color("#9fb4ff")
		astre.energy = v.lune * n
		astre.rotation = deg_to_rad(60.0)
	else:
		astre.color = Color("#ffb070")
		astre.energy = v.soleil * maxf(ev, dw)
		astre.rotation = deg_to_rad(30.0 if ev > dw else 150.0)
