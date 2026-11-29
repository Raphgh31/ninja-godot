// La végétation au vent (étape 3e), au pixel près, posée sur les tranches du décor (World du JS) :
//   - un brin d'herbe se reconnaît à sa teinte (le vert domine nettement : les herbes du décor sont peintes en nuances
//     éclairées, pas seulement avec la palette GRASS) ; fleurs, terre, pierre et bois ne bougent pas ;
//   - sa hauteur au-dessus de sa racine se mesure en descendant tant qu'on reste dans l'herbe ;
//   - il se couche d'un nombre ENTIER de pixels (jamais de flou), d'autant plus qu'on monte vers la pointe, selon deux
//     vagues lentes qui ne battent jamais ensemble (phase liée à la position dans le monde) ;
//   - il s'écarte quand le ninja passe dessus ;
//   - un brin déplacé laisse voir ce qui est derrière lui (la tranche arrière, le ciel) : rien n'est inventé ;
//   - garde-fous : trop court (bord d'herbe du sol), trop épais (frondaison d'un arbre, qui se déchirerait) ou sans
//     racine sur du plein (le bas d'un feuillage au-dessus du vide) : immobile.
// Recherche inverse : pour chaque pixel, on cherche parmi ses voisins de ligne le brin qui vient s'y poser.
shader_type canvas_item;

uniform float temps = 0.0;
uniform float force = 1.5;          // couchage à la pointe d'un brin de 12 px (px)
uniform float vitesse = 1.0;        // vitesse des vagues
uniform float ecart = 3.0;          // écart au passage du ninja (px, à la pointe)
uniform vec2 ninja = vec2(-1000.0); // pieds du ninja (coordonnées du monde)
uniform float hauteur_min = 3.0;

varying vec2 v_monde;
varying vec4 v_teinte;

void vertex() {
	v_monde = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_teinte = COLOR;
}

bool herbe(vec4 c) {
	if (c.a < 0.5) return false;
	float m = max(c.r, c.b);
	return c.g > 0.22 && c.g - m > 0.1 * c.g + 0.02;
}

float hauteur(sampler2D tex, vec2 uv, vec2 px) {
	float h = 0.0;
	for (int j = 1; j <= 15; j++) {
		if (!herbe(texture(tex, uv + vec2(0.0, float(j)) * px))) break;
		h += 1.0;
	}
	return h;
}

// décalage (px entiers) du brin dont un pixel est en uv (monde : w)
int decalage(sampler2D tex, vec2 uv, vec2 w, vec2 px) {
	float h = hauteur(tex, uv, px);
	if (h < hauteur_min || h >= 15.0 || texture(tex, uv + vec2(0.0, h + 1.0) * px).a < 0.5) return 0;
	float k = pow(min(h, 12.0) / 12.0, 1.6);
	float s = 0.6 * sin(temps * 0.9 * vitesse + w.x * 0.045) + 0.4 * sin(temps * 2.1 * vitesse + w.x * 0.11 + 1.3);
	float d = (0.35 + 0.65 * s) * force * k;      // (toujours un peu penchés sous le vent, jamais à contre-vent)
	float dx = w.x - ninja.x;
	float dy = abs(w.y + h - ninja.y);            // racine du brin contre les pieds du ninja
	if (abs(dx) < 14.0 && dy < 8.0) {
		d += sign(dx) * (1.0 - abs(dx) / 14.0) * ecart * min(h, 12.0) / 12.0;
	}
	return int(round(d));
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 ici = texture(TEXTURE, UV);
	vec4 res = ici;
	// rien d'herbe à portée : on ne cherche pas plus loin
	bool proche = herbe(ici);
	for (int o = 1; o <= 3 && !proche; o++) {
		proche = herbe(texture(TEXTURE, UV - vec2(float(o), 0.0) * px)) || herbe(texture(TEXTURE, UV + vec2(float(o), 0.0) * px));
	}
	if (proche) {
		if (herbe(ici) && decalage(TEXTURE, UV, v_monde, px) != 0) {
			res = vec4(0.0);           // le brin est parti : on voit derrière
		}
		for (int o = -3; o <= 3; o++) {
			if (o == 0) continue;
			vec2 uvs = UV - vec2(float(o), 0.0) * px;
			vec4 s = texture(TEXTURE, uvs);
			if (herbe(s) && decalage(TEXTURE, uvs, v_monde - vec2(float(o), 0.0), px) == o) {
				res = s;
				break;
			}
		}
	}
	COLOR = res * v_teinte;
}
