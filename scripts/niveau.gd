# La grille du niveau : portage de la partie « collision » de Level (src/game/level.js du jeu JS).
# Cases de 16 px ; la carte est une liste de lignes de texte (légende en tête de src/game/maps.js).
class_name Niveau
extends RefCounted

const TILE := 16

var rows: PackedStringArray
var w := 0
var h := 0
var width := 0
var height := 0
var spawn := Vector2.ZERO
var ennemis: Array = []     # TATE (E) et WARA (W) : notés, pas encore portés

func _init(carte: Array) -> void:
	var larg := 0
	for r in carte:
		larg = maxi(larg, (r as String).length())
	for r in carte:
		rows.append((r as String).rpad(larg, "."))
	h = rows.size()
	w = larg
	width = w * TILE
	height = h * TILE
	for y in h:
		var x := rows[y].find("S")
		if x >= 0:
			spawn = Vector2(x * TILE + TILE / 2.0, (y + 1) * TILE)
			rows[y] = rows[y].replace("S", ".")
		for xx in w:
			var c := rows[y][xx]
			if c == "E" or c == "W":
				ennemis.append({"type": c, "x": xx * TILE + TILE / 2.0, "y": (y + 1) * TILE})
		# (comme level.js : les éléments posés par la carte deviennent du vide dans la grille)
		for c in ["T", "E", "W", "C", "P", "G", "o", "M"]:
			rows[y] = rows[y].replace(c, ".")

## La carte relue depuis une TileMapLayer de l'éditeur (donnée « case » de chaque tuile) : ce qu'on y peint
## change la collision. Sa taille est dans la métadonnée « taille » (Vector2i, en cases).
static func depuis_cases(layer: TileMapLayer) -> Niveau:
	var taille: Vector2i = layer.get_meta("taille")
	var lignes := []
	for y in taille.y:
		var l := ""
		for x in taille.x:
			var td := layer.get_cell_tile_data(Vector2i(x, y))
			l += td.get_custom_data("case") if td else "."
		lignes.append(l)
	return Niveau.new(lignes)

func at(tx: int, ty: int) -> String:
	if tx < 0 or tx >= w:
		return "#"
	if ty < 0 or ty >= h:
		return "."
	return rows[ty][tx]

func solid(tx: int, ty: int) -> bool:
	var c := at(tx, ty)
	# (porte D, statue J, amas Q : mécaniques des chapitres, pas encore portées → pleines)
	return c == "#" or c == "=" or c == "|" or c == "B" or c == "%" or c == "K" or c == "D" or c == "J" or c == "Q"

## Passerelle « - » : on la traverse en montant, on se pose dessus en retombant (« _ » : plateforme fragile).
func ledge(tx: int, ty: int) -> bool:
	var c := at(tx, ty)
	return c == "-" or c == "_"

func _cases(b: Rect2) -> Array:
	return [floori(b.position.x / TILE), floori((b.position.x + b.size.x - 1) / TILE),
		floori(b.position.y / TILE), floori((b.position.y + b.size.y - 1) / TILE)]

## Le vide d'un ravin (« v ») : on y meurt.
func hits_void(b: Rect2) -> bool:
	var r := _cases(b)
	for ty in range(r[2], r[3] + 1):
		for tx in range(r[0], r[1] + 1):
			if at(tx, ty) == "v":
				return true
	return false

## L'eau : on y tombe dès qu'on y met les pieds (4 px sous le haut de la case).
func hits_water(b: Rect2) -> bool:
	var r := _cases(b)
	for ty in range(r[2], r[3] + 1):
		for tx in range(r[0], r[1] + 1):
			if at(tx, ty) == "~" and b.position.y + b.size.y > ty * TILE + 4:
				return true
	return false

## Les pics ne tuent que dans leur moitié basse.
func hits_spike(b: Rect2) -> bool:
	var r := _cases(b)
	for ty in range(r[2], r[3] + 1):
		for tx in range(r[0], r[1] + 1):
			var c := at(tx, ty)
			if c == "~":
				if b.position.y + b.size.y > ty * TILE + 4:
					return true
				continue
			if c != "^":
				continue
			var sx := tx * TILE + 3.0
			var sy := ty * TILE + 8.0
			if b.position.x < sx + TILE - 6 and b.position.x + b.size.x > sx and b.position.y < sy + 8 and b.position.y + b.size.y > sy:
				return true
	return false

## Ligne du premier vrai sol sous (x, y), ou -1 : eau, vide, pics, bas de la carte (groundBelow de main.js).
func ground_below(x: float, y: float) -> int:
	var tx := floori(x / 16.0)
	for ty in range(floori(y / 16.0), h):
		var c := at(tx, ty)
		if c == "~" or c == "v" or c == "^":
			return -1
		if solid(tx, ty) or ledge(tx, ty):
			return ty
	return -1
