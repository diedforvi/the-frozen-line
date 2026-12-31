shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Рисунок привязан к предмету. Ни один материал не пользуется TIME.
uniform int finish = 0;
varying vec3 local;
varying vec3 facing;

float grain(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 i=floor(p);
	return mix(mix(grain(i),grain(i+vec2(1.,0.)),f.x),
		mix(grain(i+vec2(0.,1.)),grain(i+1.),f.x),f.y);
}
void vertex() {
	local=VERTEX;
	// Общая нормаль скругляет переход к подвижной фаланге. Цветовой
	// канал A хранит сторону ладони, материал остаётся непрозрачным.
	if (finish==13 || finish==10) {
		float side=COLOR.a>.5?1.:-1.;
		vec3 heel=local-vec3(.023*side,.0375,.006);
		float w=length(heel*vec3(1.,.839,1.));
		vec3 n=normalize(heel*vec3(.72,.42,1.)+vec3(.002*side,.001,.006));
		NORMAL=normalize(mix(NORMAL,n,.893*(1.-smoothstep(.013,.029,w))));
		float knuckle=smoothstep(.058,.075,local.y)*(1.-smoothstep(.082,.098,local.y));
		vec3 upper=vec3(local.x/.037,.0,local.z/.012);
		upper=vec3(upper.x*pow(abs(upper.x),3.),.19,upper.z);
		float blend=.775*knuckle*smoothstep(.003,.011,abs(local.z))*(1.-smoothstep(.013,.024,abs(local.z)));
		NORMAL=normalize(mix(NORMAL,normalize(upper),blend));
	}
	facing=abs(NORMAL);
}
float dent(vec2 p,vec2 a,vec2 b) {
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),.0,1.));
}
void fragment() {
	vec2 p=facing.y>.62 ? local.xz : (facing.z>facing.x ? local.xy : local.zy);
	vec3 base=pow(max(COLOR.rgb,vec3(.001)),vec3(2.15));
	vec2 step_px=fwidth(p);
	float px=max(step_px.x,step_px.y);
	float grain_scale=1.-smoothstep(.00052,.0031,px);
	float fleck=mix(.5,grain(floor(p*1000.)),grain_scale)-.5;
	float cloud=noise(p*8.6);
	float stain=noise(p*48.);
	float sheen=.31;
	float rough=.75;
	float metal=0.;
	float tone=1.+.093*(cloud-.5)+.07*(stain-.5)+fleck*.11;
	if (finish==1 || finish==2) {
		// Шпон. Светлые прожилки следуют волокнам через всю доску.
		vec2 q=finish==1 ? p : p.yx;
		float g=noise(q*vec2(4.,50.));
		float long_fiber=noise(vec2(q.x*3.,q.y*115.+cloud*4.2));
		float fine=noise(vec2(q.x*21.,q.y*670.+long_fiber*6.));
		tone=.73+.19*g+.27*long_fiber+.16*stain+grain_scale*.23*(fine-.5);
		tone-=.09*pow(max(0.,cos(q.y*306.+7.*cloud+long_fiber)),5.);
		rough=.53+.19*g-.10*long_fiber;
		sheen=.43;
	} else if (finish==3) {
		// Тусклая латунь, жесть и сталь.
		float scratches=noise(p*vec2(19.,842.));
		tone=.87+.14*stain+.15*cloud+grain_scale*((scratches-.5)*.24+fleck*.18);
		rough=.34+.18*stain;
		sheen=.62;
		metal=.47;
	} else if (finish==4) {
		float warp=cos(dot(p,vec2(3120.,1080.)))*cos(dot(p,vec2(-1100.,2400.)));
		tone+=grain_scale*(.082*warp+.127*fleck);
		rough=.91;
		sheen=.18;
	} else if (finish==5) {
		// Пожелтевшая бумага.
		float pulp=noise(p*vec2(275.,419.));
		tone=.92+.05*cloud+.055*stain+.045*pulp+fleck*.079;
		rough=.86;
		sheen=.15;
	} else if (finish==6 || finish==10 || finish==13) {
		tone=1.+.075*fleck+.036*(stain-.5);
		rough=.71+.088*stain;
		sheen=.21;
		if (finish==10 || finish==13) {
			// Обе сетки лежат в координатах кисти. У основания пальцев
			// свет меняется по общей поверхности даже при сильном сгибе.
			float side=COLOR.a>.5?1.:-1.;
			vec3 d=local-vec3(.023*side,.0375,.006);
			float pad=1.-smoothstep(.017,.032,length(d*vec3(1.,.839,1.)));
			vec3 round_pad=d*vec3(.72,.42,1.)+vec3(.002*side,.001,.006);
			float across=local.x/.038;
			float line=.087-.007*across*across+.0028*across*side;
			float row=1.-smoothstep(.005,.017,abs(local.y-line));
			row*=1.-smoothstep(.012,.024,abs(local.z));
			vec3 ridge=vec3(across*pow(abs(across),3.),.14+53.*max(.0,local.y-line),local.z/.012);
			vec3 surface=mix(ridge,round_pad*66.,pad);
			float amount=max(pad,row);
			vec3 joint=mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*surface;
			NORMAL=normalize(mix(NORMAL,normalize(joint),.968*amount));
			base=mix(base,pow(vec3(.798,.56,.451),vec3(2.15)),amount*.84);
		}
		if ((finish==10 || finish==13) && abs(COLOR.a-.5)>.32 && local.z>.011) {
			vec2 q=local.xy*1000.;
			q.x*=COLOR.a>.5?1.:-1.;
			float thumb=dent(q,vec2(4.,23.),vec2(4.,32.));
			thumb=min(thumb,dent(q,vec2(4.,32.),vec2(8.,45.)));
			thumb=min(thumb,dent(q,vec2(8.,45.),vec2(18.,57.)));
			float arch=dent(q,vec2(-31.,55.),vec2(-11.,63.));
			arch=min(arch,dent(q,vec2(-11.,63.),vec2(12.,64.)));
			float fold=dent(q,vec2(-18.,51.),vec2(4.,48.));
			float trace=min(thumb,min(arch,fold));
			float skin=smoothstep(.011,.016,local.z);
			tone-=.083*skin*(1.-smoothstep(.0,.87,trace+fleck*.318));
			tone+=.021*skin*(1.-smoothstep(.0,.72,abs(trace-.97)));
		}
		// Вмятина осталась на коже. Пятно идёт за ладонью,
		// зубцы ключа видны в нём, когда пальцы разожмутся.
		if (finish==10 && local.z>.0) {
			vec2 q=local.xy*1000.;
			float d=dent(q,vec2(-30.,37.),vec2(-22.,39.));
			d=min(d,dent(q,vec2(-22.,39.),vec2(-20.,35.5)));
			d=min(d,dent(q,vec2(-20.,35.5),vec2(-14.,37.5)));
			d=min(d,dent(q,vec2(-14.,37.5),vec2(-15.,42.)));
			d=min(d,dent(q,vec2(-15.,42.),vec2(16.,52.)));
			d=min(d,abs(length(q-vec2(23.,54.))-7.)+.39);
			// Тусклая синюшность по краям, узкий бледный след по центру.
			base*=mix(vec3(.84,.47,.44),vec3(1.),smoothstep(.2,4.6,d));
			base*=.59+.41*smoothstep(.22,1.24,d)+.47*(1.-smoothstep(.01,.49,d));
			tone+=.117*(1.-smoothstep(.31,1.3,abs(d-1.6)));
		}
	} else if (finish==7) {
		tone=.91+.119*cloud+.047*stain+.09*fleck;
		rough=.28+.092*stain;
		sheen=.51;
	} else if (finish==8) {
		// Старая штукатурка.
		tone=.79+.23*cloud+.123*stain+.06*noise(p*195.)+.09*fleck;
		rough=.94;
		sheen=.1;
	}
	if (finish==11) {
		// Пряди повторяют изгиб головы.
		float x=atan(local.x,local.z+.012);
		float y=local.y-.121;
		float arc=x+y*6.37+.17*sin(y*13.+x);
		float strands=noise(vec2(arc*65.,y*16.));
		float gloss=grain_scale*noise(vec2(arc*187.,y*11.));
		tone=.703+.397*strands+grain_scale*.23*(gloss-.31);
		rough=.64+.15*strands;
		sheen=.21;
	}
	if (finish==12) {
		// Вязаный шарф. Тонкие рубчики и две неброские полосы
		// подчёркивают направление ткани на сгибе.
		float x=atan(local.x,local.z-.059)*.118;
		float y=local.y-.018*sin(local.x*19.+local.y*25.)+.1*local.z*local.z;
		float row=fract(y*212.);
		float yarn=abs(cos(807.*x+2.42*abs(row-.5)));
		float hem=abs(y-.444-.0018*cos(x*27.));
		float stripe=1.-smoothstep(.0041,.0049,hem);
		float stitch=1.-smoothstep(.00068,.00143,abs(hem-.009));
		base=mix(base,vec3(.143,.056,.034),.631*stripe+.51*stitch);
		float weave=1.-smoothstep(.0012,.0038,px);
		tone*=.898+weave*(.213*yarn+.19*fleck);
		rough=.91;
		sheen=.16;
	}
	ALBEDO=base*tone;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=sheen;
}
