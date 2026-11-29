// Bruits partagés par les shaders du crépuscule (valeur, fbm, crêtes).
float hash11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
float hash21(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }

float bruit1(float x) {
	float i = floor(x), f = fract(x);
	float u = f * f * (3.0 - 2.0 * f);
	return mix(hash11(i), hash11(i + 1.0), u);
}

float bruit2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), u.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), u.x), u.y);
}

float fbm1(float x, int oct) {
	float s = 0.0, a = 0.5, n = 0.0;
	for (int i = 0; i < oct; i++) { s += a * bruit1(x); n += a; x = x * 2.03 + 11.7; a *= 0.5; }
	return s / n;
}

float fbm2(vec2 p, int oct) {
	float s = 0.0, a = 0.5, n = 0.0;
	for (int i = 0; i < oct; i++) { s += a * bruit2(p); n += a; p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 7.3; a *= 0.5; }
	return s / n;
}

// crêtes : des sommets nets (1 - |bruit|), mêlés d'un relief doux
float crete1(float x, int oct, float net) {
	float s = 0.0, a = 0.5, n = 0.0;
	for (int i = 0; i < oct; i++) {
		float r = 1.0 - abs(bruit1(x) * 2.0 - 1.0);
		s += a * mix(bruit1(x), r * r, net); n += a;
		x = x * 2.1 + 5.3; a *= 0.48;
	}
	return s / n;
}
