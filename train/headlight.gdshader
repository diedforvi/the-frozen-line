shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

// Короткий ореол от рассеивания света на взвеси снега перед стеклом.
// Яркость убывает сбоку, за локомотивом ореол не виден.
varying float facing;
void vertex() {
	vec3 axis = normalize(-MODEL_MATRIX[2].xyz);
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
	facing = smoothstep(0.0,0.87,dot(axis,to_eye));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = dot(p,p);
	float core = exp(-40.0*r) * .63;
	float halo = exp(-7.3*r) * .184;
	float streak = exp(-abs(p.y)*93. - p.x*p.x*5.)*.17;
	ALBEDO = vec3(1.,.61,.224);
	ALPHA = facing * (core + halo + streak) * (1.-smoothstep(.76,1.,r));
}
