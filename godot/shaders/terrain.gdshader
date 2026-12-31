shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D ash_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D cobble_tex : source_color, filter_nearest, repeat_enable;
uniform vec3 ash_tint : source_color = vec3(0.38, 0.35, 0.32);
uniform vec3 road_tint : source_color = vec3(0.62, 0.58, 0.52);

varying vec3 world_pos;
varying vec3 world_n;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Large slabs. Nearest filtering keeps the joints hard.
	vec3 ash = texture(ash_tex, world_pos.xz * 0.05).rgb * ash_tint;
	vec3 cobble = texture(cobble_tex, world_pos.xz * 0.11).rgb * road_tint;
	float road = 1.0 - smoothstep(2.4, 3.4, abs(world_pos.z));
	float hearth = 1.0 - smoothstep(2.2, 3.4, length(world_pos.xz));
	float arena = 1.0 - smoothstep(8.5, 11.0, length(world_pos.xz - vec2(68.0, 0.0)));
	float path = max(road, max(hearth, arena));
	vec3 col = mix(ash, cobble, path);
	float up = clamp(world_n.y, 0.0, 1.0);
	col *= mix(0.78, 1.02, up);
	ALBEDO = col;
	ROUGHNESS = 0.92;
	SPECULAR = 0.08;
}
