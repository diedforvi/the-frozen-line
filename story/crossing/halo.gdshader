shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform vec4 colour:source_color=vec4(1.,.51,.23,1.);
uniform float strength=.42;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec2 p=UV-.5;
	float d=length(p);
	float halo=exp(-14.76*d)+.167*exp(-6.48*d);
	float glint=exp(-length(p*vec2(.8,13.4))*9.)*.45;
	ALBEDO=colour.rgb*(halo+glint)*(1.-smoothstep(.28,.5,d));
	ALPHA=strength;
}
