shader_type spatial;
#include "noise.gdshaderinc"
// kind: 0 flat, 1 flocked model grass, 2 lawn soil under grass blades, 3 gravel, 4 plywood edge, 5 canvas-smooth painted
uniform float kind = 0.0;
uniform vec3 a : source_color = vec3(0.5);
uniform vec3 b : source_color = vec3(0.4);
varying vec3 w;
varying vec3 wn;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	vec3 c = a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.2;
	if (kind > 0.5 && kind < 1.5) {
		float speck = vn(w * 95.0) * 0.6 + vn(w * 210.0) * 0.4;
		c = mix(b, a, clamp(speck * 0.9 + fbm(w * 1.3) * 0.5 - 0.15, 0.0, 1.0));
		if (wn.y < 0.7) {
			float layer = step(0.5, fract(w.y * 26.0));
			c = mix(vec3(0.72, 0.53, 0.33), vec3(0.50, 0.33, 0.18), layer) * (0.9 + 0.2 * vn(vec3(w.xz * 30.0, w.y * 200.0)));
		} else {
			float e = 0.55;
			vec3 q = w * 95.0;
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(vn(q + vec3(e,0,0)) - vn(q), 0.0, vn(q + vec3(0,0,e)) - vn(q), 0.0)).xyz * 0.9);
		}
	} else if (kind > 1.5 && kind < 2.5) {
		c = mix(b, a, smoothstep(0.25, 0.7, fbm(w * 0.9) + 0.25 * (vn(w * 40.0) - 0.5)));
		c *= 0.7 + 0.6 * vn(w * 120.0);
	} else if (kind > 2.5) {
		vec2 g = w.xz * 42.0; vec2 cell = floor(g);
		float d1 = 9.0; float d2 = 9.0; float id = 0.0;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 n = cell + vec2(float(x), float(y));
			vec2 o = vec2(h13(vec3(n, 1.0)), h13(vec3(n, 2.0)));
			float d = length(n + o - g);
			if (d < d1) { d2 = d1; d1 = d; id = h13(vec3(n, 3.0)); } else if (d < d2) { d2 = d; }
		}
		c = mix(b, a, id) * (0.35 + 0.65 * smoothstep(0.0, 0.3, d2 - d1));
	}
	ALBEDO = c;
}
