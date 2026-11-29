// Brume en nappes (étape 3e), posée entre deux plans du paysage : un bruit animé, étiré à l'horizontale, qui défile
// avec la parallaxe de son plan et un vent lent. Sa densité tient en quelques paliers nets (pas de dégradé flou) ;
// elle vit dans une bande au pied du plan qu'elle voile.
shader_type canvas_item;

uniform float temps = 0.0;
uniform float camx = 0.0;          // caméra × défilement du plan (px de jeu)
uniform float y0 = 120.0;          // bande de la nappe (px de jeu, à l'écran)
uniform float y1 = 160.0;
uniform float densite = 0.5;
uniform float vent = 3.0;          // px par seconde
uniform float graine = 0.0;
uniform float paliers = 4.0;
uniform vec3 couleur : source_color = vec3(0.9, 0.93, 0.96);

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + graine * 17.3) * 43758.5453);
}

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1.0, 0.0)), f.x), mix(hasard(i + vec2(0.0, 1.0)), hasard(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * vec2(448.0, 252.0);
	float x = p.x + camx + temps * vent;
	vec2 q = vec2(x * 0.012, p.y * 0.07 + temps * 0.015);
	float n = 0.6 * bruit(q) + 0.3 * bruit(q * 2.3 + 7.0) + 0.1 * bruit(q * 5.1 + 3.0);
	float h = y1 - y0;
	float m = smoothstep(y0, y0 + h * 0.45, p.y) * (1.0 - smoothstep(y1 - h * 0.25, y1, p.y));
	float a = clamp((n - 0.38) * 2.4, 0.0, 1.0) * m * densite;
	a = floor(a * paliers + 0.5) / paliers;
	COLOR = vec4(couleur, a * 0.55);
}
