shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform bool green=false;
varying float fade;
void vertex() {
	vec3 position=MODEL_MATRIX[3].xyz;
	float r=length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX.xy*=r;
	VERTEX.z+=.076;
	fade=1.-smoothstep(27.,67.,length(CAMERA_POSITION_WORLD-position));
}
void fragment() {
	vec2 p=UV*2.-1.;
	float d=dot(p,p);
	ALBEDO=green?vec3(.076,1.,.431):vec3(1.,.512,.156);
	ALPHA=fade*(.533*exp(-16.*d)+.149*exp(-3.47*d))*(1.-smoothstep(.76,1.,d));
}
