shader_type spatial;
#include "noise.gdshaderinc"
// Painted wood, foam, felt and steel, by bump size and strength.
uniform vec3 color : source_color = vec3(0.5);
uniform float bump = 0.0;
uniform float bump_size = 60.0;
uniform float mottle = 0.0;
uniform float rough = 0.7;
uniform float metal = 0.0;
varying vec3 p;
void vertex() { p = VERTEX + NODE_POSITION_WORLD; }
void fragment() {
	float n = vn(p * bump_size);
	ALBEDO = color * (1.0 - mottle + mottle * 2.0 * mix(n, fbm(p * 5.0), 0.4));
	if (bump > 0.0) {
		vec3 q = p * bump_size; float e = 0.4;
		vec3 g = vec3(vn(q + vec3(e,0,0)), vn(q + vec3(0,e,0)), vn(q + vec3(0,0,e))) - n;
		NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(g, 0.0)).xyz * bump);
	}
	ROUGHNESS = rough; METALLIC = metal;
}
