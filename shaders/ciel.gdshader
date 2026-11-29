// Le ciel du crépuscule : pêche et or du côté du soleil, gris lavande ailleurs, soleil bas et son halo,
// grain de papier léger. Plein écran (448 × 252 unités de jeu), fixe.
shader_type canvas_item;
#include "res://shaders/bruit.gdshaderinc"

uniform vec2 soleil = vec2(0.095, 0.165);   // centre du soleil (UV)
uniform float rayon = 0.045;                 // rayon du disque (en hauteur d'image)
uniform vec3 haut : source_color = vec3(0.47, 0.46, 0.56);
uniform vec3 milieu : source_color = vec3(0.66, 0.62, 0.68);
uniform vec3 horizon : source_color = vec3(0.86, 0.72, 0.66);
uniform vec3 chaud : source_color = vec3(0.98, 0.66, 0.42);
uniform vec3 disque : source_color = vec3(1.0, 0.93, 0.74);

void fragment() {
	vec2 uv = UV;
	float asp = 448.0 / 252.0;
	// dégradé vertical (le haut fonce), plus chaud vers l'horizon
	vec3 c = mix(haut, milieu, smoothstep(0.0, 0.45, uv.y));
	c = mix(c, horizon, smoothstep(0.35, 0.8, uv.y));
	// la chaleur du soleil : large lueur orangée qui gagne tout le côté gauche
	vec2 d = (uv - soleil) * vec2(asp, 1.0);
	float r = length(d);
	float lueur = exp(-r * 2.1) * 0.95 + exp(-r * 7.0) * 0.35;
	lueur *= 0.85 + 0.3 * smoothstep(0.9, 0.0, uv.x);
	c = mix(c, chaud, clamp(lueur, 0.0, 0.92));
	// halo serré, puis le disque, au bord doux mais net
	c += vec3(1.0, 0.82, 0.55) * exp(-r * 22.0) * 0.45;
	float aa = fwidth(r) * 1.5;
	float disc = 1.0 - smoothstep(rayon - aa, rayon + aa, r);
	c = mix(c, disque, disc);
	// grain de papier : de fines variations, pour que le ciel ne soit pas un dégradé d'ordinateur
	float g = fbm2(uv * vec2(260.0, 150.0), 3) - 0.5;
	float lavis = fbm2(uv * vec2(3.0, 9.0) + 4.0, 4) - 0.5;
	c += g * 0.025 + lavis * 0.05;
	COLOR = vec4(c, 1.0);
}
