shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Три сетки с общим светом. Время приходит только из позы актёра.
uniform int region = 0;
uniform bool mechanic = false;
instance uniform vec4 expression : instance_index(0) = vec4(0.0);
instance uniform vec4 pupil : instance_index(1) = vec4(0.0,0.0,1.0,1.0);
varying vec3 point;

void vertex() {
	point=VERTEX*1000.;
	float lift=expression.x;
	float focus=expression.y;
	float warmth=expression.z;
	float jaw=expression.w;
	float side=sign(point.x);
	if(region==0) {
		// Только волоски бровей помечены в канале A. Приподнимаются
		// несимметрично. При усилии внутренние углы идут к переносице.
		if(COLOR.a<.5) {
			float inner=1.-smoothstep(17.,48.,abs(point.x));
			VERTEX.y+=.0038*lift*(.93+.26*side)-.0047*focus*inner+.00063*focus;
			VERTEX.y+=warmth*(.0028*inner-.00064)+.00046*jaw;
			VERTEX.x-=side*.0025*focus*inner;
			VERTEX.z-=.00038*abs(focus);
		}
		if(mechanic && point.z< -71. && COLOR.r<.37) {
			float tips=smoothstep(4.,25.,abs(point.x))*smoothstep(13.,31.,point.y);
			VERTEX.y+=.00584*warmth*tips+.00115*jaw;
			VERTEX.z+=.0018*warmth*tips;
		}
		float lower=1.-smoothstep(7.,46.,point.y);
		VERTEX.y-=.0038*jaw*lower;
		VERTEX.z+=.0019*jaw*lower;
		float cheek=smoothstep(18.,44.,abs(point.x))*(1.-smoothstep(61.,86.,point.y));
		VERTEX.y+=.00168*cheek*max(.0,warmth)*smoothstep(19.,48.,point.y);
	} else if(region==2) {
		// Нижняя челюсть задаёт общий ход, кончики губ почти неподвижны.
		// Масштаб исходного узла оставлен для проверки огибающей речи.
		float x=point.x/22.0;
		float corner=smoothstep(.03,1.,abs(x));
		float opening=max(.0,1.-x*x);
		float delta=jaw*(.00069-.0119*COLOR.a)*opening;
		delta+=warmth*corner*(.00532+.00161*x)-.00084*focus*corner;
		VERTEX.y=(VERTEX.y+.0045*jaw+delta)/(1.+1.748*jaw);
		VERTEX.x*=1.+warmth*.123;
		VERTEX.z-=.00172*jaw*opening+.00117*warmth+.00185*corner;
	}
}

float grain(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float band(float d,float aa) {
	return 1.-smoothstep(-aa,aa,d);
}

void fragment() {
	vec3 base=COLOR.rgb;
	float rough=.8;
	float spec=.247;
	float shine=.0;
	float aa=clamp(.42*length(fwidth(point.xy)),.12,2.1);
	if(region==1) {
		// Веки идут поверх радужки. При моргании зрачок сохраняет
		// круглую форму, а светлая полоска белка уходит под веко.
		vec2 p=point.xy;
		float x=p.x/16.35;
		float span=max(.0,1.-x*x);
		float arch=pow(span,.733);
		float center=pupil.w*x*.74-.34+arch*clamp(pupil.y*.731,-5.19,3.51);
		float bottom=center-arch*(2.92+1.21*pupil.z);
		float top=bottom+arch*10.56*pupil.z;
		float rim=max(max(bottom-p.y,p.y-top),abs(p.x)-16.35);
		float opening=band(rim,aa)*smoothstep(.028,.168,pupil.z);
		vec2 r=p-pupil.xy;
		float d=length(r);
		float ring=band(d-6.49,aa);
		float core=band(d-3.23,aa*.9);
		vec3 white=vec3(.926,.891,.813);
		vec3 iris=mechanic?vec3(.382,.249,.148):vec3(.21,.358,.32);
		float spoke=sin(31.*atan(r.y,r.x+.0001))*(1.-smoothstep(.15,.64,aa));
		iris*=(.89+.084*spoke+.273*band(d-4.91,.54))*(1.-.42*smoothstep(5.35,6.45,d));
		vec3 globe=mix(mix(white,iris,ring),vec3(.055,.042,.035),core);
		globe*=.771+.229*smoothstep(.0,3.83,top-p.y);
		globe*=1.-.193*pow(abs(clamp(x,-1.,1.)),4.);
		shine=.61*opening*band(length(r-vec2(1.69,1.8))-.93,max(.63,aa));
		shine+=.137*opening*band(length(r+vec2(.73,2.3))-.49,max(.43,aa));
		float lashes=band(abs(p.y-top)-.835,aa)*band(abs(x)-.992,aa*.043);
		float fold=band(abs(p.y-top-2.46*arch-.81)-.41,aa)*arch;
		float lower=band(abs(p.y-bottom+.21)-.47,aa)*arch;
		// Смягчаем переход века в щёку. Верх складки ловит свет,
		// остальная поверхность следует плавному рельефу лица.
		vec3 lid=vec3(point.x*.014,.015*point.y+.074*lower-.223*fold,-1.);
		vec3 eyelid_normal=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*lid);
		NORMAL=normalize(mix(eyelid_normal,NORMAL,.142+.483*opening));
		base=mix(base,globe,opening);
		base*=1.-.103*fold-.074*lower-.057*arch;
		base=mix(base,white,.056*lower);
		base=mix(base,mechanic?vec3(.209,.112,.071):vec3(.242,.114,.079),.938*lashes);
		rough=mix(.822,.321,opening);
		spec=mix(.184,.371,opening);
	} else if(region==0) {
		float skin=smoothstep(.44,.67,base.r)*(1.-smoothstep(-54.,-13.,point.z));
		vec2 cheek=vec2(abs(point.x)-46.,point.y-59.);
		float blush=1.-smoothstep(3.,28.,length(cheek*vec2(.75,1.)));
		vec2 under=vec2(abs(point.x)-33.,point.y-82.);
		float socket=1.-smoothstep(9.,22.,length(under*vec2(.8,1.25)));
		base*=mix(vec3(1.),vec3(1.019,.892,.883),skin*blush);
		base*=1.-.072*socket*skin;
		if(mechanic && base.r<.38 && point.y<81.) {
			float tufts=point.x*(1.-point.y*.004)+point.z*.16;
			float fibre=grain(floor(vec2(tufts*1.16,point.y*.124)));
			base*=.996+(.5-fibre)*(.144-.129*smoothstep(.72,1.81,aa));
		}
		rough=.839;
		if(COLOR.a<.5)spec=.044;
	} else {
		rough=.557;
		spec=.291;
	}
	float grain_scale=1.-smoothstep(.52,1.72,aa);
	float variation=1.+(.5-grain(floor(point.xy*1.713)))*.044*grain_scale;
	ALBEDO=pow(max(base,vec3(.004)),vec3(2.12))*variation;
	ROUGHNESS=rough;
	SPECULAR=spec;
	EMISSION=vec3(.989,.971,.906)*shine;
}
