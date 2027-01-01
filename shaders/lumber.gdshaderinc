// One box of building material, in the two ways the game shows it: a chalk drawing while it is
// only on the plan, and the real thing once it is built. "built" sweeps along it from one to the
// other. All sizes are in meters.
#include "res://shaders/noise.gdshaderinc"

uniform vec3 size = vec3(1.0);
// How far along it has become real, 0 to 1.
uniform float built = 1.0;
// The direction the wood grain runs: 0 for X, 1 for Y, 2 for Z.
uniform int axis = 0;
uniform float seed = 0.0;
// Boards stacked or nailed side by side, and the direction they are stacked in.
uniform float layers = 1.0;
uniform int layer_axis = 1;
// Anything that is not wood is painted this color.
uniform vec4 paint : source_color = vec4(0.0);
// Wood flakes for the top of a floor panel.
uniform float flaky = 0.0;
uniform sampler2D flakes : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

uniform vec3 paper : source_color = vec3(0.086, 0.251, 0.447);
uniform vec3 chalk : source_color = vec3(0.82, 0.92, 1.0);
uniform vec3 light_wood : source_color = vec3(0.863, 0.733, 0.533);
uniform vec3 dark_wood : source_color = vec3(0.659, 0.455, 0.259);

uniform vec3 glow : source_color = vec3(1.0, 0.72, 0.2);
uniform float glow_amount = 0.0;
// Paints the piece, to point it out.
uniform vec3 mark : source_color = vec3(1.0);
uniform float mark_amount = 0.0;
// Fills in the outline, to ask for a tap.
uniform float beckon = 0.0;

// Every horizontal piece of a wall reads the same kind of curve: how far down it is at evenly
// spaced points along the wall.
uniform float bend[33];
uniform float bend_scale = 0.0;
uniform float wall_half = 1.2192;
// Where the middle of this piece sits along its wall.
uniform float center_x = 0.0;

const float LINE = 0.0034;
const float RING = 0.0056;

varying vec3 local;
varying vec3 facing;
varying flat vec3 whole;
varying flat float number;

float bend_at(float x) {
	float p = clamp((x + wall_half) / (2.0 * wall_half), 0.0, 1.0) * 32.0;
	int i = min(int(p), 31);
	return mix(bend[i], bend[i + 1], p - float(i));
}

void vertex() {
	local = VERTEX;
	facing = NORMAL;
	whole = size;
	number = seed;
#ifdef BATCH
	// Each piece in a batch has its own length, which its transform holds.
	vec3 stretch = vec3(length(MODEL_MATRIX[0]), length(MODEL_MATRIX[1]), length(MODEL_MATRIX[2]));
	local *= stretch;
	whole *= stretch;
	number += fract(float(INSTANCE_ID) * 0.618) * 10.0;
#endif
	if (bend_scale > 0.0) {
		VERTEX.y -= bend_at(VERTEX.x + center_x) * bend_scale;
	}
}

// Turn a direction so the grain runs along X.
vec3 with_grain(vec3 v) {
	return axis == 0 ? v : (axis == 1 ? v.yzx : v.zxy);
}

