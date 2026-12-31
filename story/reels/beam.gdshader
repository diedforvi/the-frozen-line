shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;

uniform float strength = 1.;
uniform float spin = 0.;
float hash(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment() {
	vec2 p=UV;
	float width=.021+.46*p.x;
	float spread=abs(.5-p.y)/width;
	float mask=1.-smoothstep(.64,1.2,spread);
	float shaft=.9+.062*sin((p.y-.5)/width*41.11)+.038*sin((p.y-.5)/width*14.);
	float light=(.148+.67*exp(-p.x*16.))*mask*shaft;
	vec2 q=(p+vec2(.021*spin,-.024*spin))*vec2(54.,23.);
	q.x+=.42*sin(q.y*.31+spin*2.);
	vec2 mid=fract(q)-.5;
	float mote=step(.824,hash(floor(q)))*(1.-smoothstep(.006,.041,length(mid)));
	ALBEDO=vec3(1.,.716,.392)*(strength*(light+.78*mask*mote));
	ALPHA=1.-smoothstep(.846,1.,p.x);
}
