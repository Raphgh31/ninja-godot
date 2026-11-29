# La brume en nappes et la profondeur atmosphérique (étape 3e) : des nappes (shaders/matiere/brume.gdshader) posées
# entre les plans du paysage, plus denses au loin et le matin, de la couleur du ciel à l'heure qu'il est.
# Variantes (planche 3e) : B une nappe (entre les monts et le pied des collines), légère ; C deux nappes ; D trois
# nappes, plus denses. (La brume du JS — brumes de daylight.js — reste en dessous dans toutes.)
class_name Brume
extends Node

const REGLAGES := {
	"B": {"plans": ["Mid"], "densite": 0.6},
	"C": {"plans": ["Mid", "Foot"], "densite": 0.8},
	"D": {"plans": ["Mid", "Foot", "Village"], "densite": 1.1},
}
# par plan : épaisseur relative (plus dense au loin)
const LOIN := {"Mid": 1.0, "Foot": 0.75, "Village": 0.5}
const NOMS_PLANS := {"Mid": "mid", "Foot": "foot", "Village": "village"}

var jeu: Node
var lum: Lumiere
var fond: Node
var nappes: Array = []      # [ColorRect, nom du plan]
var v: Dictionary

func installer(scene: Node, l: Lumiere, variante: String) -> void:
	jeu = scene
	lum = l
	fond = l.fond_noeud
	v = REGLAGES[variante]
	name = "Brume"
	scene.add_child(self)
	var g := 0.0
	for nom in v.plans:
		var r := ColorRect.new()
		r.name = "Nappe" + nom
		r.size = Vector2(448, 252)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/matiere/brume.gdshader")
		m.set_shader_parameter("graine", g)
		r.material = m
		fond.add_child(r)
		fond.move_child(r, fond.get_node(nom).get_index() + 1)      # (juste devant le plan qu'elle voile)
		nappes.append([r, nom])
		g += 1.0

## La couleur de la brume : celle du bas du ciel à l'heure qu'il est.
func _couleur() -> Color:
	var c := lum.cycle
	var col := Color8(222, 232, 242)
	col = col.lerp(Color8(255, 218, 196), c.dawn())
	col = col.lerp(Color8(246, 196, 170), c.eve())
	col = col.lerp(Color8(70, 82, 126), c.night())
	return col

func _process(_d: float) -> void:
	var c := lum.cycle
	var t: float = jeu.temps
	var heure := 0.55 + 1.0 * c.dawn() + 0.3 * c.eve() + 0.05 * c.night()
	var col := _couleur()
	var cam: Vector2 = jeu.camera.cam
	for e in nappes:
		var r: ColorRect = e[0]
		var nom: String = e[1]
		var p: Dictionary = fond.d.plans[NOMS_PLANS[nom]]
		var base: float = fond.plane_y(NOMS_PLANS[nom]) + p.base
		var m := r.material as ShaderMaterial
		m.set_shader_parameter("temps", t)
		m.set_shader_parameter("camx", cam.x * p.fx)
		m.set_shader_parameter("y0", base - 34.0)
		m.set_shader_parameter("y1", base + 8.0)
		m.set_shader_parameter("densite", v.densite * LOIN[nom] * heure)
		m.set_shader_parameter("couleur", col)
