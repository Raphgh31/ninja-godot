# Construit les scènes à partir des cartes exportées du jeu JS (assets/niveaux/<id>.json).
# Lancer par tools/construire_scenes.cmd (trois passes) :
#   1. `-- images` : dessine assets/niveaux/cases.png (les cases, comme Level.draw du jeu JS) ;
#   2. (Godot importe l'image) ;
#   3. `-- scenes` : assets/niveaux/cases.tres (TileSet, donnée « case » = caractère de la carte),
#      scenes/ninja.tscn, scenes/salle_essai.tscn (carte TERRAIN).
# La TileMapLayer est la source de la collision en jeu (Niveau.depuis_cases) : on peut la repeindre dans l'éditeur.
extends SceneTree

const T := 16
# une tuile par caractère de carte qui compte pour la collision ; « #+ » = bloc avec le liseré du haut
const TUILES := ["#", "#+", "^", "-", "~", "v", "=", "|", "%", "B", "_", "K", "D", "J", "Q", "S"]

func _init() -> void:
	var etape := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "images"
	if etape == "images":
		dessiner_cases()
	else:
		var ts := tileset()
		ninja()
		salle("terrain", "res://scenes/salle_essai.tscn", ts)
		if FileAccess.file_exists("res://assets/potager/01/potager.json"):
			potager("01", ts)
		crepuscule(ts)
	quit()

func px(img: Image, x: int, y: int, w: int, h: int, c: String) -> void:
	img.fill_rect(Rect2i(x, y, w, h), Color(c))

func dessiner_cases() -> void:
	var img := Image.create(T * TUILES.size(), T, false, Image.FORMAT_RGBA8)
	for i in TUILES.size():
		var o := i * T
		match TUILES[i]:
			"#", "#+":   # bloc du terrain d'essai (level.js, draw)
				px(img, o, 0, T, T, "#d9d3c4")
				px(img, o, T - 3, T, 3, "#c3bcab")
				px(img, o + T - 2, 0, 2, T, "#c3bcab")
				if TUILES[i] == "#+":
					px(img, o, 0, T, 2, "#efeadf")
			"^":         # pics : deux triangles de 7 lignes
				for k in 2:
					var bx := o + 1 + k * 7
					for r in 7:
						px(img, bx + 3 - r / 2, 9 + r, 1 + 2 * (r / 2), 1, "#5b3a3a")
			"-", "_":
				px(img, o, 0, T, 3, "#9a7a52")
				px(img, o, 3, T, 1, "#5e4630")
			"~":
				px(img, o, 4, T, T - 4, "#3f6f8a")
				px(img, o, 4, T, 1, "#8fc3d6")
			"v":
				px(img, o, 0, T, T, "#10121a")
			"=":
				px(img, o, 0, T, T, "#8a6a44")
				px(img, o, 0, T, 2, "#b08a5a")
			"|":
				px(img, o + 4, 0, 8, T, "#7f9a4a")
			"%", "S":
				pass      # bloc invisible, départ : rien à voir
			_:
				px(img, o, 0, T, T, "#a88a6a")
	img.save_png("res://assets/niveaux/cases.png")
	print("cases.png : %d tuiles" % TUILES.size())

func tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "case")
	ts.set_custom_data_layer_type(0, TYPE_STRING)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/niveaux/cases.png")
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	for i in TUILES.size():
		src.create_tile(Vector2i(i, 0))
		src.get_tile_data(Vector2i(i, 0), 0).set_custom_data("case", TUILES[i].substr(0, 1))
	ResourceSaver.save(ts, "res://assets/niveaux/cases.tres")
	return load("res://assets/niveaux/cases.tres")

func posseder(n: Node, racine: Node) -> void:
	for c in n.get_children():
		c.owner = racine
		if c.scene_file_path == "":     # (l'intérieur d'une scène instanciée reste dans sa scène)
			posseder(c, racine)

func ninja() -> void:
	var n := Node2D.new()
	n.name = "Ninja"
	n.set_script(load("res://scripts/ninja.gd"))
	var s := AnimatedSprite2D.new()
	s.name = "Sprite"
	s.sprite_frames = load("res://assets/kage/kage_frames.tres")
	s.animation = "idle"
	s.centered = false
	s.offset = Vector2(-19, -35)
	n.add_child(s)
	posseder(n, n)
	var ps := PackedScene.new()
	ps.pack(n)
	ResourceSaver.save(ps, "res://scenes/ninja.tscn")
	print("ninja.tscn")

## La TileMapLayer d'une carte exportée (visible ou non).
func couche(id: String, ts: TileSet, visible: bool) -> TileMapLayer:
	var carte: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/niveaux/%s.json" % id))
	return couche_de(carte.map, ts, visible)

