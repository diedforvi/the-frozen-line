shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float t=.0;
uniform float broad=.0;
uniform float finder=.0;
varying float value;
varying vec3 tint;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float seed=INSTANCE_CUSTOM.x;
	float speed=INSTANCE_CUSTOM.y;
	float shift=INSTANCE_CUSTOM.z;
	float limit=mix(4.2,66.,broad);
	float rate=.24+speed*speed*.67;
	float age=t*rate;
	p.x+=.093*sin(t*1.73+8.*seed)+.149*age;
	p.z+=.124*cos(t*1.31+8.*shift)+.109*age;
	p.y=mod(p.y-age,limit)-.15;
	vec4 eye=VIEW_MATRIX*vec4(p,1.);
	float dist=-eye.z;
	float near=1.-smoothstep(.173,1.076,dist);
	float radius=mix(.0039+.004*shift,.047+.047*shift,broad);
	radius*=.61+.62*seed;
	radius*=1.+1.97*near;
	float opacity=mix(.67-.38*near,.61,broad);
	value=opacity*(1.-smoothstep(.49,1.,dist/mix(6.6,89.,broad)));
	value*=smoothstep(.083,.32,dist);
	tint=mix(vec3(.39,.64,1.),vec3(.869,.919,1.),shift);
	vec2 spot=VERTEX.xy*radius;
	eye.xy+=vec2(spot.x-spot.y*.123,spot.y*(1.+speed*.481));
	POSITION=PROJECTION_MATRIX*eye;
}
void fragment(){
	float r=length(UV*2.-1.);
	ALBEDO=tint;
	vec2 hole=(SCREEN_UV*2.-1.)*vec2(1.43,.93);
	hole.x*=max(1.,VIEWPORT_SIZE.x*(9./16.)/VIEWPORT_SIZE.y);
	ALPHA=value*(1.-smoothstep(.147,.978,r))*(1.-finder*smoothstep(.873,1.12,length(hole)));
}
