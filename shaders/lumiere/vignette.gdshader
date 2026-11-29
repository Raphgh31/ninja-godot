// La vignette du jeu JS (.vignette de style.css) : radial-gradient(ellipse 75% 70% at 50% 48%,
// transparent 58%, rgba(14, 12, 34, 0.26) 100%).
shader_type canvas_item;

uniform float force = 0.26;

void fragment() {
	float t = length((UV - vec2(0.5, 0.48)) / vec2(0.75, 0.7));
	COLOR = vec4(14.0 / 255.0, 12.0 / 255.0, 34.0 / 255.0, force * clamp((t - 0.58) / 0.42, 0.0, 1.0));
}
