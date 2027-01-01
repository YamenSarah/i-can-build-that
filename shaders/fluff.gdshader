shader_type spatial;
// Insulation: soft, fibrous and a little uneven.
#include "res://shaders/noise.gdshaderinc"
uniform vec3 color : source_color = vec3(0.93, 0.62, 0.68);
uniform vec3 size = vec3(0.3);
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float fiber = noise(local * vec3(90.0, 220.0, 90.0)) - 0.5;
	float lump = noise(local * 16.0) - 0.5;
	vec3 gap = size * 0.5 - abs(local);
	float edge = max(min(gap.x, gap.y), min(max(gap.x, gap.y), gap.z));
	vec3 c = color * (1.0 + fiber * 0.30 + lump * 0.16);
	ALBEDO = c * mix(0.72, 1.0, smoothstep(0.0, 0.012, edge));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
