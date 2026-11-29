# Recadre des images (même zone) et les met côte à côte, agrandies ×k (pixels nets) : pour regarder un détail.
#   Godot --headless --path . --script res://tools/recadrer.gd -- <sortie.png> <k> x,y,l,h <image> …
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var k := int(a[1])
	var p := a[2].split(",")
	var r := Rect2i(int(p[0]), int(p[1]), int(p[2]), int(p[3]))
	var out := Image.create((r.size.x * k + 4) * (a.size() - 3), r.size.y * k, false, Image.FORMAT_RGBA8)
	out.fill(Color("#30303a"))
	for i in range(3, a.size()):
		var img := Image.new()
		img.load(ProjectSettings.globalize_path(a[i]) if a[i].begins_with("res://") else a[i])
		img.convert(Image.FORMAT_RGBA8)
		var c := img.get_region(r)
		c.resize(r.size.x * k, r.size.y * k, Image.INTERPOLATE_NEAREST)
		out.blend_rect(c, Rect2i(Vector2i.ZERO, c.get_size()), Vector2i((i - 3) * (r.size.x * k + 4), 0))
	out.save_png(a[0])
	quit()