func couche_de(rows: Array, ts: TileSet, visible: bool) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = "Cases"
	l.tile_set = ts
	l.visible = visible
	var larg := 0
	for r in rows:
		larg = maxi(larg, (r as String).length())
	l.set_meta("taille", Vector2i(larg, rows.size()))
	var solide := func(c: String) -> bool: return c in ["#", "=", "|", "B", "%", "K", "D", "J", "Q"]
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			var c := r[x]
			var nom := c
			if c == "#" and not (y > 0 and x < (rows[y - 1] as String).length() and solide.call((rows[y - 1] as String)[x])):
				nom = "#+"
			var i := TUILES.find(nom)
			if i >= 0:
				l.set_cell(Vector2i(x, y), 0, Vector2i(i, 0))
	return l

func sprite(nom: String, tex: String, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = nom
	s.texture = load(tex)
	s.centered = false
	s.position = pos
	return s

func plan(nom: String, p: Dictionary, tex: String, premier := false) -> Node2D:
	var n := Node2D.new()
	n.name = nom
	n.set_script(load("res://scripts/potager/plan.gd"))
	n.fx = p.fx
	n.fy = p.get("fy", 0.0)
	n.off = p.get("off", 0.0)
	n.base = p.get("base", 0.0)
	n.hauteur = p.h
	n.premier_plan = premier
	n.add_child(sprite("Bande", tex, Vector2.ZERO))
	return n

func dessin(role: String) -> Node2D:
	var n := Node2D.new()
	n.name = role.capitalize().replace(" ", "")
	n.set_script(load("res://scripts/potager/dessin_fond.gd"))
	n.role = role
	return n

## Une zone du Potager, à partir de l'export du jeu JS (assets/potager/<zone>/potager.json).
func potager(zone: String, ts: TileSet) -> void:
	var dos := "res://assets/potager/%s/" % zone
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dos + "potager.json"))
	var racine := Node2D.new()
	racine.name = "PotagerZone" + zone
	racine.set_script(load("res://scripts/potager/jeu_potager.gd"))
	racine.dossier = dos
	# le paysage (calque derrière le monde), dans l'ordre de Backdrop.draw
	var fond := CanvasLayer.new()
	fond.name = "Fond"
	fond.layer = -1
	fond.set_script(load("res://scripts/potager/fond_potager.gd"))
	var ciel := sprite("Ciel", dos + d.ciel, Vector2.ZERO)
	ciel.scale = Vector2(448 / 4.0, 1)
	fond.add_child(ciel)
	fond.add_child(dessin("nuages_hauts"))
	fond.add_child(plan("Far", d.plans.far, dos + d.plans.far.image))
	fond.add_child(dessin("oiseaux"))
	fond.add_child(dessin("nuages_bas"))
	for nom in ["mid", "foot", "village"]:
		fond.add_child(plan(nom.capitalize(), d.plans[nom], dos + d.plans[nom].image))
	fond.add_child(dessin("fumees"))
	fond.add_child(plan("Near", d.plans.near, dos + d.plans.near.image))
	fond.add_child(dessin("haie"))
	fond.add_child(dessin("voiles"))
	racine.add_child(fond)
	# le monde : la colline au loin, le terrain arrière, les caisses
	for i in d.collines.size():
		racine.add_child(sprite("Colline%d" % i, dos + d.collines[i].image, Vector2(d.collines[i].x, 0)))
	var arriere := Node2D.new()
	arriere.name = "Arriere"
	var avant := Node2D.new()
	avant.name = "Avant"
	var fin := 0
	for t in d.tranches:
		arriere.add_child(sprite("Tranche%d" % t.i, dos + t.back, Vector2(t.x, 0)))
		if t.front != null:
			avant.add_child(sprite("Tranche%d" % t.i, dos + t.front, Vector2(t.x, 0)))
		fin = maxi(fin, int(t.x) + int(d.tranche))
	racine.add_child(arriere)
	var caisses := Node2D.new()
	caisses.name = "Caisses"
	for c in d.crates:
		if c.tx * 16 < fin:
			caisses.add_child(sprite("Caisse", dos + d.caisse, Vector2(c.tx * 16, c.ty * 16)))
	racine.add_child(caisses)
	# la collision : la carte coupée à la fin des tranches exportées (au-delà, un mur : at() rend « # »)
	var cols := fin / 16
	var rows := []
	for r in d.map:
		rows.append((r as String).substr(0, cols))
	var sy := int(d.spawn.y / 16) - 1
	var sx := int(d.spawn.x / 16)
	rows[sy] = (rows[sy] as String).substr(0, sx) + "S" + (rows[sy] as String).substr(sx + 1)
	racine.add_child(couche_de(rows, ts, false))
	var ombre := Node2D.new()
	ombre.name = "Ombre"
	ombre.set_script(load("res://scripts/potager/ombre.gd"))
	racine.add_child(ombre)
	racine.add_child(load("res://scenes/ninja.tscn").instantiate())
	racine.add_child(avant)
	var pp := CanvasLayer.new()
	pp.name = "PremierPlan"
	pp.layer = 1
	pp.add_child(plan("Fore", d.plans.fore, dos + d.plans.fore.image, true))
	racine.add_child(pp)
	var cam := Camera2D.new()
	cam.name = "Camera"
	cam.set_script(load("res://scripts/camera_cam.gd"))
	racine.add_child(cam)
	var en := Node.new()
	en.name = "Entrees"
	en.set_script(load("res://scripts/entrees.gd"))
	racine.add_child(en)
	var ui := CanvasLayer.new()
	ui.name = "Interface"
	ui.layer = 2
	var hud := Node2D.new()
	hud.name = "Hud"
	hud.set_script(load("res://scripts/hud.gd"))
	ui.add_child(hud)
	racine.add_child(ui)
	posseder(racine, racine)
	var ps := PackedScene.new()
	ps.pack(racine)
	var chemin := "res://scenes/potager_zone%s.tscn" % zone
	ResourceSaver.save(ps, chemin)
	print("%s : %d tranches, %d cases de large" % [chemin, d.tranches.size(), cols])

