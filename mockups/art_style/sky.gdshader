shader_type sky;
#include "noise.gdshaderinc"
uniform vec3 top : source_color; uniform vec3 horizon : source_color; uniform vec3 low : source_color;
uniform float clouds = 0.0; // 1 soft real clouds, 2 cartoon puffs
void sky() {
	float y = EYEDIR.y;
	vec3 c = mix(horizon, top, pow(clamp(y, 0.0, 1.0), 0.6));
	if (y < 0.0) c = mix(horizon, low, clamp(-y * 6.0, 0.0, 1.0));
	if (clouds > 0.5 && y > 0.01) {
		vec3 q = vec3(EYEDIR.xz / (y + 0.18) * 1.3, 3.0);
		float n = fbm(q * 1.2) + 0.35 * (fbm(q * 5.0) - 0.45);
		c = mix(c, vec3(0.97, 0.97, 0.96), smoothstep(0.40, 0.68, n) * 0.85 * smoothstep(0.0, 0.15, y));
	}
	COLOR = c;
}
