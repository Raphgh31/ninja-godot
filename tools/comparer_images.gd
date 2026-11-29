# Planche de comparaison : image du jeu JS à gauche, de Godot à droite (agrandies ×k, pixels nets),
# et nombre de pixels différents.
#   Godot --headless --path . --script res://tools/comparer_images.gd -- <js.png> <godot.png> <planche.png> [k]
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var js := Image.load_from_file(a[0])
	var gd := Image.load_from_file(a[1])
	var k := int(a[3]) if a.size() > 3 else 2
	js.convert(Image.FORMAT_RGBA8)
	gd.convert(Image.FORMAT_RGBA8)
	var w := js.get_width()
	var h := js.get_height()
	var diff := 0
	var visibles := 0     # écart de plus de 6/255 sur une couleur (au-delà des arrondis de mélange)
	var masque := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var c1 := js.get_pixel(x, y)
			var c2 := gd.get_pixel(x, y) if x < gd.get_width() and y < gd.get_height() else Color(0, 0, 0, 0)
			if c1.to_rgba32() != c2.to_rgba32():
				diff += 1
				var e := maxi(maxi(absi(c1.r8 - c2.r8), absi(c1.g8 - c2.g8)), absi(c1.b8 - c2.b8))
				if e > 6:
					visibles += 1
					masque.set_pixel(x, y, Color(1, 0, 1))
				else:
					masque.set_pixel(x, y, Color(1, 0.85, 1))
	var sep := 4 * k
	var out := Image.create(w * k * 2 + sep, h * k, false, Image.FORMAT_RGBA8)
	out.fill(Color("#101218"))
	for img_i in 2:
		var src: Image = (js if img_i == 0 else gd).duplicate()
		src.resize(w * k, h * k, Image.INTERPOLATE_NEAREST)
		out.blit_rect(src, Rect2i(0, 0, w * k, h * k), Vector2i(img_i * (w * k + sep), 0))
	out.save_png(a[2])
	masque.save_png(a[2].replace(".png", "_ecarts.png"))
	print("%s : %d pixels différents sur %d (%.2f %%), dont %d visibles (> 6/255) : %.2f %%" % [a[2].get_file(), diff, w * h, 100.0 * diff / (w * h), visibles, 100.0 * visibles / (w * h)])
	quit()
