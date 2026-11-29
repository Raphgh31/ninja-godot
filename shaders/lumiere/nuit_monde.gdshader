// La nuit sur le monde (night() de daylight.js) : une ombre bleue percée de flaques de lumière autour des sources,
// puis la teinte chaude de ces flaques. Posé sur tout ce qui est « le monde » (tranches, objets, ninja, premier
// plan) : comme le « source-atop » du JS, le fond (ciel et plans) garde sa propre nuit.
shader_type canvas_item;

uniform float sombre = 0.0;          // 0.66 × nuit^1.6
uniform float nuit = 0.0;
uniform int nb = 0;
uniform vec4 sources[48];            // x, y (pixels de l'image), R = 52 × r, k × vacillement
uniform vec3 couleur_nuit : source_color = vec3(0.0627, 0.0784, 0.1804);   // #10142e

void fragment() {
	vec4 c = COLOR;      // (dans Godot 4, COLOR contient déjà texture × teinte)
	if (nuit >= 0.01 && c.a > 0.0) {
		vec2 p = SCREEN_UV * vec2(448.0, 252.0);
		float a = sombre;
		vec3 cw = vec3(0.0);
		float aw = 0.0;
		for (int i = 0; i < nb; i++) {
			vec4 s = sources[i];
			float d = length(p - s.xy);
			// trou dans l'ombre : dégradé radial 0,78 k → 0 sur R (« destination-out »)
			a *= 1.0 - clamp(0.78 * s.w * (1.0 - d / s.z), 0.0, 1.0);
			// teinte chaude : 0,34 k n → 0 sur 0,8 R, accumulée « source-over »
			float w = clamp(0.34 * s.w * nuit * (1.0 - d / (0.8 * s.z)), 0.0, 1.0);
			cw = vec3(1.0, 0.6667, 0.3529) * w + cw * (1.0 - w);
			aw = w + aw * (1.0 - w);
		}
		vec3 r = mix(c.rgb, couleur_nuit, a);
		r = r * (1.0 - aw) + cw;
		c.rgb = r;
	}
	COLOR = c;
}
