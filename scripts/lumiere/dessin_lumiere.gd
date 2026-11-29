# Un nœud dont le dessin est confié à une fonction (fonction(ci)) : étoiles, brumes, objets, calque de lumière.
extends Node2D

var fonction: Callable

func _draw() -> void:
	if fonction.is_valid():
		fonction.call(self)
