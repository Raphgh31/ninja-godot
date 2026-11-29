# Une étape dessinée du fond du Potager (nuages, oiseaux, fumées, haie, voiles) : son rôle est dessiné par
# le CanvasLayer parent (fond_potager.gd), à sa place dans l'ordre des enfants.
extends Node2D

@export var role := ""

func _draw() -> void:
	get_parent().dessiner(role, self)
