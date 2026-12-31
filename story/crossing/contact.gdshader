shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
uniform float weight=.54;
uniform float square=.0;
void fragment(){
	vec2 p=abs(UV*2.-1.);
	float dist=mix(length(p),pow(dot(pow(p,vec2(2.)),pow(p,vec2(2.))),.25),square);
	ALBEDO=vec3(.002,.006,.014);
	ALPHA=weight*(1.-smoothstep(.24,1.,dist));
}
