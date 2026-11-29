# Normal maps (et cartes de brillance) générées SANS retouche, pour l'éclairage 2D de Godot (CanvasTexture).
# Relançable après chaque import (tools\import_kage.cmd, export du Potager).
#   Godot --headless --path . --script res://tools/normales.gd -- kage    → assets/kage/kage_n_{silhouette,zones,melange}.png, kage_brillance.png
#   Godot --headless --path . --script res://tools/normales.gd -- decor   → assets/potager/01/{back,front}_i_n.png
# Méthodes pour le ninja (même disposition que kage_sheet.png) :
#   silhouette : relief tiré de la distance au bord du dessin (un dôme arrondi) ;
#   zones      : un relief et une brillance par partie (slots de kage_sheet_index.png : capuche, peau, tenue, sabre…),
#                chaque zone bombée depuis sa propre frontière ;
#   melange    : les deux.
# Décor : relief tiré de la luminosité (le clair ressort) et des bords (les formes s'arrondissent), adouci.
# Encodage : convention OpenGL (vert = haut), comme Godot l'attend.
extends SceneTree

# par partie : [relief, brillance]
const PARTIES := {
	"outline": [0.0, 0.15], "hood": [1.0, 0.5], "mask": [0.9, 0.4], "skin": [0.75, 0.3], "eyes": [0.6, 0.9],
	"outfit": [0.85, 0.45], "bracers": [0.65, 0.65], "belt": [0.5, 0.5], "shoes": [0.55, 0.45], "scarf": [0.45, 0.35],
	"blade": [0.25, 1.0], "hilt": [0.45, 0.55], "accessory": [0.5, 0.3], "fx": [0.0, 0.0], "hat": [0.9, 0.2],
	"cord": [0.3, 0.2], "gear": [0.6, 0.4], "gear2": [0.6, 0.4], "halo": [0.0, 0.0],
}
const INF := 1e9

func _init() -> void:
	var quoi := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "kage"
	var t0 := Time.get_ticks_msec()
	if quoi == "kage":
		kage()
	else:
		decor()
	print("normales (%s) : %d ms" % [quoi, Time.get_ticks_msec() - t0])
	quit()

## Distance (chanfrein 3-4, en pixels) aux pixels « sources » (src[i] = true) ; deux passes.
func distance(w: int, h: int, src: PackedByteArray) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(w * h)
	for i in w * h:
		d[i] = 0.0 if src[i] else INF
	for y in h:
		for x in w:
			var i := y * w + x
			var v := d[i]
			if x > 0: v = minf(v, d[i - 1] + 1.0)
			if y > 0:
				v = minf(v, d[i - w] + 1.0)
				if x > 0: v = minf(v, d[i - w - 1] + 1.4142)
				if x < w - 1: v = minf(v, d[i - w + 1] + 1.4142)
			d[i] = v
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			var i := y * w + x
			var v := d[i]
			if x < w - 1: v = minf(v, d[i + 1] + 1.0)
			if y < h - 1:
				v = minf(v, d[i + w] + 1.0)
				if x < w - 1: v = minf(v, d[i + w + 1] + 1.4142)
				if x > 0: v = minf(v, d[i + w - 1] + 1.4142)
			d[i] = v
	return d

## Normal map d'une carte de hauteur (pixels hors forme : hauteur 0 ; force s).
func normales(w: int, h: int, haut: PackedFloat32Array, plein: PackedByteArray, s: float) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var i := y * w + x
			if not plein[i]:
				continue
			var hl := haut[i - 1] if x > 0 else 0.0
			var hr := haut[i + 1] if x < w - 1 else 0.0
			var hu := haut[i - w] if y > 0 else 0.0
			var hd := haut[i + w] if y < h - 1 else 0.0
			var n := Vector3(-(hr - hl) * 0.5 * s, (hd - hu) * 0.5 * s, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))
	return img

