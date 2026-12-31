shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

uniform float drift=0.;
float rnd(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment() {
	vec2 q=UV*2.-1.;
	float fog=smoothstep(.33,1.,abs(q.x))*.22+smoothstep(.47,1.,abs(q.y))*.27;
	vec2 p=UV*vec2(113.,89.);
	float grit=rnd(floor(p));
	vec2 drop=fract(p)-.5;
	float water=(1.-smoothstep(.042,.23,length(drop)))*step(.976,grit);
	float light=1.-smoothstep(.0,.36,abs(q.x+.12*q.y+.725+drift));
	vec3 tint=vec3(.716,.814,.897);
	ALBEDO=tint;
	ALPHA=.017+fog*(.647+.32*grit)+.28*water+light*.183;
}
