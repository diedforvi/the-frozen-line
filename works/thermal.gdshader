shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Коллектор, манометр и поворотная колонка используют одну окраску.
// Группы креплений совпадают с номерами в thermal_form.gd.
uniform vec4 levels = vec4(0.0);
uniform vec4 options = vec4(0.0);
uniform vec4 power = vec4(0.0);
uniform vec4 activity = vec4(0.0);
uniform float clock_s=0.0;
uniform sampler2D wear_tex:repeat_enable,filter_linear_mipmap;

varying vec3 local;
varying vec3 face;
varying vec3 enamel;
varying float group;
varying float energy;

void vertex() {
	local=VERTEX;
	face=NORMAL;
	enamel=pow(COLOR.rgb,vec3(2.2));
	group=round(UV2.x);
	int g=int(group+0.1);
	energy=UV2.y;
	bool hide=false;
	if(g>=60 && g<=62) {
		hide=group>59.1+levels.x;
		energy=0.08+0.32*power.w;
	} else if(g>=63 && g<=65) {
		hide=group>62.1+levels.y;
		float fill=clamp(power.x*levels.y-(group-63.0),0.0,1.0);
		if(COLOR.g>0.70 && COLOR.b>0.85 && COLOR.r<0.44) {
			enamel=mix(vec3(0.025,0.058,0.067),vec3(1.,.51,.06),fill);
			energy=fill*1.12;
		}
	} else if(g==66 || g==67) {
		hide=group>65.1+levels.z;
		energy=.52*activity.x;
	} else if(g==68 || g==69) {
		hide=group>67.1+levels.w;
		energy=.79*activity.y;
	} else if(g==70) {
		hide=options.x<.5;
		if(local.z>.121) {
			energy=activity.z*1.21;
			enamel=mix(vec3(.021,.071,.076),vec3(1.,.42,.015),activity.z);
		}
	} else if(g==71 || g==72) {
		hide=options.z<.5;
	} else if(g==73 || g==74) {
		hide=options.w<.5;
		if(g==74) {
			float a=clock_s;
			mat2 turn=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
			vec2 center=vec2(.332,.108);
			VERTEX.xy=center+turn*(VERTEX.xy-center);
			NORMAL.xy=turn*NORMAL.xy;
			energy=activity.w;
		}
	} else if(g==75) {
		float hot=max(power.w,max(max(activity.x,activity.y),max(activity.w,activity.z)));
		enamel=mix(vec3(.014,.19,.157),vec3(1.,.354,.025),hot);
		energy=.31+hot*(1.15+.15*sin(clock_s*13.));
	} else if(g==76) {
		enamel=mix(vec3(.27,.055,.01),vec3(.045,.76,.80),step(.5,options.y));
		enamel=mix(enamel,vec3(1.,.43,.042),power.z);
		energy=mix(.13,1.12,step(.5,options.y))+1.11*power.z;
	} else if(g>=100 && g<110) {
		// Частично заряженное деление сохраняет яркость при малых остатках.
		float fill=clamp(power.x*10.0-(group-100.),0.,1.);
		float lit=sqrt(fill);
		enamel=mix(vec3(.025,.069,.078),mix(vec3(1.,.327,.021),vec3(1.,.78,.22),fill),lit);
		energy=.04+1.46*lit;
		float release=activity.w*(1.-smoothstep(.08,.27,abs(fill-activity.w)));
		enamel+=vec3(.66,.27,.02)*release;
		energy+=.75*release;
	}
	if(hide) VERTEX=vec3(0.);
}

void fragment() {
	vec3 base=enamel;
	float rough=UV.x;
	float steel=UV.y;
	int g=int(group+.1);
	float glow=energy;
	if(g==72) {
		float y=(local.y-.041)/.138;
		float mist=1.-smoothstep(power.y-.04,power.y+.02,y);
		base=mix(vec3(.024,.121,.16),vec3(.95,.77,.68),mist);
		float light=smoothstep(.86,.95,abs(dot(normalize(NORMAL),normalize(vec3(-.2,.43,.89)))));
		base+=vec3(.17,.24,.31)*light;
		glow=.24*mist;
		rough=.18;
	} else if(g<100 && glow<.45 && -VERTEX.z<24.) {
		vec3 w=face*face;
		vec2 uv=(w.x>.56) ? local.zy : (w.y>.56 ? local.xz : local.xy);
		vec4 wear=texture(wear_tex,uv*4.25);
		float edge=clamp(.004*length(fwidth(NORMAL))/max(length(fwidth(local)),.0001),0.,1.);
		float bare=smoothstep(.59,.82,wear.b*.29+wear.r*.18+wear.g+.48*edge);
		base*=.85+.24*wear.r+.083*wear.a;
		base=mix(base,vec3(.41,.44,.47),bare*.67);
		steel=mix(steel,.71,bare);
		rough+=(wear.a-.5)*.24;
	}
	ALBEDO=base*mix(.62,1.,COLOR.a);
	AO=COLOR.a;
	ROUGHNESS=clamp(rough,.09,.92);
	METALLIC=steel;
	EMISSION=glow*base;
}