func kage() -> void:
	var dos := "res://assets/kage/"
	var idx := Image.load_from_file(dos + "kage_index.png")
	idx.convert(Image.FORMAT_RGBA8)
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("C:/Jeux/ninja-video-game/assets/characters/kage/kage.json"))
	var partie := {}
	var noms := []
	for s in meta.slots:
		if not s.part in noms:
			noms.append(s.part)
		partie[int(s.index)] = noms.find(s.part)
	var w := idx.get_width()
	var h := idx.get_height()
	var plein := PackedByteArray()
	var part := PackedInt32Array()
	plein.resize(w * h)
	part.resize(w * h)
	for y in h:
		for x in w:
			var c := idx.get_pixel(x, y)
			var i := y * w + x
			plein[i] = 1 if c.a8 > 0 else 0
			part[i] = partie.get(c.r8, -1) if c.a8 > 0 else -1
	# 1. silhouette : distance au vide → dôme (rayon 5 px)
	var vide := PackedByteArray()
	vide.resize(w * h)
	for i in w * h:
		vide[i] = 0 if plein[i] else 1
	var dv := distance(w, h, vide)
	var h_sil := PackedFloat32Array()
	h_sil.resize(w * h)
	for i in w * h:
		h_sil[i] = sqrt(clampf(dv[i] / 5.0, 0.0, 1.0)) * 4.0 if plein[i] else 0.0
	# 2. zones : distance à la frontière de sa partie → dôme par zone, haussé du relief de la partie
	var bord := PackedByteArray()
	bord.resize(w * h)
	for y in h:
		for x in w:
			var i := y * w + x
			if not plein[i]:
				bord[i] = 1
				continue
			var p := part[i]
			var b := 0
			for o in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
				var xx: int = x + o[0]
				var yy: int = y + o[1]
				if xx < 0 or yy < 0 or xx >= w or yy >= h or part[yy * w + xx] != p:
					b = 1
			bord[i] = b
	var dz := distance(w, h, bord)
	var h_zon := PackedFloat32Array()
	h_zon.resize(w * h)
	var brillance := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var i := y * w + x
			if not plein[i]:
				continue
			var nom: String = noms[part[i]] if part[i] >= 0 else "outline"
			var pr: Array = PARTIES.get(nom, [0.5, 0.2])
			h_zon[i] = (sqrt(clampf(dz[i] / 3.0, 0.0, 1.0)) * 0.7 + 0.3) * pr[0] * 4.0
			brillance.set_pixel(x, y, Color(pr[1], pr[1], pr[1], 1.0))
	var h_mel := PackedFloat32Array()
	h_mel.resize(w * h)
	for i in w * h:
		h_mel[i] = h_sil[i] * 0.6 + h_zon[i] * 0.55
	normales(w, h, h_sil, plein, 1.0).save_png(dos + "kage_n_silhouette.png")
	normales(w, h, h_zon, plein, 1.0).save_png(dos + "kage_n_zones.png")
	normales(w, h, h_mel, plein, 1.0).save_png(dos + "kage_n_melange.png")
	brillance.save_png(dos + "kage_brillance.png")
	print("parties : ", noms)

func decor() -> void:
	var dos := "res://assets/potager/01/"
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dos + "potager.json"))
	for t in d.tranches:
		for cle in ["back", "front"]:
			if t[cle] == null:
				continue
			var img := Image.load_from_file(dos + t[cle])
			img.convert(Image.FORMAT_RGBA8)
			var w := img.get_width()
			var h := img.get_height()
			var plein := PackedByteArray()
			plein.resize(w * h)
			var vide := PackedByteArray()
			vide.resize(w * h)
			var lum := PackedFloat32Array()
			lum.resize(w * h)
			for y in h:
				for x in w:
					var c := img.get_pixel(x, y)
					var i := y * w + x
					plein[i] = 1 if c.a8 > 127 else 0
					vide[i] = 0 if plein[i] else 1
					lum[i] = c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			var dv := distance(w, h, vide)
			# hauteur : le clair ressort (lissé sur 3 × 3), les formes s'arrondissent sur 4 px depuis leur bord
			var haut := PackedFloat32Array()
			haut.resize(w * h)
			for y in range(1, h - 1):
				for x in range(1, w - 1):
					var i := y * w + x
					if not plein[i]:
						continue
					var m := 0.0
					for o in [-w - 1, -w, -w + 1, -1, 0, 1, w - 1, w, w + 1]:
						m += lum[i + o]
					haut[i] = (m / 9.0) * 2.2 + sqrt(clampf(dv[i] / 4.0, 0.0, 1.0)) * 1.6
			normales(w, h, haut, plein, 1.0).save_png(dos + t[cle].replace(".png", "_n.png"))
	print("%d tranches" % d.tranches.size())
