// Nappe de brume : bande horizontale effilochée qui dérive lentement entre deux plans.
shader_type canvas_item;
#include "res://shaders/bruit.gdshaderinc"

uniform vec2 taille = vec2(448.0, 252.0);   // taille de la toile (unités de jeu) : l'écran, ou une longue bande cuite

uniform vec2 cam = vec2(0.0);
uniform float fx = 0.2;
uniform float centre = 180.0;   // y du centre (unités, caméra à 0)
uniform float epaisseur = 26.0;
uniform float vitesse = 2.0;
uniform vec3 couleur : source_color = vec3(0.86, 0.8, 0.82);
uniform float force = 0.75;
uniform float graine = 0.0;

void fragment() {
	vec2 p = UV * taille;
	float wx = p.x + cam.x * fx + TIME * vitesse;
	float y = p.y + cam.y * fx;
	float bande = 1.0 - smoothstep(0.0, epaisseur, abs(y - centre - (fbm2(vec2(wx * 0.01, graine), 3) - 0.5) * 18.0));
	float n = fbm2(vec2(wx * 0.018, y * 0.07) + graine, 5);
	float d = smoothstep(0.35, 0.75, n * bande + bande * 0.25);
	COLOR = vec4(couleur, d * force);
}
