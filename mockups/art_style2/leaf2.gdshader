shader_type spatial;
render_mode cull_disabled;
uniform sampler2D card : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 middle = vec3(0.0);
uniform float flat_wash = 0.0;
varying vec3 n; varying float r;
void vertex() {
	n = normalize((MODEL_MATRIX * vec4(normalize(VERTEX - middle), 0.0)).xyz);
	r = fract(sin(dot(floor(VERTEX * 0.6), vec3(12.9, 78.2, 37.7))) * 43758.5);
}
void fragment() {
	vec4 t = texture(card, UV);
	ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.35;
	vec3 c = t.rgb * tint * (0.75 + 0.5 * r);
	ALBEDO = mix(c, tint * (0.7 + 0.6 * r), flat_wash);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.7; SPECULAR = 0.25;
	BACKLIGHT = c * 0.55 * (1.0 - flat_wash);
	EMISSION = ALBEDO * vec3(0.78, 0.84, 0.80) * 0.95 * flat_wash;
}
