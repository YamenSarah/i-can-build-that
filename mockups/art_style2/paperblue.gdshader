shader_type canvas_item;
#include "res://mockups/art_style/noise.gdshaderinc"
void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE; vec2 p = UV * size / size.x * 1440.0;
	vec3 c = texture(TEXTURE, UV).rgb;
	float f = vn(vec3(p.x * 0.35, p.y * 0.35, 1.0)) * 0.6 + vn(vec3(p * 0.9, 2.0)) * 0.4;
	c *= 0.93 + 0.13 * f; c += (fbm(vec3(p * 0.006, 4.0)) - 0.45) * 0.07 * vec3(0.5, 0.8, 1.2);
	c *= 1.0 - 0.28 * smoothstep(0.4, 1.0, length(UV - 0.5) * 1.25);
	COLOR = vec4(c, 1.0);
}
