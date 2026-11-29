// Finition de l'image entière (au-dessus de tout) : étalonnage du crépuscule (ombres violettes, lumières dorées),
// rais de soleil, vignette, grain de papier. Lit l'image déjà dessinée.
shader_type canvas_item;
#include "res://shaders/bruit.gdshaderinc"

uniform sampler2D ecran : hint_screen_texture, filter_linear;
uniform vec2 soleil = vec2(0.095, 0.165);
uniform float rais = 0.07;
uniform float vignette = 0.38;
uniform float grain = 0.035;

void fragment() {
	vec3 c = texture(ecran, SCREEN_UV).rgb;
	float lum = dot(c, vec3(0.3, 0.55, 0.15));
	// étalonnage : ombres vers le violet, hautes lumières vers l'or
	c = mix(c, c * vec3(0.92, 0.86, 1.05), (1.0 - smoothstep(0.15, 0.55, lum)) * 0.5);
	c = mix(c, c * vec3(1.06, 1.0, 0.9), smoothstep(0.55, 0.95, lum) * 0.5);
	// rais : des bandes douces qui partent du soleil
	vec2 d = (UV - soleil) * vec2(448.0 / 252.0, 1.0);
	float ang = atan(d.y, d.x);
	float bandes = smoothstep(0.45, 0.9, bruit1(ang * 9.0 + TIME * 0.03) * bruit1(ang * 23.0 - TIME * 0.05) * 1.8);
	float portee = exp(-length(d) * 1.6) * smoothstep(-0.2, 0.6, d.y + 0.1);
	c += vec3(1.0, 0.78, 0.5) * bandes * portee * rais;
	// vignette, plus marquée en bas (le premier plan sombre)
	vec2 v = UV - vec2(0.5, 0.45);
	c *= 1.0 - vignette * smoothstep(0.35, 0.95, length(v * vec2(1.0, 1.25)));
	// grain de papier
	c += (hash21(floor(FRAGCOORD.xy) + floor(TIME * 12.0)) - 0.5) * grain;
	COLOR = vec4(c, 1.0);
}