## « Crépuscule au hameau » : l'essai du style lisse (le décor est peint au lancement par jeu_crepuscule.gd).
## Grille : 84 × 16 cases, sol à la rangée 14 ; bûches (colonnes 18-19) et margelle du puits (35-36) d'une case.
func crepuscule(ts: TileSet) -> void:
	var rows := []
	for y in 16:
		var l := ""
		for x in 84:
			var c := "."
			if y >= 14 or x == 0 or x == 83:
				c = "#"
			elif y == 13 and x in [18, 19, 35, 36]:
				c = "%"
			elif y == 13 and x == 13:
				c = "S"
			l += c
		rows.append(l)
	var racine := Node2D.new()
	racine.name = "Crepuscule"
	racine.set_script(load("res://scripts/crepuscule/jeu_crepuscule.gd"))
	racine.add_child(couche_de(rows, ts, false))
	var ombre := Node2D.new()
	ombre.name = "Ombre"
	ombre.set_script(load("res://scripts/potager/ombre.gd"))
	racine.add_child(ombre)
	racine.add_child(load("res://scenes/ninja.tscn").instantiate())
	var cam := Camera2D.new()
	cam.name = "Camera"
	cam.set_script(load("res://scripts/camera_cam.gd"))
	racine.add_child(cam)
	var en := Node.new()
	en.name = "Entrees"
	en.set_script(load("res://scripts/entrees.gd"))
	racine.add_child(en)
	var ui := CanvasLayer.new()
	ui.name = "Interface"
	ui.layer = 3
	var hud := Node2D.new()
	hud.name = "Hud"
	hud.set_script(load("res://scripts/hud.gd"))
	ui.add_child(hud)
	racine.add_child(ui)
	posseder(racine, racine)
	var ps := PackedScene.new()
	ps.pack(racine)
	ResourceSaver.save(ps, "res://scenes/crepuscule.tscn")
	print("res://scenes/crepuscule.tscn")

func salle(id: String, chemin: String, ts: TileSet) -> void:
	var racine := Node2D.new()
	racine.name = "SalleEssai"
	racine.set_script(load("res://scripts/jeu.gd"))
	var fond := CanvasLayer.new()
	fond.name = "Fond"
	fond.layer = -1
	var ville := Node2D.new()
	ville.name = "Ville"
	ville.set_script(load("res://scripts/fond_ville.gd"))
	fond.add_child(ville)
	racine.add_child(fond)
	racine.add_child(couche(id, ts, true))
	var nj: Node = load("res://scenes/ninja.tscn").instantiate()
	racine.add_child(nj)
	var cam := Camera2D.new()
	cam.name = "Camera"
	cam.set_script(load("res://scripts/camera_cam.gd"))
	racine.add_child(cam)
	var en := Node.new()
	en.name = "Entrees"
	en.set_script(load("res://scripts/entrees.gd"))
	racine.add_child(en)
	var ui := CanvasLayer.new()
	ui.name = "Interface"
	var hud := Node2D.new()
	hud.name = "Hud"
	hud.set_script(load("res://scripts/hud.gd"))
	ui.add_child(hud)
	racine.add_child(ui)
	posseder(racine, racine)
	var ps := PackedScene.new()
	ps.pack(racine)
	ResourceSaver.save(ps, chemin)
	print(chemin)
