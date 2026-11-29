# Affiche les couleurs d'une zone de deux images (débogage d'un écart au pixel).
#   Godot --headless --path . --script res://tools/pixels.gd -- <a.png> <b.png> x0 y0 x1 y1
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var i1 := Image.load_from_file(a[0])
	var i2 := Image.load_from_file(a[1])
	for y in range(int(a[3]), int(a[5]) + 1):
		var l := "y=%d " % y
		for x in range(int(a[2]), int(a[4]) + 1):
			var c1 := i1.get_pixel(x, y).to_html(false)
			var c2 := i2.get_pixel(x, y).to_html(false)
			l += (c1 if c1 == c2 else "%s|%s" % [c1, c2]) + " "
		print(l)
	quit()
