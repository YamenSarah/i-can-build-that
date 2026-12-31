shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D card : source_color;
uniform vec3 a : source_color = vec3(0.10, 0.20, 0.08);
uniform vec3 b : source_color = vec3(0.26, 0.38, 0.14);
varying float v;
varying vec3 out_n;
void vertex() { v = fract(float(INSTANCE_ID) * 0.618); out_n = INSTANCE_CUSTOM.xyz; }
void fragment() {
	vec4 t = texture(card, UV);
	ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALBEDO = mix(a, b, v * 0.6 + UV.y * 0.4) * t.r;
	NORMAL = normalize((VIEW_MATRIX * vec4(out_n, 0.0)).xyz);
	ROUGHNESS = 0.8; SPECULAR = 0.2;
	BACKLIGHT = vec3(0.12, 0.16, 0.04);
}
