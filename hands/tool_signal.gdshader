shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;

// Кольца акустического отклика видимы через оболочку только по найденным
// участкам. Полоса проекции «Тайфуна» показывает путь по реальной крыше.
varying vec4 data;

void vertex() {
	data=INSTANCE_CUSTOM;
}

void fragment() {
	vec2 p=UV*2.-1.;
	float r=length(p);
	float width=clamp(fwidth(r),.001,.13);
	float edge=.0;
	float light=.0;
	float glow=.0;
	float t=data.y;
	if (data.x<.2) {
		// Внутренний крестик и прерывистая дуга на границе запроса.
		float x=abs(r-.67);
		float a=abs(sin(2.*atan(p.y,p.x)));
		float chord=smoothstep(.22,.39,a);
		float core=1.-smoothstep(.095,.12+width,r);
		light=max(core,(1.-smoothstep(.039,.075+width,x))*chord);
		edge=max(1.-smoothstep(.14,.20+width,r),(1.-smoothstep(.10,.158+width,x))*chord);
		glow=(1.-smoothstep(.0,.68,r))*.18;
	} else if (data.x<.45) {
		float x=abs(r-.73);
		float w=.016+.044*(1.-t);
		float crest=1.-smoothstep(w,w+width,x);
		float inner=1.-smoothstep(.011,.026+width,abs(r-.565));
		float ticks=smoothstep(.925,.977,cos(18.*atan(p.y,p.x)+data.w*7.));
		light=max(crest,inner*.82+ticks*inner*.16);
		edge=max(1.-smoothstep(w+.025,w+.052+width,x),inner);
		glow=(1.-smoothstep(.0,.26,x))*.42;
	} else if (data.x<.66) {
		vec2 d=abs(p);
		float line=d.x+d.y*.06;
		edge=(1.-smoothstep(.82,.96,line))*(1.-smoothstep(.71,.91,d.y));
		light=(1.-smoothstep(.34,.48,line))*edge;
	} else if (data.x<.88) {
		float chevron=abs(p.y-.52*abs(p.x)+.33);
		float clip=1.-smoothstep(.77,.96,abs(p.x));
		light=clip*(1.-smoothstep(.105,.18+width,chevron));
		edge=clip*(1.-smoothstep(.27,.34+width,chevron));
	} else {
		light=1.-smoothstep(.43,.64+width,r);
		edge=1.-smoothstep(.74,.97,r);
	}
	float a=max(edge,glow)*data.z*COLOR.a;
	ALBEDO=mix(vec3(.026,.057,.074),COLOR.rgb*(1.34+.42*glow),max(light,glow));
	ALPHA=a;
}
