shader_type spatial;
#include "res://mockups/art_style/wood.gdshaderinc"
uniform float osb = 0.0;
uniform float ghost = 0.0;
varying vec3 ln;
void vertex() { local = VERTEX; ln = NORMAL; }
vec3 flakes(vec2 p) {
	vec3 c = vec3(0.55, 0.38, 0.20);
	for (int k = 0; k < 7; k++) {
		vec2 g = p * 15.0 + float(k) * vec2(3.7, 9.1); vec2 cell = floor(g);
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 i = cell + vec2(float(x), float(y)); float id = float(k);
			vec2 o = vec2(h13(vec3(i, id)), h13(vec3(i, id + 9.0)));
			float a = h13(vec3(i, id + 20.0)) * 6.283; vec2 d = g - i - o;
			d = vec2(cos(a) * d.x + sin(a) * d.y, cos(a) * d.y - sin(a) * d.x);
			float in_it = step(abs(d.x), 0.95) * step(abs(d.y), 0.22 + 0.2 * o.x);
			float s = h13(vec3(i, id + 31.0));
			vec3 f = mix(vec3(0.60, 0.41, 0.22), vec3(0.84, 0.66, 0.42), s) * (0.9 + 0.2 * vn(vec3(d.x * 3.0, d.y * 50.0, s * 50.0)));
			f *= 1.0 - 0.25 * smoothstep(0.75, 1.0, abs(d.y) / (0.22 + 0.2 * o.x));
			c = mix(c, f, in_it);
		}
	}
	return c;
}
void fragment() {
	vec3 c;
	if (osb > 0.5 && ln.y > 0.5) { c = flakes(local.xz); }
	else {
		c = wood_color(local, ln);
		vec3 p = axis < 0.5 ? local : (axis < 1.5 ? local.yzx : local.zxy);
		// Saw marks, handling dirt and fine pores.
		float pores = vn(vec3(p.x * 26.0, p.yz * 900.0 + seed));
		c *= 0.90 + 0.16 * pores;
		float dirt = smoothstep(0.55, 0.8, fbm(vec3(p.x * 2.0, p.yz * 9.0) + seed * 3.0));
		c *= 1.0 - 0.16 * dirt;
		ROUGHNESS = clamp(rough + 0.15 * (pores - 0.5), 0.0, 1.0);
	}
	ALBEDO = c; SPECULAR = 0.35;
	if (ghost > 0.5) { ALBEDO = mix(c, vec3(0.5, 0.56, 0.6), 0.5); ALPHA = 0.42; }
}
