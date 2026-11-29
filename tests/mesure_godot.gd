# Rejoue tests/scenarios.json dans le portage Godot (scripts/kage.gd + niveau.gd, carte TERRAIN), sans fenêtre,
# et écrit les trajectoires dans tests/traces_godot.json.
#   Godot --headless --path C:\Jeux\ninja-godot --script res://tests/mesure_godot.gd
extends SceneTree

class Appuis:
	var held := {}
	var pressed := {}
	func is_held(a: String) -> bool:
		return held.has(a)
	func was_pressed(a: String) -> bool:
		return pressed.has(a)

func _init() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/kage/kage_donnees.json"))
	var carte: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/niveaux/terrain.json")).map
	var sc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/scenarios.json")).scenarios
	var out := {}
	var t0 := Time.get_ticks_usec()
	var pas := 0
	for nom in sc:
		var s: Dictionary = sc[nom]
		var k := Kage.new(meta, Niveau.new(carte))
		k.can_parry = true
		if s.has("start"):
			k.x = s.start.x; k.y = s.start.y; k.fall_from = k.y; k.air_y0 = k.y
		var trace := [[k.x, k.y, k.state]]
		var inp := Appuis.new()
		for seg in s.segments:
			for i in int(seg.ticks):
				inp.held.clear(); inp.pressed.clear()
				for a in seg.get("hold", []):
					inp.held[a] = true
				if i == 0:
					for a in seg.get("press", []):
						inp.pressed[a] = true
				k.update(1.0 / 120.0, inp)
				trace.append([k.x, k.y, k.state])
				pas += 1
		out[nom] = trace
	var us := Time.get_ticks_usec() - t0
	var f := FileAccess.open("res://tests/traces_godot.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	print("traces Godot : %d scénarios, %d pas en %.1f ms (%.1f µs par pas)" % [out.size(), pas, us / 1000.0, float(us) / pas])
	quit()
