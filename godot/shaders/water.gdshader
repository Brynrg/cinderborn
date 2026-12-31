shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley;

uniform vec3 deep_color : source_color = vec3(0.08, 0.14, 0.18);
uniform vec3 shallow_color : source_color = vec3(0.16, 0.28, 0.32);

void fragment() {
	float w = sin(UV.x * 18.0 + TIME * 0.7) * 0.5 + sin(UV.y * 14.0 - TIME * 0.5) * 0.5;
	ALBEDO = mix(deep_color, shallow_color, 0.45 + 0.15 * w);
	ROUGHNESS = 0.72;
	METALLIC = 0.0;
	SPECULAR = 0.12;
}
