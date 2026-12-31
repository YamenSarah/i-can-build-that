shader_type spatial;
render_mode cull_disabled;
varying float h; varying float r;
void vertex() { h = UV.y; r = fract(float(INSTANCE_ID) * 0.7548); NORMAL = vec3(0.0, 1.0, 0.0); }
void fragment() {
	vec3 c = mix(vec3(0.05, 0.09, 0.02), mix(vec3(0.10, 0.16, 0.035), vec3(0.24, 0.23, 0.08), r * r), h);
	ALBEDO = c; ROUGHNESS = 0.75; SPECULAR = 0.25;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
