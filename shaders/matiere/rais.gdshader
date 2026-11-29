// Les rais de lumière (étape 3e) : la lumière du soleil (ou de la lune) n'atteint un pixel de JEU que si le chemin vers
// l'astre est libre (masque = transparence de l'image du jeu : la maison, les arbres, le ninja la coupent). Elle décroît
// en s'éloignant de l'astre. Là où le chemin passe entre des obstacles, des rais ; derrière eux, leurs ombres, qui
// suivent l'angle de l'astre. Ajoutée (« add ») par-dessus le paysage et le jeu, au pixel de jeu, sans dégradé lisse :
// un tramage ordonné (Bayer 4 × 4) entre quelques paliers.
shader_type canvas_item;
render_mode blend_add;

uniform sampler2D masque : filter_nearest;
uniform vec2 soleil = vec2(27.0, -15.0);    // px de jeu (peut être hors de l'image)
uniform float intensite = 0.12;
uniform float rayon = 300.0;                // décroissance autour de l'astre (px)
uniform float paliers = 6.0;
uniform float temps = 0.0;
uniform vec3 couleur : source_color = vec3(1.0, 0.89, 0.67);

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec2 p = floor(UV * vec2(448.0, 252.0)) + 0.5;
	vec2 d = soleil - p;
	float l = length(d);
	vec2 u = d / max(l, 1.0);
	float pas = min(l, 240.0) / 32.0;
	// visibilité de l'astre : la part libre du chemin, et un chemin coupé net (un obstacle plein) éteint vite
	float libre = 0.0;
	for (int i = 1; i <= 32; i++) {
		vec2 q = p + u * pas * float(i);
		float a = (q.x < 0.0 || q.y < 0.0 || q.x >= 448.0 || q.y >= 252.0) ? 0.0 : texture(masque, q / vec2(448.0, 252.0)).a;
		libre += 1.0 - a;
	}
	libre /= 32.0;
	float vis = smoothstep(0.55, 0.95, libre);
	float r = vis * exp(-l / rayon);
	r *= 0.85 + 0.15 * sin(temps * 0.35);
	// sur le décor lui-même, la lumière est plus discrète que dans l'air
	if (texture(masque, p / vec2(448.0, 252.0)).a > 0.5) r *= 0.6;
	ivec2 b = ivec2(mod(p, 4.0));
	float seuil = BAYER[b.y * 4 + b.x] / 16.0;
	r = floor(r * paliers + seuil) / paliers;
	COLOR = vec4(couleur, r * intensite);
}
