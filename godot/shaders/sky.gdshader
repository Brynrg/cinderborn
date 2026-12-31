shader_type sky;

uniform vec3 zenith : source_color = vec3(0.10, 0.12, 0.16);
uniform vec3 horizon : source_color = vec3(0.42, 0.28, 0.20);
uniform vec3 dusk : source_color = vec3(0.62, 0.34, 0.18);

void sky() {
	float h = clamp(EYEDIR.y, -0.1, 1.0);
	vec3 col = mix(horizon, zenith, smoothstep(0.0, 0.55, h));
	float sun = pow(clamp(dot(EYEDIR, normalize(vec3(-0.45, 0.18, -0.35))), 0.0, 1.0), 12.0);
	col = mix(col, dusk, sun * 0.85);
	COLOR = col;
}
