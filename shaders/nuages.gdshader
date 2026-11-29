// Nuages peints : formes découpées en trois tons (lumière dorée côté soleil, mi-teinte, ombre lavande),
// bords effilochés, qui dérivent lentement. Deux usages : bancs fins près de l'horizon, grands cumulus en haut.
shader_type canvas_item;
#include "res://shaders/bruit.gdshaderinc"

uniform vec2 taille = vec2(448.0, 252.0);   // taille de la toile (unités de jeu) : l'écran, ou une longue bande cuite

uniform float cam_x = 0.0;
uniform float fx = 0.02;          // défilement avec la caméra
uniform float vitesse = 1.5;      // dérive (unités/s)
uniform vec2 echelle = vec2(0.012, 0.05);
uniform float bande_y = 0.3;      // centre de la bande (UV)
uniform float bande_h = 0.12;     // demi-hauteur de la bande
uniform float couverture = 0.55;  // plus bas = plus de nuages
uniform float droite = 0.0;       // > 0 : les nuages grossissent vers la droite (les cumulus du haut)
uniform float graine = 0.0;
uniform vec2 soleil = vec2(0.095, 0.165);
uniform vec3 lumiere : source_color = vec3(1.0, 0.88, 0.74);
uniform vec3 mi : source_color = vec3(0.86, 0.78, 0.78);
uniform vec3 ombre : source_color = vec3(0.6, 0.57, 0.66);
uniform float opacite = 0.95;
uniform float degage = 0.45;     // le ciel reste dégagé autour du soleil

float densite(vec2 p, float y, vec2 uv) {
	vec2 q = p + vec2(fbm2(p * 1.7 + graine, 3), fbm2(p * 1.7 + 9.0 + graine, 3)) * 0.9;
	float n = fbm2(q + graine, 5);
	float bande = 1.0 - smoothstep(0.0, bande_h, abs(y - bande_y));
	float c = couverture - droite * 0.2 * (uv.x - 0.55);
	float s = exp(-length((uv - soleil) * vec2(1.78, 1.0)) * 5.0) * degage;
	return n * bande - c - s;
}

void fragment() {
	vec2 px = UV * taille;
	float wx = px.x + cam_x * fx + TIME * vitesse;
	vec2 uvs = vec2(px.x / 448.0, UV.y);     // (position comme sur l'écran, même dans une longue bande)
	float grossit = mix(1.0, 1.0 + droite * 1.6, clamp(uvs.x, 0.0, 1.5));
	vec2 p = vec2(wx, px.y) * echelle / grossit;
	float d = densite(p, UV.y + droite * (clamp(uvs.x, 0.0, 1.5) - 0.6) * 0.25, uvs);
	float aa = fwidth(d) * 1.2;
	float a = smoothstep(0.0, aa + 0.02, d);
	// éclairage : la densité baisse vers le soleil → côté éclairé
	vec2 vers = normalize(soleil - uvs);
	float d2 = densite(p + vers * vec2(0.9, 0.5) * echelle * 40.0, UV.y, uvs);
	float l = clamp(0.55 + (d - d2) * 3.5, 0.0, 1.0);
	l = mix(l, 1.0 - UV.y * 0.9, 0.25);
	// trois tons, avec une frontière tremblée (pinceau)
	float t = l + (bruit2(px * 0.35) - 0.5) * 0.12;
	vec3 c = t > 0.62 ? lumiere : t > 0.38 ? mi : ombre;
	// le bord, plus clair et transparent : effilochage
	float bord = smoothstep(0.0, 0.06, d);
	c = mix(c, lumiere, (1.0 - bord) * 0.35);
	COLOR = vec4(c, a * opacite * mix(0.55, 1.0, bord));
}
