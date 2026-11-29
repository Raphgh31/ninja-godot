// Le feuillage du tout premier plan (drawFore du JS : une silhouette sombre en bas de l'image) qui ondule au vent :
// le haut de la silhouette (les « bande » premiers pixels sous le bord) se couche d'un nombre entier de pixels, de plus
// en plus vers le bord, par vagues lentes dont la phase dépend de la position : jamais tout le feuillage d'un bloc.
shader_type canvas_item;

uniform float temps = 0.0;
uniform float force = 2.0;     // couchage au bord (px)
uniform float bande = 14.0;    // profondeur qui bouge (px)
uniform float vitesse = 1.0;

varying vec2 v_monde;
varying vec4 v_teinte;

void vertex() {
	v_monde = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_teinte = COLOR;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	// profondeur sous le bord de la silhouette, à cette colonne
	float p = 0.0;
	for (int j = 1; j <= 16; j++) {
		if (texture(TEXTURE, UV - vec2(0.0, float(j)) * px).a < 0.5) break;
		p += 1.0;
	}
	float k = clamp(1.0 - p / bande, 0.0, 1.0);
	float s = 0.6 * sin(temps * 0.7 * vitesse + v_monde.x * 0.035) + 0.4 * sin(temps * 1.7 * vitesse + v_monde.x * 0.09 + 2.0);
	float dx = round(s * force * k * k);
	COLOR = texture(TEXTURE, UV - vec2(dx, 0.0) * px) * v_teinte;
}
