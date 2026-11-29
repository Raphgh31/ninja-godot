# Le volume (étape 3c) : normal maps et brillance posées sur le ninja et le décor, par CanvasTexture
# (couleur + relief + brillance), éclairées par les lumières 2D de Godot.
#   ninja : --relief silhouette|zones|melange (cartes de tools/normales.gd) ;
#   décor : --relief-decor (tranches back/front, relief tiré de la luminosité et des bords).
class_name Relief
extends RefCounted

## Le ninja : une copie de ses SpriteFrames dont chaque image découpe une CanvasTexture au lieu de la planche seule.
static func ninja(sprite: AnimatedSprite2D, methode: String) -> void:
	var ct := CanvasTexture.new()
	ct.diffuse_texture = load("res://assets/kage/kage_encre.png")
	ct.normal_texture = load("res://assets/kage/kage_n_%s.png" % methode)
	ct.specular_texture = load("res://assets/kage/kage_brillance.png")
	ct.specular_color = Color(1.0, 0.92, 0.8)
	ct.specular_shininess = 0.3      # (large : un reflet de tissu, pas un point de métal)
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var src: SpriteFrames = sprite.sprite_frames
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for nom in src.get_animation_names():
		sf.add_animation(nom)
		sf.set_animation_loop(nom, src.get_animation_loop(nom))
		sf.set_animation_speed(nom, src.get_animation_speed(nom))
		for i in src.get_frame_count(nom):
			var at := AtlasTexture.new()
			at.atlas = ct
			at.region = (src.get_frame_texture(nom, i) as AtlasTexture).region
			sf.add_frame(nom, at, src.get_frame_duration(nom, i))
	var anim := sprite.animation
	var f := sprite.frame
	sprite.sprite_frames = sf
	sprite.animation = anim
	sprite.frame = f

## Le décor : chaque tranche (Sprite2D) reçoit sa normal map <tranche>_n.png.
static func decor(noeuds: Array) -> void:
	for n in noeuds:
		for s in n.get_children():
			if not s is Sprite2D or s.texture == null or s.texture is CanvasTexture:
				continue
			var chemin: String = s.texture.resource_path
			var cn := chemin.replace(".png", "_n.png")
			if not ResourceLoader.exists(cn):
				continue
			var ct := CanvasTexture.new()
			ct.diffuse_texture = s.texture
			ct.normal_texture = load(cn)
			ct.specular_color = Color(0.3, 0.3, 0.3)
			ct.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s.texture = ct
