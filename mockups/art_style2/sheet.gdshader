shader_type spatial;
#include "res://mockups/art_style/noise.gdshaderinc"
uniform vec3 blue : source_color; varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float grid(vec2 p, float wide) { vec2 f = fwidth(p); vec2 d = abs(fract(p - 0.5) - 0.5); vec2 l = 1.0 - smoothstep(f * wide * 0.5, f * (wide * 0.5 + 1.0), d); return max(l.x, l.y); }
void fragment() {
	float fade = 1.0 - smoothstep(4.0, 12.0, length(w.xz));
	float g = grid(w.xz / 0.3048, 1.0) * 0.13 + grid(w.xz / 1.2192, 1.6) * 0.20;
	vec3 c = blue * (0.9 + 0.2 * fbm(w * 2.0));
	ALBEDO = c; ROUGHNESS = 1.0; SPECULAR = 0.0;
	EMISSION = vec3(0.65, 0.82, 1.0) * g * fade * 0.55;
}
