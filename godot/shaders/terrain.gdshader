shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.96;
}
