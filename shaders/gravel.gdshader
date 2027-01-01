shader_type spatial;
// A bed of crushed stone. It starts as chalk dots on the plan and fills in with real stones.
// Vertex color red is how high it is and green is how hard it has been packed.
#include "res://shaders/noise.gdshaderinc"
uniform float built = 1.0;
uniform vec3 paper : source_color = vec3(0.086, 0.251, 0.447);
uniform vec3 chalk : source_color = vec3(0.82, 0.92, 1.0);
uniform vec3 light_stone : source_color = vec3(0.66, 0.65, 0.62);
uniform vec3 dark_stone : source_color = vec3(0.38, 0.39, 0.42);
varying vec3 local;

const float STONE = 0.030;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 at = local.xz / STONE;
	vec2 cell = floor(at);
	float nearest = 9.0;
	float second = 9.0;
	vec2 owner = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 middle = c + 0.15 + 0.7 * vec2(hash(vec3(c, 3.0)), hash(vec3(c, 8.0)));
			float away = length(at - middle);
			if (away < nearest) {
				second = nearest;
				nearest = away;
				owner = c;
			} else if (away < second) {
				second = away;
			}
		}
	}
	float shade = hash(vec3(owner, 21.0));
	float crack = smoothstep(0.02, 0.28, second - nearest);
	// Stones finer than a few pixels would shimmer, so let them blur together.
	float far = smoothstep(0.25, 1.1, fwidth(at.x) + fwidth(at.y));
	float packed = COLOR.g;
	vec3 stone = mix(dark_stone, light_stone, mix(shade, 0.5, far * 0.6));
	stone *= mix(mix(0.42, 1.0, crack), 0.80, max(far, packed * 0.45));
	// High ground is pale and low ground is dark and bluish, so the heaps read from above.
	float high = COLOR.r * 2.0 - 1.0;
	stone = mix(stone, high > 0.0 ? vec3(1.0, 0.95, 0.84) : vec3(0.10, 0.19, 0.34), abs(high) * (high > 0.0 ? 0.34 : 0.6));
	stone *= mix(1.0, 0.80, packed);
	float front = built * 1.3 - 0.15 - (local.x / 3.2 + 0.5) - (noise(local * 9.0) - 0.5) * 0.2;
	if (built >= 1.0 || front > 0.0) {
		ALBEDO = stone;
		ROUGHNESS = 0.95;
		SPECULAR = 0.15;
	} else {
		float dot_here = 1.0 - smoothstep(0.10, 0.20, nearest);
		dot_here *= step(0.80, hash(vec3(owner, 40.0))) * (1.0 - far);
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		EMISSION = mix(paper, chalk, dot_here * 0.8);
	}
}
