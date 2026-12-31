shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D evergreen : filter_linear_mipmap,repeat_disable;
varying float variation;
void vertex(){
	variation=.66+.446*fract(abs(MODEL_MATRIX[3].x)*.1673);
}
void fragment(){
	vec4 leaf=texture(evergreen,UV);
	if (leaf.a<.446)discard;
	vec3 up=vec3(leaf.g-.5,.216+leaf.b,.46);
	NORMAL=normalize(mat3(VIEW_MATRIX)*up);
	ALBEDO=variation*mix(vec3(.021,.051,.056),vec3(.543,.66,.731),pow(leaf.r,1.795));
	ROUGHNESS=.93;
}
