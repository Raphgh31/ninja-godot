# Importe KAGE depuis la forge du jeu JS (à relancer après chaque `npm run sprites` dans le clone).
# Lancer par tools/import_kage.cmd, qui enchaîne les deux passes :
#   1. `-- images` : recolore la planche d'index avec le skin Encre (même calcul que applySkin de
#      src/engine/sprites.js), écrit assets/kage/kage_encre.png, et le fichier de données
#      assets/kage/kage_donnees.json (ancrage, boîtes, zones de frappe, durées, boucles, repères) ;
#   2. (Godot importe l'image) ;
#   3. `-- frames` : fabrique assets/kage/kage_frames.tres (SpriteFrames, 33 animations).
# Les skins (palette par slots) viendront plus tard par un shader de palette : la planche d'index
# est déjà copiée (kage_index.png) pour ça.
extends SceneTree

const SRC := "C:/Jeux/ninja-video-game/assets/characters/kage/"
const DST := "res://assets/kage/"

func _init() -> void:
	var etape := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "images"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DST))
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SRC + "kage.json"))
	if etape == "images":
		images(meta)
	else:
		frames(meta)
	quit()

func images(meta: Dictionary) -> void:
	var skin: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SRC + "skins/encre.json"))
	var idx := Image.load_from_file(SRC + meta.indexImage)
	idx.convert(Image.FORMAT_RGBA8)
	# applySkin : le canal rouge porte l'index du slot, le skin donne sa couleur ; index inconnu = transparent
	var lut := {}
	for s in meta.slots:
		lut[int(s.index)] = Color(skin.colors[s.slot])
	var out := Image.create(idx.get_width(), idx.get_height(), false, Image.FORMAT_RGBA8)
	for y in idx.get_height():
		for x in idx.get_width():
			var c := idx.get_pixel(x, y)
			if c.a8 == 0:
				continue
			var i := c.r8
			if lut.has(i):
				out.set_pixel(x, y, lut[i])
	out.save_png(DST + "kage_encre.png")
	idx.save_png(DST + "kage_index.png")
	# contrôle : la planche recolorée doit être celle que la forge a exportée (kage_sheet.png)
	var ref := Image.load_from_file(SRC + meta.image)
	ref.convert(Image.FORMAT_RGBA8)
	var diff := 0
	for y in ref.get_height():
		for x in ref.get_width():
			var a := ref.get_pixel(x, y)
			var b := out.get_pixel(x, y)
			if a.a8 != b.a8 or (a.a8 > 0 and (a.r8 != b.r8 or a.g8 != b.g8 or a.b8 != b.b8)):
				diff += 1
	print("planche %dx%d, pixels différents de kage_sheet.png : %d" % [out.get_width(), out.get_height(), diff])
	# données pour le ninja : tout ce que player.js lit dans kage.json
	var anims := {}
	for nom in meta.animations:
		var a: Dictionary = meta.animations[nom]
		var d := {"loop": a.loop, "loopStart": int(a.get("loopStart", 0)), "durees": [], "cases": []}
		for f in a.frames:
			d.durees.append(f.duration)
			d.cases.append([f.x, f.y, f.w, f.h])
		for k in ["glint", "impact", "release"]:
			if a.has(k):
				d[k] = a[k]
		anims[nom] = d
	var donnees := {
		"source": "kage.json v%s" % str(meta.get("version", "?")),
		"cell": meta.cell, "pivot": {"x": meta.pivot.x, "y": meta.pivot.y},
		"flipForLeft": meta.flipForLeft, "hitbox": meta.hitbox, "animations": anims,
	}
	var f := FileAccess.open(DST + "kage_donnees.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(donnees, "\t"))
	print("%d animations, données écrites" % anims.size())

func frames(meta: Dictionary) -> void:
	var tex: Texture2D = load(DST + "kage_encre.png")
	if tex == null:
		push_error("kage_encre.png pas encore importé")
		return
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for nom in meta.animations:
		var a: Dictionary = meta.animations[nom]
		sf.add_animation(nom)
		sf.set_animation_loop(nom, a.loop)
		# vitesse 1000 : la « durée » de chaque image est en millisecondes, comme dans kage.json
		# (loopStart n'existe pas dans Godot : le ninja lit ses images lui-même, voir scripts/animateur.gd)
		sf.set_animation_speed(nom, 1000.0)
		for fr in a.frames:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(fr.x, fr.y, fr.w, fr.h)
			sf.add_frame(nom, at, float(fr.duration))
	var err := ResourceSaver.save(sf, DST + "kage_frames.tres")
	print("kage_frames.tres : %d animations (%s)" % [sf.get_animation_names().size(), "OK" if err == OK else "ERREUR %d" % err])
