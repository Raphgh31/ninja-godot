// Les plans du paysage la nuit, au matin et au soir (backdrop() de daylight.js) : assombris vers le bleu de la nuit
// (« source-atop » #141a3c, 0,68 × nuit^1.6), puis rosis par le soleil bas (0,2 × force).
shader_type canvas_item;

uniform float a_nuit = 0.0;
uniform vec3 nuit_terre : source_color = vec3(0.0784, 0.102, 0.2353);   // #141a3c
uniform float a_rose = 0.0;
uniform vec3 rose : source_color = vec3(1.0, 0.6627, 0.5412);

void fragment() {
	vec4 c = COLOR;      // (dans Godot 4, COLOR contient déjà texture × teinte)
	c.rgb = mix(c.rgb, nuit_terre, a_nuit);
	c.rgb = mix(c.rgb, rose, a_rose);
	COLOR = c;
}
