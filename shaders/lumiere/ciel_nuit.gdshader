// Le ciel par-dessus celui du jour (backdrop() de daylight.js) : ciel nocturne (alpha = nuit), puis au matin et
// au soir le ciel du soleil bas (dégradé vertical), son halo et son disque. Couches accumulées « source-over ».
shader_type canvas_item;

uniform float nuit = 0.0;
uniform float soleil_a = 0.0;        // sun.k (0 : pas de soleil bas)
uniform vec2 soleil = vec2(58.0, 100.0);
uniform float chaud = 1.0;           // sun.hot
uniform vec3 haut : source_color;
uniform vec3 milieu : source_color;
uniform vec3 bas : source_color;
uniform vec3 coeur : source_color;
uniform vec3 halo : source_color;

void couche(inout vec4 acc, vec3 c, float a) {
	a = clamp(a, 0.0, 1.0);
	acc.rgb = c * a + acc.rgb * (1.0 - a);
	acc.a = a + acc.a * (1.0 - a);
}

vec4 degrade3(float t, vec3 c0, float a0, float t1, vec3 c1, float a1, vec3 c2, float a2) {
	if (t <= t1) { float k = clamp(t / t1, 0.0, 1.0); return vec4(mix(c0, c1, k), mix(a0, a1, k)); }
	float k = clamp((t - t1) / (1.0 - t1), 0.0, 1.0);
	return vec4(mix(c1, c2, k), mix(a1, a2, k));
}

void fragment() {
	vec2 p = UV * vec2(448.0, 252.0);
	vec4 acc = vec4(0.0);
	// le ciel de nuit : #0a0f26 → #1d2350 (60 %) → #2f3466, sur 80 % de la hauteur
	vec4 g = degrade3(p.y / (252.0 * 0.8), vec3(0.039, 0.059, 0.149), 1.0, 0.6, vec3(0.114, 0.137, 0.314), 1.0, vec3(0.184, 0.204, 0.4), 1.0);
	couche(acc, g.rgb, nuit);
	if (soleil_a > 0.0) {
		vec4 s = degrade3(p.y / (252.0 * 0.72), haut, 0.45 * soleil_a, 0.55, milieu, 0.6 * soleil_a, bas, 0.85 * soleil_a);
		couche(acc, s.rgb, s.a);
		float r = length(p - soleil) / (252.0 * 0.0 + 448.0 * 0.5);
		vec4 h;
		if (r < 0.08) h = vec4(mix(coeur, halo, r / 0.08), mix(0.9 * soleil_a, 0.55 * soleil_a * chaud, r / 0.08));
		else if (r < 0.4) h = vec4(halo, mix(0.55 * soleil_a * chaud, 0.16 * soleil_a * chaud, (r - 0.08) / 0.32));
		else h = vec4(halo, mix(0.16 * soleil_a * chaud, 0.0, clamp((r - 0.4) / 0.6, 0.0, 1.0)));
		couche(acc, h.rgb, h.a);
		// le disque (rayon 8, au pixel arrondi)
		float dd = length(p - floor(soleil + 0.5));
		couche(acc, coeur, min(1.0, soleil_a * 1.3) * clamp(8.5 - dd, 0.0, 1.0));
	}
	COLOR = acc.a > 0.0 ? vec4(acc.rgb / acc.a, acc.a) : vec4(0.0);
}
