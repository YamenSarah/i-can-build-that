shader_type spatial;
#include "res://mockups/art_style/noise.gdshaderinc"
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float near = 1.0 - smoothstep(1.0, 3.6, length((w.xz - vec2(0.3, -0.4)) * vec2(0.9, 1.0)) + (fbm(w * 1.7) - 0.45) * 2.4);
	vec3 d = texture(dirt, w.xz * 0.55).rgb * vec3(1.45, 1.38, 1.28);
	vec3 g = texture(turf, w.xz * 0.4).rgb * mix(vec3(1.5, 1.5, 0.8), vec3(2.6, 2.1, 1.1), fbm(w * 0.35));
	ALBEDO = mix(g, d, near); ROUGHNESS = 0.95; SPECULAR = 0.2;
}
