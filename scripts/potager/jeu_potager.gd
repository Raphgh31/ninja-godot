# Une zone du Potager : la scène de jeu (jeu.gd) plus son décor exporté du jeu JS (tools/export_potager).
extends "res://scripts/jeu.gd"

@export var dossier := "res://assets/potager/01/"

func _brancher_decor() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dossier + "potager.json"))
	$Fond.brancher(d, camera, self, dossier)
	$Ombre.kage = kage
	$PremierPlan/Fore.camera = camera
