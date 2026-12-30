shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	// Свет в снежной дымке гаснет по длине луча. Прямой взгляд на
	// прожектор не перекрывает камеру яркой непрозрачной поверхностью.
	float length_m = abs(local_point.z);
	float fade = (1.0 - smoothstep(7., 61., length_m)) * smoothstep(1.3, 3.1, length_m);
	float edge = smoothstep(.08, .83, abs(dot(NORMAL, VIEW)));
	float approach = smoothstep(1., 5., length(VERTEX));
	ALBEDO = vec3(1., .744, .364);
	ALPHA = (.129 * edge + .017) * fade * approach;
}
