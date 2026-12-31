#include "noise.gdshaderinc"
// A board sawn from a round log, so face grain, edge grain and end grain all agree.
uniform vec3 light_wood : source_color = vec3(0.86, 0.70, 0.48);
uniform vec3 dark_wood : source_color = vec3(0.66, 0.45, 0.25);
uniform float ring_size = 0.008;
uniform float contrast = 0.6;
uniform float knots = 0.0;
uniform float weather = 0.0;
uniform float fibre = 0.3;
uniform float rough = 0.7;
uniform float axis = 0.0;
uniform float seed = 0.0;
uniform vec3 size = vec3(1.0);
varying vec3 local;

float wood_line(vec3 v, out float knot) {
	vec3 p = axis < 0.5 ? v : (axis < 1.5 ? v.yzx : v.zxy);
	vec3 s = axis < 0.5 ? size : (axis < 1.5 ? size.yzx : size.zxy);
	vec2 pith = (vec2(h13(vec3(seed, 1.0, 2.0)), h13(vec3(seed, 5.0, 3.0))) - 0.5) * 0.10;
	pith += sign(pith) * 0.022;
	vec2 q = p.yz - pith;
	q += (vec2(vn(vec3(p.x * 1.6, seed * 9.0, 1.0)), vn(vec3(p.x * 1.6, seed * 9.0, 7.0))) - 0.5) * 0.035;
	q += (vec2(vn(vec3(p.x * 5.0, p.y * 14.0, seed)), vn(vec3(p.x * 5.0, p.z * 14.0, seed + 4.0))) - 0.5) * 0.008;
	float r = length(q);
	knot = 0.0;
	if (knots > 0.0) {
		for (int i = 0; i < 5; i++) {
			float a = h13(vec3(seed, float(i), 11.0));
			if (a > knots) { continue; }
			vec3 k = (vec3(h13(vec3(seed, float(i), 21.0)), h13(vec3(seed, float(i), 31.0)), h13(vec3(seed, float(i), 41.0))) - 0.5) * s;
			float big = 0.007 + 0.009 * h13(vec3(seed, float(i), 51.0));
			// Knots run crosswise, so ignore the thin direction.
			vec3 d3 = p - k;
			if (s.y < s.z) { d3.y = 0.0; } else { d3.z = 0.0; }
			d3.x *= 0.75;
			float d = length(d3);
			r += 0.016 * exp(-d * d / (big * big * 3.5));
			knot = max(knot, 1.0 - smoothstep(big * 0.55, big * 1.05, d + 0.003 * vn(v * 300.0)));
		}
	}
	float t = fract(r / ring_size + seed * 3.0);
	return smoothstep(0.1, 0.82, t) * (1.0 - smoothstep(0.86, 1.0, t));
}

vec3 wood_color(vec3 v, vec3 n) {
	float knot;
	float line = wood_line(v, knot);
	vec3 p = axis < 0.5 ? v : (axis < 1.5 ? v.yzx : v.zxy);
	vec3 m = axis < 0.5 ? n : (axis < 1.5 ? n.yzx : n.zxy);
	float f = vn(vec3(p.x * 9.0, p.yz * 420.0)) - 0.5;
	vec3 c = mix(light_wood, dark_wood, clamp(line * contrast + f * fibre, 0.0, 1.0));
	c *= 0.92 + 0.16 * h13(vec3(seed, 77.0, 3.0));
	c = mix(c, c * vec3(1.04, 0.95, 0.86), h13(vec3(seed, 7.0, 13.0)) * 0.6);
	c *= 1.0 - 0.22 * step(0.8, abs(m.x)); // end grain drinks light
	c = mix(c, dark_wood * 0.42, knot * 0.85);
	float w = fbm(v * 3.0 + seed) ;
	c = mix(c, c * vec3(0.74, 0.74, 0.76), weather * smoothstep(0.35, 0.75, w));
	return c;
}
