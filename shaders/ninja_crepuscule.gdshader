// Le ninja dans la lumière du crépuscule : un lisere doré sur les bords tournés vers le soleil (à gauche de l'écran),
// et une teinte d'ambiance qui l'intègre au décor. Le sprite reste en pixels nets.
shader_type canvas_item;

uniform float sens = 1.0;     // 1 : regarde à droite (sprite non retourné), -1 : retourné
uniform vec3 lisere : source_color = vec3(1.0, 0.74, 0.46);
uniform vec3 ambiance : source_color = vec3(0.92, 0.84, 0.92);
uniform float force = 0.85;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.01) discard;
	// le voisin du côté du soleil (gauche de l'écran = gauche de la texture si non retourné)
	vec2 px = TEXTURE_PIXEL_SIZE;
	float voisin = texture(TEXTURE, UV + vec2(-px.x * sens, 0.0)).a;
	float dessus = texture(TEXTURE, UV + vec2(0.0, -px.y)).a;
	float bord = max(1.0 - voisin, (1.0 - dessus) * 0.55);
	vec3 col = c.rgb * ambiance;
	col = mix(col, lisere * (0.55 + c.rgb), bord * force);
	COLOR = vec4(col, c.a);
}
