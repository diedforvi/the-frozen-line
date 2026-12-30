shader_type sky;

uniform vec3 sunlight=vec3(0.35,0.5,-0.75);
uniform float day=1.0;
uniform float afterglow=0.0;
uniform float storm=0.0;
uniform float time_s=0.0;

float hash(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 uv) {
	vec2 a=floor(uv);
	vec2 t=fract(uv);
	t=t*t*(3.-2.*t);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),t.x),mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.)),t.x),t.y);
}
void sky() {
	vec3 d=EYEDIR;
	float h=max(d.y,0.);
	float s=clamp(dot(d,sunlight),0.,1.);
	vec3 low=mix(vec3(.045,.100,.18), vec3(.73,.88,1.04), day);
	vec3 high=mix(vec3(.005,.013,.046),vec3(.075,.335,.71),day);
	low=mix(low,vec3(1.,.395,.19),afterglow*(.48+.50*s));
	vec3 col=mix(low,high,smoothstep(.0,.91,pow(h,.64)));
	float t=time_s*.0018;
	if(d.y>0.0) {
		vec2 uv=d.xz/(h+.125);
		if(day<.56){
			vec2 cells=uv*168.;
			float spark=smoothstep(.993,1.,hash(floor(cells)))*(1.-smoothstep(.0,.5,length(fract(cells)-.5)));
			float arc=uv.y+.50*sin(uv.x*1.6+t*13.)+.23*sin(uv.x*3.1-t*6.)+sin(t*3.);
			float rays=.33+.52*noise2(vec2(uv.x*48.+t*40.,t*4.))+.18*sin(100.*uv.x+t*12.);
			float ribbon=exp(-abs(arc)*3.)+exp(-abs(arc-1.6)*6.);
			vec3 lights=ribbon*rays*mix(vec3(.02,.85,.66),vec3(.36,.14,.67),smoothstep(.0,.7,abs(arc)));
			col+=(lights+vec3(spark))*smoothstep(.0,.24,h)*(1.-smoothstep(.0,.56,day));
		}
		vec2 q=uv*vec2(1.45,3.8)+vec2(t,t*.44);
		float cloud=.58*noise2(q)+.29*noise2(q*2.35)+.13*noise2(q*5.2);
		float mask=smoothstep(.48-.14*storm,.82,cloud)*smoothstep(.025,.25,h);
		col=mix(col,low*(.91+.28*cloud),mask*(.72+.28*storm));
	}
	col+=vec3(1.,.77,.5)*day*(.32*pow(s,9.)+.36*pow(s,76.)+2.6*smoothstep(.99934,.99988,s));
	col=mix(col,mix(high,low,.57),storm*.58);
	COLOR=col;
}
