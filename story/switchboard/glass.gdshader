shader_type spatial;
render_mode cull_back,unshaded,blend_mix,depth_draw_never;

uniform sampler2D wear : repeat_enable,filter_linear_mipmap_anisotropic;

void fragment() {
	vec4 scuff=texture(wear,UV*vec2(2.331,.816));
	vec2 p=UV*2.-1.;
	float glint=UV.x+.226*UV.y+.811*VIEW.x+.321*VIEW.y;
	float shine=smoothstep(.0,.181,glint)*(1.-smoothstep(.188,.389,glint));
	float twin=smoothstep(.0,.023,glint-.396)*(1.-smoothstep(.023,.037,glint-.396));
	float bevel=pow(abs(p.y),4.)*.59+pow(abs(p.x),9.)*.33;
	float rim=clamp(bevel+.47*step(.91,abs(p.x)),.0,1.);
	float scratches=scuff.g*1.164+smoothstep(.696,.875,scuff.a)*.467;
	ALBEDO=mix(vec3(.48,.731,.864),vec3(.011,.026,.031),rim);
	ALPHA=.013+.094*shine+.071*twin+rim*.43+scratches*.129;
}
