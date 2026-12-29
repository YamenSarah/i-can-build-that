shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled;
// Pulses travel along +Y of a unit box that is stretched to fit each path.
uniform vec3 color : source_color = vec3(0.95, 0.36, 0.02);
uniform float path_length = 1.0;
varying float along;

void vertex() {
	along = VERTEX.y + 0.5;
}

void fragment() {
	float pulse = fract(along * path_length * 4.0 - TIME * 1.2);
	float bright = smoothstep(0.35, 0.9, pulse) * (1.0 - smoothstep(0.92, 1.0, pulse));
	ALBEDO = mix(color, vec3(1.0, 0.9, 0.35), bright);
	ALPHA = 0.8 + bright * 0.2;
}
