shader_type spatial;
render_mode cull_back, depth_draw_never, shadows_disabled, specular_schlick_ggx;

uniform vec3 tint : source_color = vec3(0.70, 0.92, 0.86);

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	ALBEDO = tint;
	ROUGHNESS = 0.05;
	SPECULAR = 0.8;
	ALPHA = mix(0.035, 0.42, edge);
}
