// Une chaîne de montagnes ou de collines peinte, en parallaxe : silhouette par crêtes de bruit, flancs éclairés
// par le soleil bas (à gauche), ravines, neige en haut des grands sommets, arbres en boules sur les collines,
// brume qui monte du pied. Plein écran ; la caméra (cam) et le coefficient fx font défiler.
shader_type canvas_item;
#include "res://shaders/bruit.gdshaderinc"

uniform vec2 taille = vec2(448.0, 252.0);   // taille de la toile (unités de jeu) : l'écran, ou une longue bande cuite

uniform vec2 cam = vec2(0.0);
uniform float fx = 0.05;
uniform float fy = 0.05;
uniform float base = 190.0;        // pied de la chaîne à l'écran (unités de jeu, caméra à 0)
uniform float amp = 110.0;         // hauteur des sommets
uniform float freq = 0.006;
uniform float net = 0.8;           // 0 : doux (collines), 1 : aiguilles
uniform float graine = 0.0;
uniform float pics = 0.0;          // > 0 : quelques grands sommets isolés (comme la référence)
uniform vec3 ombre : source_color = vec3(0.44, 0.42, 0.52);
uniform vec3 lumiere : source_color = vec3(0.86, 0.74, 0.70);
uniform vec3 neige : source_color = vec3(0.97, 0.92, 0.88);
uniform vec3 neige_ombre : source_color = vec3(0.72, 0.7, 0.8);
uniform float ligne_neige = 0.0;   // part haute enneigée (0 : pas de neige)
uniform float arbres = 0.0;        // boules d'arbres sur la crête (collines)
uniform float taille_arbre = 9.0;
uniform vec3 brume : source_color = vec3(0.78, 0.72, 0.76);
uniform float lointain = 0.3;      // voile général (distance)
uniform float pied = 0.7;          // brume au pied
uniform float pied_h = 50.0;       // hauteur de la brume du pied

// le relief doux (sans détail) : sert à l'éclairage, pour que les flancs ne se zèbrent pas
float relief_doux(float x) {
	float h = fbm1(x * freq + graine, 3) * mix(1.0, 0.45, pics);
	if (pics > 0.0) {
		// grands sommets isolés : des pyramides aux flancs un peu creusés, de hauteurs variées
		float e = freq * 0.6;
		float c = floor(x * e + graine);
		float m = 0.0;
		for (int i = -2; i <= 2; i++) {
			float k = c + float(i);
			float cx = (k - graine + 0.2 + hash11(k * 3.1) * 0.6) / e;
			float w = (0.45 + hash11(k * 7.7) * 0.5) / e;
			float t = max(1.0 - abs(x - cx) / w, 0.0);
			m = max(m, pow(t, 1.6) * (0.5 + hash11(k * 1.9) * 0.55));
		}
		h = max(h, m * pics);
	}
	return h;
}

float relief(float x) {
	// le détail des crêtes s'ajoute au relief doux : arêtes, épaulements, petits pics
	float d = crete1(x * freq * 4.0 + graine * 3.0, 4, net) - 0.5;
	return relief_doux(x) + d * 0.09 * (0.4 + net);
}

float boules(float x) {
	if (arbres <= 0.0) return 0.0;
	float c = floor(x / taille_arbre), m = 0.0;
	for (int i = -2; i <= 2; i++) {
		float k = c + float(i);
		float cx = (k + 0.5 + (hash11(k) - 0.5) * 0.6) * taille_arbre;
		float r = taille_arbre * (0.55 + hash11(k * 2.3) * 0.7);
		float dx = x - cx;
		m = max(m, sqrt(max(r * r - dx * dx, 0.0)) * (0.6 + hash11(k * 5.1) * 0.6));
	}
	return m * arbres;
}

void fragment() {
	vec2 p = UV * taille;
	float wx = p.x + cam.x * fx;
	float b = base - cam.y * fy;
	float h = relief(wx);
	float top = b - h * amp - boules(wx);
	float aa = fwidth(p.y) * 0.9;
	float a = smoothstep(top - aa, top + aa, p.y);
	if (a <= 0.0) discard;
	// éclairage : la pente du relief, lue un peu à côté selon la profondeur — l'arête qui sépare l'ombre de la
	// lumière descend du sommet en serpentant, au lieu de tomber à la verticale
	float prof = p.y - top;
	float meandre = (fbm1(prof * 0.035 + wx * 0.004 + graine, 3) - 0.5) * prof * 1.1 + prof * 0.25;
	float xs = wx + meandre;
	float pente = (relief_doux(xs + 4.0) - relief_doux(xs - 4.0)) * amp / 8.0;
	// arêtes secondaires : le détail des crêtes, prolongé vers le bas en diagonale
	float sec = (relief(xs + 1.5) - relief(xs - 1.5)) * amp / 3.0 - pente;
	float l = clamp(0.42 + pente * 1.6 + sec * 0.6 * smoothstep(40.0, 5.0, prof), 0.0, 1.0);
	float sens = pente >= 0.0 ? 1.0 : -1.0;
	float rav = fbm2(vec2((wx + prof * 0.55 * sens) * 0.09, prof * 0.012), 3);
	l = clamp(l + (rav - 0.5) * 0.45 * smoothstep(0.0, 25.0, prof) * smoothstep(95.0, 35.0, prof) + (fbm2(vec2(wx, p.y) * 0.03, 3) - 0.5) * 0.15, 0.0, 1.0);
	// tons posés au pinceau : quatre paliers à frontière tremblée, fondus d'un pixel
	float t = l + (bruit2(p * vec2(0.5, 0.2)) - 0.5) * 0.08;
	float palier = smoothstep(0.24, 0.27, t) * 0.3 + smoothstep(0.46, 0.49, t) * 0.35 + smoothstep(0.66, 0.69, t) * 0.35;
	// les paliers gardent un peu du modelé continu : une touche de peinture, pas un aplat
	vec3 c = mix(ombre, lumiere, mix(palier, l, 0.3));
	// neige sur le haut des sommets
	if (ligne_neige > 0.0) {
		float limite = ligne_neige * amp * (0.7 + fbm2(vec2(wx * 0.05, 1.0), 3) * 0.6) * smoothstep(0.4, 0.75, h);
		float coulee = (fbm2(vec2(wx * 0.18, prof * 0.05), 3) - 0.5) * limite * 0.45;
		float sn = 1.0 - smoothstep(limite * 0.8, limite, prof + coulee);
		vec3 n = mix(neige_ombre, neige, smoothstep(0.4, 0.55, t));
		c = mix(c, n, sn);
	}
	// voile de distance, puis brume qui monte du pied
	c = mix(c, brume, lointain);
	float bas = smoothstep(b - pied_h, b + 6.0, p.y);
	c = mix(c, brume, bas * pied);
	COLOR = vec4(c, a);
}
