# La végétation au vent (étape 3e) : les herbes des tranches du décor (shaders/matiere/vegetation.gdshader) et le
# feuillage du premier plan (feuillage.gdshader). Variantes (planche 3e) :
#   B : herbes seules, vent léger ; C : herbes qui s'écartent au passage du ninja ; D : C plus fort, et le premier plan
#   qui ondule aussi.
class_name Vegetation
extends Node

const REGLAGES := {
	"B": {"force": 1.0, "ecart": 0.0, "feuillage": 0.0},
	"C": {"force": 1.5, "ecart": 3.0, "feuillage": 0.0},
	"D": {"force": 2.2, "ecart": 4.0, "feuillage": 2.0},
}

var jeu: Node
var herbes: ShaderMaterial
var feuillage: ShaderMaterial

func installer(scene: Node, variante: String) -> void:
	jeu = scene
	name = "Vegetation"
	scene.add_child(self)
	var v: Dictionary = REGLAGES[variante]
	herbes = ShaderMaterial.new()
	herbes.shader = load("res://shaders/matiere/vegetation.gdshader")
	herbes.set_shader_parameter("force", v.force)
	herbes.set_shader_parameter("ecart", v.ecart)
	for nom in ["Arriere", "Avant"]:
		var n: Node2D = scene.get_node(nom)
		n.material = herbes
		for c in n.get_children():
			c.use_parent_material = true
	if v.feuillage > 0.0:
		feuillage = ShaderMaterial.new()
		feuillage.shader = load("res://shaders/matiere/feuillage.gdshader")
		feuillage.set_shader_parameter("force", v.feuillage)
		var fore: Node2D = scene.get_node("PremierPlan/Fore")
		fore.material = feuillage
		for c in fore.get_children():
			c.use_parent_material = true

func _process(_d: float) -> void:
	var t: float = jeu.temps
	herbes.set_shader_parameter("temps", t)
	herbes.set_shader_parameter("ninja", Vector2(jeu.kage.x, jeu.kage.y))
	if feuillage:
		feuillage.set_shader_parameter("temps", t)
