shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	float veil = smoothstep(0.765, 0.878, sin(7.5 * (p.y + 0.46 * p.x + 0.32 * p.z)));
	ALBEDO = mix(vec3(0.085, 0.37, 0.46), vec3(0.67, 0.87, 0.96), edge * 0.8 + veil * 0.24);
	METALLIC = 0.29;
	ROUGHNESS = 0.18;
	ALPHA = 0.044 + 0.39 * edge + 0.017 * veil;
}
