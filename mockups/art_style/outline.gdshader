shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec3 color : source_color = vec3(0.16, 0.10, 0.12);
uniform float width = 0.011;
void vertex() { VERTEX += NORMAL * width; }
void fragment() { ALBEDO = color; }
