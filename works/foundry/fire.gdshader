shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, cull_back;

uniform float elapsed = 0.0;
uniform float draft = 0.0;
uniform float spark = 1.0;
varying float heat;
varying float strength;
varying float phase;

void vertex(){
	float t = elapsed;
	float k = COLOR.r*16.41;
	phase = k;
	if (COLOR.g>.5){
		float age=fract(t*(.57+COLOR.r*.93)+COLOR.b);
		vec3 anchor=vec3(UV.x,.016,UV.y);
		vec3 p=anchor+(VERTEX-anchor)*spark*(.76+draft*.73);
		p.x+=age*(.13*sin(6.7*age+k)+.077);
		p.z+=age*(.13*cos(k)-.157);
		p.y+=age*(.41+COLOR.b*.417);
		VERTEX=p;
		heat=.53+.4*age;
		strength=(1.-smoothstep(.42,.99,age))*spark;
	} else {
		float h=UV2.x;
		float jet=sin(t*(5.2+COLOR.b*2.7)+k)+.58*sin(t*12.3-7.*h+5.9*k);
		float tongue=.89+.23*jet;
		vec2 lean=vec2(.079*sin(t*4.8+k+4.4*h)+.021,.067*cos(t*4.12+k-5.7*h));
		vec3 p=VERTEX;
		p.y*=tongue*mix(.68,1.13,draft);
		if(spark<.5) p.y=min(.415,p.y);
		p.xz+=lean*h*h;
		p.xz+=UV*(.26*jet+.093*cos(t*7.-h*6.)-.18);
		VERTEX=p;
		heat=clamp(h+.084*jet+COLOR.b*.15,.0,1.);
		strength=(.87-.32*h)*smoothstep(.0,.14,h);
	}
}

void fragment(){
	float rim=clamp(abs(dot(NORMAL,VIEW)),.0,1.);
	float u=clamp(heat+.119*(1.-rim)+.026*sin(phase+heat*9.+elapsed*5.7),.0,1.);
	vec3 gold=mix(vec3(6.2,3.45,.63),vec3(3.43,.57,.036),smoothstep(.04,.44,u));
	ALBEDO=mix(gold,vec3(1.96,.053,.008),smoothstep(.36,.86,u));
	ALPHA=strength*(.64+.35*rim)*(1.-smoothstep(.78,1.,u));
}
