# Le ninja à l'écran : affiche la logique de scripts/kage.gd avec un AnimatedSprite2D (kage_frames.tres).
# Le dessin reprend draw() d'Animator (sprites.js) : pieds sur l'ancrage (19, 35), position arrondie au pixel,
# miroir autour de l'ancrage pour la gauche, clignotement d'invincibilité.
class_name Ninja
extends Node2D

var kage: Kage
var arrondi := true      # au pixel de jeu (pixel art) ; false : au pixel d'écran (rendu lisse)
@onready var sprite: AnimatedSprite2D = $Sprite

## Arrondi de Math.round du JS (la moitié va vers +∞, pas « loin de zéro »).
static func rnd(v: float) -> float:
	return floor(v + 0.5)

func brancher(k: Kage) -> void:
	kage = k
	var pv: Dictionary = k.meta.pivot
	sprite.centered = false
	sprite.offset = Vector2(-pv.x, -pv.y)
	afficher()

## Après les pas de physique d'une image : la pose et la place (comme draw() du JS, une fois par image).
func afficher() -> void:
	var k := kage
	position = Vector2(rnd(k.x), rnd(k.y)) if arrondi else Vector2(k.x, k.y)
	if sprite.animation != k.anim.nom:
		sprite.animation = k.anim.nom
	sprite.frame = k.anim.frame
	sprite.scale.x = -1.0 if k.facing < 0 else 1.0
	# éclair blanc d'un coup reçu, sinon clignotement pendant l'invincibilité
	sprite.modulate = Color(8, 8, 8) if k.flash_t > 0.0 else Color.WHITE
	sprite.visible = k.flash_t > 0.0 or not (k.invuln > 0.0 and int(floor(k.invuln * 16.0)) % 2 == 0)
