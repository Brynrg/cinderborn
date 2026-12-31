shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 fill_color : source_color = vec4(0.85, 0.18, 0.12, 0.55);
uniform float pulse = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ring = step(0.82, r) * (1.0 - step(0.98, r));
	float body = (1.0 - step(0.92, r)) * 0.42;
	float a = (ring + body) * fill_color.a * (0.82 + 0.18 * sin(pulse));
	ALBEDO = fill_color.rgb;
	ALPHA = a;
}
