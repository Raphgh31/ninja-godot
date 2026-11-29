# Mire de vérification de l'affichage (étape 0) : damier d'un pixel, traits d'un pixel,
# cadre au bord de l'image 448×252. Si la mise à l'échelle floutait, le damier deviendrait gris.
# Avec l'argument `-- --capture <fichier.png>`, photographie la fenêtre après 1 s puis quitte.
extends Node2D

const W := 448
const H := 252

func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), Color("#14161c"))
	# cadre d'un pixel exactement au bord
	draw_rect(Rect2(0, 0, W, 1), Color.WHITE)
	draw_rect(Rect2(0, H - 1, W, 1), Color.WHITE)
	draw_rect(Rect2(0, 0, 1, H), Color.WHITE)
	draw_rect(Rect2(W - 1, 0, 1, H), Color.WHITE)
	# damier d'un pixel (32×32)
	for y in 32:
		for x in 32:
			if (x + y) % 2 == 0:
				draw_rect(Rect2(20 + x, 20 + y, 1, 1), Color.WHITE)
	# traits verticaux d'un pixel, espacés de 1, 2, 3 pixels
	for i in 3:
		for j in 8:
			draw_rect(Rect2(70 + i * 40 + j * (i + 2), 20, 1, 32), Color("#e8b04a"))
	# repère des pixels de jeu : une case de 16 px (une case du jeu JS)
	draw_rect(Rect2(216, 118, 16, 16), Color("#c0392b"))

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--capture")
	if i >= 0 and i + 1 < args.size():
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		var pos := DisplayServer.window_get_position()
		var size := DisplayServer.window_get_size()
		var ecran := DisplayServer.screen_get_image(DisplayServer.window_get_current_screen())
		var org := DisplayServer.screen_get_position(DisplayServer.window_get_current_screen())
		var img := ecran.get_region(Rect2i(pos - org, size)) if ecran else get_viewport().get_texture().get_image()
		img.save_png(args[i + 1])
		print("fenêtre=%s image=%sx%s fps_max=%s physique=%s rendu=%s" % [
			size, W, H, Engine.max_fps, Engine.physics_ticks_per_second,
			RenderingServer.get_current_rendering_method()])
		get_tree().quit()
