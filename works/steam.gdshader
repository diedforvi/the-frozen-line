shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float elapsed=0.0;
uniform float intensity=1.0;
varying float age;
varying float seed;

void vertex() {
	float size=length(MODEL_MATRIX[1].xyz);
	float t=fract(elapsed*.29+COLOR.r+MODEL_MATRIX[3].x*.119);
	age=t;
	seed=COLOR.g*6.28;
	float radius=(0.071+0.32*pow(t,0.71))*(0.73+0.4*COLOR.b);
	vec3 local=vec3(0.055*sin(t*7.0+seed),0.031+1.30*t,0.113*t*cos(t*5.0+seed));
	vec4 world=MODEL_MATRIX*vec4(local,1.0);
	world.x+=size*(0.56*t*t+0.028*sin(2.2*elapsed+t*5.4));
	vec4 view=VIEW_MATRIX*world;
	view.xy+=VERTEX.xy*radius*size;
	POSITION=PROJECTION_MATRIX*view;
}

void fragment() {
	vec2 p=UV*2.0-1.0;
	float t=seed+elapsed*0.42;
	float d=length(p);
	float edge=0.88+0.064*sin(p.x*6.0+t)+0.058*cos(p.y*8.0-t)+0.063*sin((p.x+p.y)*5.0+t);
	float fog=1.0-smoothstep(0.16,edge,d);
	float fade=smoothstep(0.0,0.081,age)*(1.0-smoothstep(0.17,0.99,age));
	ALBEDO=mix(vec3(0.68,0.80,0.94),vec3(1.0,0.98,0.92),0.55+0.39*p.y);
	ALPHA=fog*fade*intensity*0.58;
}
