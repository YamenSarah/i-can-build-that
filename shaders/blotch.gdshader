shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// Something soft on a surface, such as frost, a damp stain or a shadow under a bump.
#include "res://shaders/noise.gdshaderinc"
uniform vec4 color : source_color = vec4(1.0);
uniform vec2 size = vec2(0.3);
uniform float seed = 0.0;
// 1 draws only the edge, the way a water stain dries.
uniform float ring = 0.0;
// 1 for a round spot, 0 for one that fills its whole rectangle.
uniform float roundness = 0.0;

void fragment() {
	vec2 at = (UV - 0.5) * size;
	vec2 room = size * 0.5 - abs(at);
	float edge = min(room.x, room.y) / (min(size.x, size.y) * 0.5);
	edge = mix(edge, 1.0 - length(at / (size * 0.5)), roundness);
	edge += (noise(vec3(at * 28.0, seed)) - 0.5) * 0.5;
	float body = smoothstep(0.05, 0.55, edge);
	float rim = body * (1.0 - smoothstep(0.3, 0.8, edge));
	float crystals = 0.72 + 0.28 * noise(vec3(at * 160.0, seed + 4.0));
	ALBEDO = color.rgb;
	ALPHA = color.a * mix(body * crystals, max(rim, body * 0.45), ring);
}
