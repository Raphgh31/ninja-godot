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
	var rows: Array = carte.map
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
