shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled;

uniform int style=0;
uniform float run_factor=1.;
uniform float phase=0.;
varying vec3 tint;
varying float veil;
varying float seed;

float beam(vec3 p,vec3 source,float slope,float radius) {
	float z=source.z-p.z;
	vec2 aim=source.xy+vec2(source.x*.067,-slope)*z;
	float r=.18+max(z,0.)*radius;
	vec2 d=(p.xy-aim)/r;
	return smoothstep(-.16,.19,z)*exp(-dot(d,d)*2.1)*exp(-max(.0,z)*.066);
}
float hash(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.1273,.1319));
	v+=dot(v,v.yzx+17.17);
	return fract((v.x+v.y)*v.z);
}
float noise2(vec2 uv) {
	vec2 cell=floor(uv);
	vec2 f=fract(uv);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(cell),hash(cell+vec2(1.,0.)),f.x),
			mix(hash(cell+vec2(0.,1.)),hash(cell+1.),f.x),f.y);
}
void vertex() {
	vec4 rnd=INSTANCE_CUSTOM;
	vec3 p=vec3(0.);
	vec3 velocity=vec3(.0,-1.7,20.);
	float clock=phase*6.28318530718;
	float diameter=.009+.022*rnd.w*rnd.w;
	seed=rnd.x*18.+rnd.z*45.;
	if (style==0) {
		// В системе поезда снежинка за круг проходит 12 участков длиной 40 м.
		p.z=-23.+40.*fract(rnd.z+phase*12.);
		p.x=-7.+16.*rnd.x+.46*sin(seed+clock*2.)+.105*cos(p.z*.73+rnd.y*73.);
		p.y=-.83+9.*fract(rnd.y-phase*(3.+floor(rnd.x*3.)));
		float hot=beam(p,vec3(.0,3.557,-9.62),.268,.372)*1.5;
		hot+=beam(p,vec3(1.132,1.758,-9.55),.404,.527);
		hot+=beam(p,vec3(-1.132,1.758,-9.55),.404,.527);
		float edge=smoothstep(.0,.32,p.y)*(1.-smoothstep(10.,17.,p.z));
		tint=mix(vec3(.756,.86,1.),vec3(2.4,1.25,.48),min(1.,hot));
		veil=edge*(.316+.336*rnd.w+.479*hot);
		diameter*=1.+.48*hot;
	} else if (style==1 || style==2) {
		// Баллистический веер начинается у переднего щита и колёсных пар.
		bool plough=rnd.x<.42;
		float side=rnd.y<.153?-1.:1.;
		float along=plough?-9.574:(rnd.x<.71?-7.46:(rnd.x<.951?-5.36:5.38));
		bool dust=style==2;
		float cycles=dust?(21.+floor(12.*rnd.y)):(42.+floor(19.*rnd.y));
		float t=fract(rnd.z+phase*cycles);
		float life=24./cycles;
		float age=t*life;
		float speed=(plough?1.87:1.04)+1.426*rnd.w;
		float reach=plough?1.434:(1.117+.256*rnd.w);
		float rise=(dust?.242:(.117+.493*rnd.y))*(plough?1.06:.715);
		p.x=side*(reach+speed*age);
		p.z=along+(.719-rnd.y)*.375+age*(11.22+7.*rnd.w);
		p.y=.149+rise*(4.*t*(1.-t));
		if (dust) {
			p.x+=.216*sin(seed+11.*t);
			p.y+=.179*sin(.35*seed+9.4*t);
		}
		velocity=vec3(side*speed,rise*4.*(1.-2.*t)/life,11.22+7.*rnd.w);
		float heat=plough?1.-smoothstep(.0,.246,t):0.;
		tint=mix(vec3(.624,.792,.983),vec3(1.52,1.033,.627),heat);
		veil=smoothstep(.0,.054,t)*(1.-smoothstep(.12,1.,t));
		veil*=dust?.166:.379+.414*rnd.w;
		diameter=dust?(.281+(1.102+rnd.w)*t):(.007+.019*rnd.w);
	} else if (style==4) {
		float source=floor(rnd.w*2.694);
		vec3 lamp=source<1.?vec3(.0,3.557,-9.62):vec3(source<2.?1.132:-1.132,1.758,-9.551);
		float t=fract(rnd.z+phase*80.);
		p=lamp+vec3((rnd.x-.5)*2.34,(rnd.y-.5)*1.28-.16-.456*t,-6.*(1.-t));
		float hot=beam(p,lamp,source<1.?.268:.404,source<1.?.372:.527);
		veil=.67*hot*smoothstep(.0,.36,t)*(1.-smoothstep(.876,1.,t));
		tint=vec3(2.94,1.73,.816);
		diameter=.006+.015*rnd.w*rnd.w;
	} else {
		// Тонкое облако пара за вентиляционным люком над дизелем.
		float t=fract(rnd.z+phase*(13.+floor(7.*rnd.x)));
		p=vec3((rnd.w-.5)*.53,4.104,-3.61);
		p.x+=.42*t+.106*sin(t*12.+seed);
		p.y+=.087+t*(.694+1.794*rnd.y)+.154*sin(1.48*seed+7.*t);
		p.z+=t*(14.+12.*rnd.x);
		tint=mix(vec3(.584,.634,.781),vec3(.977,.853,.765),rnd.w);
		veil=.183*smoothstep(.0,.12,t)*(1.-smoothstep(.17,1.,t));
		diameter=.366+(1.643+1.342*rnd.y)*t;
	}
	if (style==1 || style==2) {
		veil*=run_factor;
		velocity*=run_factor;
	}
	vec3 center=(MODELVIEW_MATRIX*vec4(p,1.)).xyz;
	float distance_to_view=-center.z;
	vec3 location=center;
	if (style<2 || style==4) {
		// Длина штриха пропорциональна угловой скорости в поле зрения камеры.
		vec3 flow=mat3(VIEW_MATRIX)*velocity;
		vec2 trail=flow.xy+center.xy*flow.z/max(.25,distance_to_view);
		vec2 axis=normalize(trail+vec2(.0001));
		vec2 lateral=vec2(-axis.y,axis.x);
		float blur=(style==0?.0039:.0029)*length(trail);
		float defocus=1.-smoothstep(.5,4.8,distance_to_view);
		diameter+=defocus*.027;
		float lengthwise=diameter+min(blur,.174);
		veil*=smoothstep(.97,4.,distance_to_view);
		veil*=.876-.54*defocus;
		location.xy+=lateral*VERTEX.x*diameter+axis*VERTEX.y*lengthwise;
	} else location.xy+=VERTEX.xy*diameter;
	VERTEX=location;
}
void fragment() {
	vec2 d=UV*2.-1.;
	float shape;
	if (style<2 || style==4) {
		d.y=2.2*max(abs(d.y)-.54,.0);
		shape=1.-smoothstep(.037,1.,dot(d,d));
	} else {
		float grain=noise2(d*3.726+vec2(seed,-seed));
		shape=(.366+.82*grain)*(1.-smoothstep(.0,.945,dot(d,d)));
	}
	ALBEDO=tint;
	ALPHA=clamp(veil*shape,.0,1.);
}
