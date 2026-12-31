shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 core_color : source_color = vec4(1.0, 0.72, 0.28, 1.0);
uniform vec4 edge_color : source_color = vec4(0.9, 0.28, 0.06, 1.0);

void vertex() {
	float flicker = 1.0 + 0.08 * sin(TIME * 11.0 + VERTEX.y * 4.0);
	VERTEX.x *= flicker;
	VERTEX.z *= flicker;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = abs(p.x) + abs(p.y * 0.65 + 0.1);
	float flame = 1.0 - step(0.85, d);
	flame *= step(p.y, 0.72);
	float core = 1.0 - step(0.38, d);
	vec3 col = mix(edge_color.rgb, core_color.rgb, core);
	ALBEDO = col;
	ALPHA = flame * 0.92;
}
