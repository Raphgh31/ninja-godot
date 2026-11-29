# Planche de comparaison : plusieurs captures côte à côte (grille), agrandies ×k (pixels nets), avec leur étiquette,
# éventuellement recadrées sur une zone (pixels de jeu).
#   Godot --headless --path . --script res://tools/planche.gd -- <sortie.png> <k> <colonnes> [x0,y0,l,h | -] <étiquette>=<image> …
# Une image plus grande que 448 × 252 (lumière à la résolution de l'écran) est d'abord ramenée à l'échelle du jeu ×k
# (recadrage compris), sans perdre son détail si k vaut son facteur.
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var sortie := a[0]
	var k := int(a[1])
	var cols := int(a[2])
	var zone := Rect2i(0, 0, 448, 252)
	if a[3] != "-":
		var p := a[3].split(",")
		zone = Rect2i(int(p[0]), int(p[1]), int(p[2]), int(p[3]))
	var items := []
	for i in range(4, a.size()):
		var kv := a[i].split("=", true, 1)
		items.append([kv[0], kv[1]])
	var lw := zone.size.x * k
	var lh := zone.size.y * k
	var marge := 6
	var bande := 16
	var lignes := ceili(items.size() / float(cols))
	var out := Image.create(cols * (lw + marge) + marge, lignes * (lh + bande + marge) + marge, false, Image.FORMAT_RGBA8)
	out.fill(Color("#0d0e13"))
	var police := ThemeDB.fallback_font
	for i in items.size():
		var img := Image.load_from_file(items[i][1])
		img.convert(Image.FORMAT_RGBA8)
		var f := img.get_width() / 448        # (1 : résolution du jeu ; 3 : résolution de l'écran)
		var r := img.get_region(Rect2i(zone.position * f, zone.size * f))
		r.resize(lw, lh, Image.INTERPOLATE_NEAREST if f <= k else Image.INTERPOLATE_LANCZOS)
		var x := marge + (i % cols) * (lw + marge)
		var y := marge + (i / cols) * (lh + bande + marge) + bande
		out.blit_rect(r, Rect2i(0, 0, lw, lh), Vector2i(x, y))
		_texte(out, items[i][0], x, y - bande + 2)
	out.save_png(sortie)
	print("planche %s : %d images, %d × %d" % [sortie.get_file(), items.size(), out.get_width(), out.get_height()])
	quit()

## Étiquette en lettres de 3 × 5 pixels agrandies ×2 (A–Z, 0–9, espace, tiret, point) : pas de police nécessaire.
const LETTRES := {
	"A": "010101111101101", "B": "110101110101110", "C": "011100100100011", "D": "110101101101110", "E": "111100110100111",
	"F": "111100110100100", "G": "011100101101011", "H": "101101111101101", "I": "111010010010111", "J": "001001001101010",
	"K": "101101110101101", "L": "100100100100111", "M": "101111111101101", "N": "110101101101101", "O": "010101101101010",
	"P": "110101110100100", "Q": "010101101110011", "R": "110101110101101", "S": "011100010001110", "T": "111010010010010",
	"U": "101101101101111", "V": "101101101101010", "W": "101101111111101", "X": "101101010101101", "Y": "101101010010010",
	"Z": "111001010100111", "0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111",
	"4": "101101111001001", "5": "111100111001111", "6": "111100111101111", "7": "111001001001001", "8": "111101111101111",
	"9": "111101111001111", " ": "000000000000000", "-": "000000111000000", ".": "000000000000010", ":": "000010000010000",
	"/": "001001010100100", "(": "010100100100010", ")": "010001001001010",
}

func _texte(img: Image, s: String, x: int, y: int) -> void:
	s = s.to_upper()
	for i in s.length():
		var g: String = LETTRES.get(s[i], LETTRES[" "])
		for j in 15:
			if g[j] == "1":
				img.fill_rect(Rect2i(x + i * 8 + (j % 3) * 2, y + (j / 3) * 2, 2, 2), Color("#e8e2d0"))
