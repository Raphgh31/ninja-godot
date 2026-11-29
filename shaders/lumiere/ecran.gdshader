// Le calque de lumière posé en « écran » sur l'image (mix-blend-mode: screen du jeu JS) :
// résultat = fond + lumière × (1 − fond), la lumière étant prémultipliée (rendu d'un SubViewport transparent).
// Godot n'a pas de mode de fusion « écran » : un shader de 3 lignes le fait.
shader_type canvas_item;

uniform sampler2D ecran : hint_screen_texture, filter_nearest;
uniform sampler2D calque : filter_nearest;

void fragment() {
	vec3 fond = texture(ecran, SCREEN_UV).rgb;
	vec3 l = texture(calque, UV).rgb;
	COLOR = vec4(fond + l * (1.0 - fond), 1.0);
}
