shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Продольный шаг привязан к длине оставшейся части, поэтому маркеры уходят
// к барабану по мере намотки. На дальних участках убираем муар оплётки.
uniform float span=.01;
uniform float bow=.0;
uniform vec3 down=vec3(.0,-1.,.0);
uniform float clock_s=0.;
uniform float pulse=.0;
varying float distance_m;

void vertex() {
	float t=VERTEX.y+.5;
	float ripple=sin(9.4*t-25.*clock_s);
	float curve=4.*t*(1.-t);
	VERTEX.y=t*span;
	VERTEX+=down*(bow+min(.014,span*.009)*ripple*pulse)*curve;
	distance_m=(1.-t)*span;
}

void fragment() {
	float freq=distance_m*43.;
	float braid=(UV.x*5.-freq)*6.283185;
	float cross_thread=(UV.x*7.+freq*1.7)*6.283185;
	float fade=1.-smoothstep(.2,2.4,fwidth(braid));
	float loop=.5+.5*cos(braid);
	float yarn=.5+.5*cos(cross_thread);
	float dark=mix(.17,smoothstep(.22,.53,cos(UV.x*18.84956+freq*1.35)),1.-smoothstep(.3,2.,fwidth(freq)));
	vec3 amber=mix(vec3(.94,.31,.033),vec3(.035,.025,.023),dark);
	float band=abs(fract(distance_m*2.0)-.5);
	float scale=1.-smoothstep(.021,.025+min(.017,fwidth(distance_m)),band);
	float ink=smoothstep(.025,.038,band)*(1.-smoothstep(.052,.073,band));
	float marks=1.-smoothstep(.004,.045,fwidth(distance_m));
	vec3 base=mix(amber,vec3(.78,.89,.92),marks*scale);
	base=mix(base,vec3(.025,.039,.041),marks*ink);
	float pattern=fade*(.72*loop+.28*yarn-.52);
	ALBEDO=base*(1.+.88*pattern);
	EMISSION=base*.105;
	ROUGHNESS=.57-.16*pattern;
	METALLIC=.19+.42*scale*marks;
}
