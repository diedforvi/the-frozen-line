shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D bough:source_color,filter_linear_mipmap,repeat_disable;
varying vec2 canopy;
void vertex(){
	canopy=COLOR.rg;
}
void fragment(){
	vec4 tex=texture(bough,UV);
	if(tex.a<.405)discard;
	float snow=smoothstep(.103,.63,tex.b)*canopy.y;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(0.,snow*.781,0.));
	ALBEDO=tex.rgb*mix(.261,.971,canopy.x);
	ROUGHNESS=.961;
}
