shader_type sky;
#include "res://mockups/art_style/noise.gdshaderinc"
void sky() {
	vec3 q = EYEDIR * vec3(3.0, 6.0, 3.0);
	float n = fbm(q + fbm(q * 2.0) * 1.2);
	float band = smoothstep(0.02, 0.14, EYEDIR.y + (n - 0.45) * 0.25);
	COLOR = mix(vec3(0.98), vec3(0.50, 0.70, 0.86), smoothstep(0.40, 0.56, n) * band * 0.85);
}
