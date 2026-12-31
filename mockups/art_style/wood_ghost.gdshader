shader_type spatial;
#include "wood.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.6, 0.72, 0.8);
varying vec3 ln;
void vertex() { local = VERTEX; ln = NORMAL; }
void fragment() { ALBEDO = mix(wood_color(local, ln), tint, 0.62); ROUGHNESS = 0.9; ALPHA = 0.5; }
