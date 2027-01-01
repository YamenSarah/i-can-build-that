shader_type canvas_item;
#include "res://mockups/art_style/noise.gdshaderinc"
uniform vec3 lift : source_color = vec3(0.0); uniform vec3 gain = vec3(1.0);
uniform float vignette = 0.3; uniform float grain = 0.02; uniform float contrast = 1.05; uniform float saturation = 1.0;
void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb * gain + lift;
	c = (c - 0.45) * contrast + 0.45;
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, saturation);
	c *= 1.0 - vignette * smoothstep(0.35, 0.95, length(UV - 0.5) * 1.25);
	c += (vn(vec3(UV / TEXTURE_PIXEL_SIZE * 0.6, 1.0)) - 0.5) * grain;
	COLOR = vec4(c, 1.0);
}
