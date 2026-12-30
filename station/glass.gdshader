shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float f=pow(1.-abs(dot(NORMAL,VIEW)),2.8);
	float wave=sin(local.y*78.+local.z*19.)*.5+.5;
	ALBEDO=vec3(.43,.50,.53)+vec3(.045*wave);
	ALPHA=.12+.21*f+.023*wave;
	ROUGHNESS=.21;
	SPECULAR=.64;
}
