shader_type spatial;
render_mode cull_disabled;
varying float h; varying float r; varying vec3 w;
void vertex() {
	h = UV.y; r = fract(float(INSTANCE_ID) * 0.7548);
	w = (MODEL_MATRIX * INSTANCE_CUSTOM).xyz;
}
void fragment() {
	vec3 green = mix(vec3(0.085, 0.13, 0.03), vec3(0.17, 0.19, 0.05), r);
	vec3 straw = vec3(0.36, 0.28, 0.13);
	vec3 c = mix(green, straw, smoothstep(0.72, 0.95, fract(r * 7.3)) * 0.9);
	ALBEDO = c * mix(0.4, 1.5, h);
	ROUGHNESS = 0.6; SPECULAR = 0.3;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + NORMAL * 0.35);
	BACKLIGHT = c * h;
}
