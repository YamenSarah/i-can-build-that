shader_type canvas_item;
render_mode blend_mul, unshaded;
// Paper grain and darker corners over the whole picture. It never reads the screen, so it is cheap.
uniform sampler2D grain : repeat_enable, filter_linear;

void fragment() {
	vec2 pixels = UV / fwidth(UV);
	float speck = texture(grain, pixels / 512.0).r;
	float corner = 1.0 - 0.26 * smoothstep(0.4, 1.0, length(UV - 0.5) * 1.25);
	COLOR = vec4(vec3((0.94 + 0.12 * (speck - 0.5) + 0.03) * corner), 1.0);
}