// A board sawn from a round log, so the face, the edge and the end all agree.
vec3 wood(vec3 at, vec3 board, vec3 normal, float id) {
	vec3 p = with_grain(at);
	vec3 s = with_grain(board);
	vec2 pith = (vec2(hash(vec3(id, 1.0, 2.0)), hash(vec3(id, 5.0, 3.0))) - 0.5) * 0.10;
	pith += sign(pith) * 0.022;
	vec2 q = p.yz - pith;
	q += (vec2(noise(vec3(p.x * 1.6, id * 9.0, 1.0)), noise(vec3(p.x * 1.6, id * 9.0, 7.0))) - 0.5) * 0.035;
	q += (noise(vec3(p.x * 5.0, (p.y + p.z) * 14.0, id)) - 0.5) * 0.008;
	float ring = length(q);
	float knot = 0.0;
	for (int i = 0; i < 3; i++) {
		vec3 dice = vec3(id, float(i), 11.0);
		if (hash(dice) > 0.45) {
			continue;
		}
		vec3 off = p - (vec3(hash(dice + 10.0), hash(dice + 20.0), hash(dice + 30.0)) - 0.5) * s;
		float wide = 0.007 + 0.009 * hash(dice + 40.0);
		// Knots run crosswise, so ignore the thin direction.
		off *= s.y < s.z ? vec3(0.75, 0.0, 1.0) : vec3(0.75, 1.0, 0.0);
		float away = length(off);
		ring += 0.016 * exp(-away * away / (wide * wide * 3.5));
		knot = max(knot, 1.0 - smoothstep(wide * 0.55, wide * 1.05, away));
	}
	float t = fract(ring / RING + id * 3.0);
	float line = smoothstep(0.1, 0.82, t) * (1.0 - smoothstep(0.86, 1.0, t));
	// Rings finer than a pixel would shimmer, so let them blur into their average.
	line = mix(line, 0.45, smoothstep(0.35, 0.9, fwidth(ring) / RING));
	float fiber = noise(vec3(p.x * 9.0, p.yz * 420.0)) - 0.5;
	vec3 c = mix(light_wood, dark_wood, clamp(line * 0.5 + fiber * 0.3, 0.0, 1.0));
	c *= 0.90 + 0.16 * hash(vec3(id, 77.0, 3.0));
	c *= 1.0 - 0.15 * smoothstep(0.5, 0.85, noise(vec3(p.x * 2.0, p.yz * 9.0) + id * 3.0));
	c *= 1.0 - 0.22 * step(0.8, abs(with_grain(normal).x));
	return mix(c, dark_wood * 0.42, knot * 0.85);
}

void fragment() {
	// Find which board of the stack this is, and the place on that board.
	vec3 at = local;
	vec3 board = whole;
	float id = number;
	if (layers > 1.5) {
		float step_size = whole[layer_axis] / layers;
		float index = clamp(floor(local[layer_axis] / step_size + layers * 0.5), 0.0, layers - 1.0);
		at[layer_axis] -= (index + 0.5 - layers * 0.5) * step_size;
		board[layer_axis] = step_size;
		id += index * 3.1;
	}
	// On any face one of these is zero, so the middle one is how far the nearest edge is.
	vec3 gap = board * 0.5 - abs(at);
	float edge = max(min(gap.x, gap.y), min(max(gap.x, gap.y), gap.z));
	float pixel = length(fwidth(local)) * 0.7;
	float width = max(LINE, pixel * 1.1);
	float drawn = 1.0 - smoothstep(width - pixel * 0.5, width + pixel * 0.5, edge);
	float along = with_grain(local).x / with_grain(whole).x + 0.5;
	// A ragged front of bright chalk runs ahead of the wood.
	float front = built * 1.16 - 0.08 - along - (noise(local * 60.0) - 0.5) * 0.06;

	vec3 sketch = mix(paper, chalk, drawn * (0.80 + 0.20 * noise(local * 130.0)));
	sketch = mix(sketch, vec3(0.70, 0.90, 1.0), smoothstep(0.0, 0.3, beckon) * (1.0 - drawn));
	float sweep = built > 0.0 && built < 1.0 ? smoothstep(-0.07, 0.0, front) : 0.0;
	sketch = mix(sketch, vec3(1.0), sweep * 0.9);

	if (built >= 1.0 || front > 0.0) {
		vec3 c;
		if (paint.a > 0.5) {
			c = paint.rgb;
		} else if (flaky > 0.5 && facing.y > 0.5) {
			c = texture(flakes, local.xz / 0.93).rgb;
		} else {
			c = wood(at, board, facing, id);
		}
		c *= mix(0.62, 1.0, smoothstep(0.0, 0.0022, edge + pixel * 0.6));
		ALBEDO = mix(c, mark, mark_amount);
		ROUGHNESS = 0.72;
		SPECULAR = 0.3;
		EMISSION = glow * glow_amount * 0.4;
#ifdef SEE_THROUGH
		// Weight view turns the wood back into a drawing, so the weight inside it shows.
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		vec3 tint = mix(vec3(0.42, 0.55, 0.70), glow, glow_amount * 0.6);
		EMISSION = mix(mix(tint, chalk, drawn), mark, mark_amount);
		ALPHA = mix(0.26 + glow_amount * 0.15 + mark_amount * 0.3, 0.6, drawn);
#endif
	} else {
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		EMISSION = sketch;
#ifdef SEE_THROUGH
		ALPHA = mix(0.15 + beckon, 1.0, max(drawn, sweep));
#endif
	}
}
