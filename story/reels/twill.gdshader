shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex() {local=VERTEX;}
void fragment() {
	vec2 p=local.xz;
	vec2 cycle=abs(fract(p*10.4)-.5);
	float d=min(cycle.x,cycle.y);
	vec3 cream=vec3(.491,.391,.265);
	vec3 green=vec3(.048,.116,.127);
	vec3 tone=mix(green,cream,smoothstep(.074,.096,d));
	tone=mix(tone,vec3(.269,.093,.058),1.-smoothstep(.009,.02,abs(d-.145)));
	float weft=cos(p.y*3131.)*sin(p.x*2934.);
	float px=length(fwidth(p));
	tone*=.96+.093*weft*(1.-smoothstep(.00054,.0019,px));
	ALBEDO=tone;
	ROUGHNESS=.929;
	SPECULAR=.196;
}
