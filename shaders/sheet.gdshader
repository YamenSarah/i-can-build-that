shader_type spatial;
// The sheet of blueprint paper that everything stands on, ruled in feet. It takes shadows.
#include "res://shaders/noise.gdshaderinc"
uniform vec3 paper : source_color = vec3(0.086, 0.251, 0.447);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float ruled(vec2 at, float wide) {
	vec2 pixel = fwidth(at);
	vec2 off = abs(fract(at - 0.5) - 0.5);
	vec2 line = 1.0 - smoothstep(pixel * wide * 0.5, pixel * (wide * 0.5 + 1.0), off);
	return max(line.x, line.y);
}

void fragment() {
	float fade = 1.0 - smoothstep(5.0, 15.0, length(VERTEX));
	float lines = ruled(world.xz / 0.3048, 1.0) * 0.13 + ruled(world.xz / 1.2192, 1.6) * 0.20;
	ALBEDO = paper * mix(1.0, 0.94 + 0.12 * noise(world * 3.0), fade);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = vec3(0.65, 0.82, 1.0) * lines * fade * 0.55;
}
