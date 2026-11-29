// L'étalonnage du matin et du soir (grade() de daylight.js), posé en « produit » sur toute l'image :
// un dégradé vertical du haut (top) au bas (low), qui réchauffe et assombrit sans ternir.
shader_type canvas_item;
render_mode blend_mul;

uniform vec3 haut : source_color = vec3(1.0);
uniform vec3 bas : source_color = vec3(1.0);

void fragment() {
	COLOR = vec4(mix(haut, bas, UV.y), 1.0);
}
