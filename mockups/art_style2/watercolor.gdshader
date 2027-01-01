shader_type canvas_item;
#include "res://mockups/art_style/noise.gdshaderinc"
uniform float steady = 0.0; // 1 keeps small numbers readable
uniform float zoom = 1.0; // picture widths per 1440 pixels
vec3 get(sampler2D t, vec2 uv) { return texture(t, uv).rgb; }
void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * size / size.x * 1440.0 * zoom; // the same grain at any resolution
	vec2 px = vec2(1.0 / (1440.0 * zoom), size.x / size.y / (1440.0 * zoom));
	vec2 wob = vec2(vn(vec3(p * 0.03, 1.0)), vn(vec3(p * 0.03, 9.0))) - 0.5;
	wob += (vec2(vn(vec3(p * 0.11, 3.0)), vn(vec3(p * 0.11, 5.0))) - 0.5) * 0.4;
	vec2 uv = UV + wob * px * mix(2.6, 0.5, steady);
	// A wash: soft average, then a darker rim where the colour changes.
	vec3 mid = vec3(0.0); vec3 wide = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 0.5236;
		mid += get(TEXTURE, uv + vec2(cos(a), sin(a)) * px * 1.6);
		wide += get(TEXTURE, uv + vec2(cos(a), sin(a)) * px * 6.0);
	}
	mid /= 12.0; wide /= 12.0;
	vec3 c = mix(get(TEXTURE, uv), mid, mix(0.45, 0.1, steady));
	float rim = clamp(dot(wide - mid, vec3(0.5)) * 2.2, 0.0, 0.35);
	// Pigment pools and granulates in the paper.
	float pool = fbm(vec3(p * 0.006, 2.0)) * 0.65 + fbm(vec3(p * 0.022, 4.0)) * 0.35;
	float tooth = vn(vec3(p * 0.55, 6.0)) * 0.6 + vn(vec3(p * 1.1, 8.0)) * 0.4;
	vec3 paper = vec3(0.972, 0.955, 0.915) * (0.972 + 0.05 * tooth);
	float ink = clamp((0.95 - dot(c, vec3(0.333))) * 1.6, 0.0, 1.0);
	float load = 0.42 + 0.72 * pool + (tooth - 0.5) * 0.28;
	vec3 stain = pow(clamp(c, 0.02, 1.0), vec3(mix(1.0, load, ink)));
	stain *= 1.0 - rim;
	vec3 o = stain * paper / vec3(0.985);
	// The painting stops short of the edge of the sheet.
	vec2 q = UV + (vec2(fbm(vec3(UV * 7.0, 1.0)), fbm(vec3(UV * 7.0, 5.0))) - 0.47) * 0.13;
	float edge = min(min(q.x, 1.0 - q.x), min(q.y, 1.0 - q.y));
	float mask = zoom > 0.9 ? smoothstep(0.022, 0.034, edge) : 1.0;
	COLOR = vec4(mix(paper, o, mask), 1.0);
}
