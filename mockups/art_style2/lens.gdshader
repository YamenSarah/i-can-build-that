shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// Blurs what is far behind the building, like a camera lens. Drawn before see-through things.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float focus = 9.0;
uniform float strength = 0.009;
varying mat4 back;
void vertex() { back = INV_PROJECTION_MATRIX; POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
float away(vec2 uv, mat4 m) {
	float d = texture(depth_map, uv).r;
	vec4 v = m * vec4(uv * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
	return clamp(-v.z / max(abs(v.w), 0.00001), 0.0, 400.0);
}
void fragment() {
	float z = away(SCREEN_UV, back);
	// Leaf edges leave stray near pixels in the depth picture, so trust four far neighbours over one.
	vec2 px = 2.0 / VIEWPORT_SIZE;
	float around = min(min(away(SCREEN_UV + vec2(px.x, 0.0), back), away(SCREEN_UV - vec2(px.x, 0.0), back)), min(away(SCREEN_UV + vec2(0.0, px.y), back), away(SCREEN_UV - vec2(0.0, px.y), back)));
	z = max(z, around);
	float coc = clamp((z - focus) / z, 0.0, 1.0) * strength;
	vec3 sum = texture(screen, SCREEN_UV).rgb; float n = 1.0;
	float ratio = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	for (int i = 1; i < 48; i++) {
		float a = float(i) * 2.39996; float r = sqrt(float(i) / 48.0);
		vec2 uv = SCREEN_UV + vec2(cos(a), sin(a) * ratio) * r * coc;
		float keep = smoothstep(focus * 0.97, focus * 1.08, away(uv, back));
		sum += texture(screen, uv).rgb * keep; n += keep;
	}
	ALBEDO = sum / n;
}
