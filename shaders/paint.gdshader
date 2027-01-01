shader_type spatial;
// Wall paint as it goes on. The picture holds how thick the paint is in each spot.
#include "res://shaders/noise.gdshaderinc"
uniform sampler2D thickness : filter_linear, repeat_disable;
uniform vec3 color : source_color = vec3(0.9);
uniform vec2 size = vec2(1.0);

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y);
	float thick = texture(thickness, at).r;
	vec2 place = at * size;
	float nap = noise(vec3(place * vec2(90.0, 30.0), 2.0)) - 0.5;
	float wet = smoothstep(0.28, 0.72, thick + nap * 0.35);
	ALBEDO = color * (0.98 + nap * 0.05);
	ALPHA = wet;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
