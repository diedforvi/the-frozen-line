shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

// Тихий отблеск на доступной находке. Позиция проверяется обычной глубиной сцены.
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.y += 0.008 * sin(TIME * 2.45 + MODEL_MATRIX[3].z);
}
void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float flash = pow(0.5 + 0.5 * sin(TIME * 2.34), 4.0);
	float star = max(0.0, 1.0 - 1.02 * sqrt(p.x) - 0.93 * sqrt(p.y));
	float halo = pow(max(0.0, 1.0 - length(p)), 4.0);
	ALBEDO = vec3(0.59, 0.95, 1.0) * (1.0 + 1.4 * flash);
	ALPHA = clamp(star * 2.65 + halo * 0.35, 0.0, 1.0) * (0.32 + 0.68 * flash);
}
