// Lumber that can bend. Every horizontal piece reads the same kind of curve:
// how far down it is at evenly spaced points along the wall.
uniform vec3 wood : source_color = vec3(0.80, 0.62, 0.40);
uniform vec3 grain : source_color = vec3(0.62, 0.44, 0.26);
uniform vec3 glow : source_color = vec3(1.0, 0.72, 0.2);
uniform float glow_amount = 0.0;
// Paints the piece, to point it out.
uniform vec3 mark : source_color = vec3(1.0);
uniform float mark_amount = 0.0;
uniform float grain_axis_x = 1.0;
uniform float seed = 0.0;
uniform float bend[33];
uniform float bend_scale = 0.0;
uniform float wall_half = 1.2192;
// Where the middle of this piece sits along its wall.
uniform float center_x = 0.0;

varying vec3 local;

float bend_at(float x) {
	float p = clamp((x + wall_half) / (2.0 * wall_half), 0.0, 1.0) * 32.0;
	int i = min(int(p), 31);
	return mix(bend[i], bend[i + 1], p - float(i));
}

void vertex() {
	local = VERTEX;
	if (bend_scale > 0.0) {
		VERTEX.y -= bend_at(VERTEX.x + center_x) * bend_scale;
	}
}

void fragment() {
	float along = mix(local.y, local.x, grain_axis_x);
	float across = mix(local.x, local.y, grain_axis_x) + local.z * 0.7;
	float wave = sin(along * 5.0 + seed * 7.0) * 0.006;
	float rings = sin((across + wave + seed * 0.13) * 420.0);
	float fine = sin((across - wave) * 1100.0 + seed) * 0.5;
	float line = smoothstep(0.2, 1.4, rings + fine);
	ALBEDO = mix(wood * (0.94 + 0.12 * fract(seed * 3.7)), grain, line * 0.45);
	ROUGHNESS = 0.85;
	ALBEDO = mix(ALBEDO, mark, mark_amount);
	EMISSION = glow * glow_amount * 0.4;
#ifdef SEE_THROUGH
	ALBEDO = mix(ALBEDO, vec3(0.35, 0.5, 0.65), 0.75);
	ALPHA = 0.4 + glow_amount * 0.2;
#endif
}
