# Les rais de lumière (étape 3e) qui suivent l'angle du soleil et passent entre les obstacles (shaders/matiere/rais.gdshader).
# Ils remplacent les rais peints du JS (lumiere.qualite = 1) et ont besoin de l'image du jeu à part (paysage à la
# résolution de l'écran : jeu_potager.gd::_paysage_ecran). Variantes (planche 3e) :
#   B : discrets, le jour seulement ; C : affirmés, plus chauds et plus longs au matin et au soir ; D : C plus fort, et
#   des rais de lune froids la nuit.
class_name Rais
extends Node

const REGLAGES := {
	"B": {"jour": 0.08, "bas": 0.12, "lune": 0.0},
	"C": {"jour": 0.13, "bas": 0.2, "lune": 0.0},
	"D": {"jour": 0.2, "bas": 0.3, "lune": 0.1},
}

var jeu: Node
var lum: Lumiere
var v: Dictionary
var mat: ShaderMaterial

func installer(scene: Node, l: Lumiere, variante: String, habillage: Node, image_jeu: Texture2D) -> void:
	jeu = scene
	lum = l
	v = REGLAGES[variante]
	name = "Rais"
	scene.add_child(self)
	lum.qualite = 1          # (les rais peints du JS laissent la place)
	var couche := CanvasLayer.new()
	couche.name = "Rais"
	couche.layer = 1
	habillage.add_child(couche)
	var r := ColorRect.new()
	r.size = Vector2(448, 252)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/matiere/rais.gdshader")
	mat.set_shader_parameter("masque", image_jeu)
	r.material = mat
	couche.add_child(r)

func _process(_d: float) -> void:
	var c := lum.cycle
	var n := c.night()
	var sb = lum.soleil_bas()
	var soleil := Vector2(448 * 0.06, -252 * 0.06)      # (le soleil de midi du JS : en haut à gauche, hors de l'image)
	var col := Color(1.0, 0.89, 0.67)
	var k: float = v.jour * (1.0 - n)
	if sb != null:
		soleil = Vector2(sb.x, sb.y)
		col = sb.glow
		k = lerpf(k, v.bas * (1.0 - n), sb.k)
	if n > 0.5 and v.lune > 0.0:
		soleil = lum.lune.position + lum.lune.texture.get_size() * 0.5
		col = Color("#a9bcff")
		k = v.lune * n
	mat.set_shader_parameter("soleil", soleil)
	mat.set_shader_parameter("couleur", col)
	mat.set_shader_parameter("intensite", k)
	mat.set_shader_parameter("temps", jeu.temps)
