shader_type spatial;
render_mode specular_disabled, cull_disabled;
#include "res://mockups/art_style/wood.gdshaderinc"
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 shade : source_color = vec3(0.60, 0.57, 0.70);
uniform float grainy = 0.0;
uniform float alpha_fade = 0.0;
varying vec3 w;
void vertex() { local = VERTEX; w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float k; float line = grainy > 0.0 ? wood_line(local, k) : 0.0;
	vec3 c = mix(color, color * vec3(0.78, 0.62, 0.45), smoothstep(0.55, 0.8, line) * grainy);
	c *= 0.93 + 0.14 * h13(vec3(seed, 3.0, 1.0));
	float bare = 0.0;
	if (alpha_fade > 0.0) {
		float away_from = length((w.xz - vec2(-0.1, -1.2)) * vec2(0.8, 0.75)) + (fbm(w * 0.9) - 0.45) * 3.6;
		c *= 0.85 + 0.3 * fbm(w * 1.5);
		bare = smoothstep(alpha_fade * 0.75, alpha_fade, away_from);
	}
	ALBEDO = c * (1.0 - bare); ROUGHNESS = 1.0;
	EMISSION = mix(c * shade * 0.95, vec3(0.955), bare);
}
void light() {
	float l = smoothstep(-0.05, 0.25, dot(NORMAL, LIGHT)) * smoothstep(0.3, 0.7, ATTENUATION);
	DIFFUSE_LIGHT += l * LIGHT_COLOR / PI;
}
