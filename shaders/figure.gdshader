shader_type spatial;
render_mode unshaded;
// A person on the plan: flat color with a chalk outline.
uniform vec3 color : source_color = vec3(0.2, 0.4, 0.6);
uniform vec3 chalk : source_color = vec3(0.82, 0.92, 1.0);

void fragment() {
	float turned = dot(NORMAL, VIEW);
	float pixel = fwidth(turned);
	ALBEDO = mix(chalk, color, smoothstep(0.34 - pixel, 0.34 + pixel, turned));
}
