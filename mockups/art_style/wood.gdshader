shader_type spatial;
#include "wood.gdshaderinc"
varying vec3 ln;
void vertex() { local = VERTEX; ln = NORMAL; }
void fragment() { ALBEDO = wood_color(local, ln); ROUGHNESS = rough; SPECULAR = 0.3; }
