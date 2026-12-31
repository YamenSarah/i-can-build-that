shader_type spatial;
render_mode specular_disabled;
#include "wood.gdshaderinc"
uniform vec3 color : source_color = vec3(1.0);
uniform float is_wood = 0.0;
uniform float opacity = 1.0;
varying vec3 ln;
void vertex() { local = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 c = color;
	if (is_wood > 0.5) {
		float k;
		float line = smoothstep(0.62, 0.70, wood_line(local, k));
		c = mix(light_wood, dark_wood, line * contrast);
		c *= 0.95 + 0.1 * h13(vec3(seed, 77.0, 3.0));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
void light() {
	float l = dot(NORMAL, LIGHT);
	float a = smoothstep(0.35, 0.55, ATTENUATION);
	float band = smoothstep(0.02, 0.06, l) * a;
	band = band * 0.72 + smoothstep(0.55, 0.6, l) * a * 0.28;
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
}
