shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix;
uniform float time_s=0.0;
uniform float lift=1.0;
varying float length_along;

void vertex() {
	length_along=COLOR.r;
	VERTEX.y-=length_along*(0.164+0.026*sin(time_s*26.0+VERTEX.x*17.0)+0.017*sin(time_s*14.0));
}

void fragment() {
	float t=length_along;
	float light=0.72+0.28*max(0.0,dot(VIEW,NORMAL));
	ALBEDO=mix(vec3(0.48,1.62,2.0),vec3(0.012,0.35,1.27),smoothstep(0.05,0.44,t));
	ALPHA=(1.0-smoothstep(0.15,0.98,t))*lift*0.88*light;
}
