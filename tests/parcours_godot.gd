# Parcours de la zone 1 du Potager dans Godot : la grille est relue dans la TileMapLayer de la scène
# (scenes/potager_zone01.tscn, comme en jeu), le même pilote que tests/parcours_js.mjs. Écrit tests/traces_parcours_godot.json.
#   Godot --headless --path . --script res://tests/parcours_godot.gd
extends SceneTree

class Appuis:
	var held := {}
	var pressed := {}
	func is_held(a: String) -> bool:
		return held.has(a)
	func was_pressed(a: String) -> bool:
		return pressed.has(a)

func _s(n: Niveau, x: float, y: float) -> bool:
	return n.solid(floori(x / 16), floori(y / 16))

func _init() -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/parcours.json"))
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/kage/kage_donnees.json"))
	var scene: Node = load("res://scenes/potager_zone01.tscn").instantiate()
	var niveau := Niveau.depuis_cases(scene.get_node("Cases"))
	var out := {}
	for nom in cfg.pilotes:
		var pl: Dictionary = cfg.pilotes[nom]
		var k := Kage.new(meta, niveau)
		var tr := [[k.x, k.y, k.state]]
		var inp := Appuis.new()
		var t := 0
		var tenu := 0
		while t < int(pl.ticks) and k.x < cfg.x_max:
			inp.held.clear(); inp.pressed.clear()
			inp.held[pl.sens] = true
			if t == 0:
				inp.pressed[pl.sens] = true
			if pl.sprint:
				inp.held["sprint"] = true
				if t == 0:
					inp.pressed["sprint"] = true
			if pl.get("reflexe", false):
				var mur := _s(niveau, k.x + 12, k.y - 1) or _s(niveau, k.x + 12, k.y - 17)
				var trou := not _s(niveau, k.x + 14, k.y) and not niveau.ledge(floori((k.x + 14) / 16), floori(k.y / 16))
				if k.on_ground and tenu <= 0 and (mur or trou):
					inp.pressed["jump"] = true
					tenu = 30
				if tenu > 0:
					inp.held["jump"] = true
				tenu -= 1
			else:
				if t % int(pl.periode) == 0:
					inp.pressed["jump"] = true
				if t % int(pl.periode) < int(pl.tenue):
					inp.held["jump"] = true
				if int(pl.dash) > 0 and t % int(pl.dash) == 7:
					inp.pressed["dash_right"] = true
			k.update(1.0 / 120.0, inp)
			tr.append([k.x, k.y, k.state])
			t += 1
		out[nom] = tr
	scene.free()
	FileAccess.open("res://tests/traces_parcours_godot.json", FileAccess.WRITE).store_string(JSON.stringify(out))
	print("parcours Godot : %d pilotes" % out.size())
	quit()
