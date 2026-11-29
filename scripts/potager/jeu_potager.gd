# Une zone du Potager : la scène de jeu (jeu.gd) plus son décor exporté du jeu JS (tools/export_potager)
# et sa lumière (scripts/lumiere/ : cycle du jour, nuit, étalonnage, calque de lumière, vignette).
# Options (après `--`) : --heure matin|jour|soir|nuit (départ à cette heure), --test (panneau de test visible).
extends "res://scripts/jeu.gd"

@export var dossier := "res://assets/potager/01/"

var lumiere: Lumiere
var panneau: Node2D

func _brancher_decor() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dossier + "potager.json"))
	$Fond.brancher(d, camera, self, dossier)
	$Ombre.kage = kage
	$PremierPlan/Fore.camera = camera
	var a := OS.get_cmdline_user_args()
	lumiere = Lumiere.new()
	lumiere.name = "Lumiere"
	add_child(lumiere)
	if "--sans-lumiere" in a:      # (mesures : le Potager de l'étape 2, sans la lumière)
		lumiere.set_process(false)
		$Interface.layer = 6
		return
	lumiere.installer(self, d.lumiere, dossier)
	if "--heure" in a:
		lumiere.cycle.regler(a[a.find("--heure") + 1])
		lumiere.cycle.update(1.0 / 120.0)      # (comme le pas fait par la capture du jeu JS)
	# panneau de test (comme « Réglages » de la version test du JS) : caché dans la version joueur
	var couche := CanvasLayer.new()
	couche.layer = 7
	add_child(couche)
	panneau = Node2D.new()
	panneau.set_script(load("res://scripts/lumiere/panneau_test.gd"))
	panneau.lumiere = lumiere
	panneau.hud = hud
	panneau.visible = "--test" in a
	couche.add_child(panneau)

func _physics_process(dt: float) -> void:
	super(dt)
	if lumiere.jeu:
		lumiere.pas(dt)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F1 and OS.is_debug_build() and panneau:
		panneau.visible = not panneau.visible     # (F1 : le panneau de test, seulement hors version joueur)
		return
	super(e)
