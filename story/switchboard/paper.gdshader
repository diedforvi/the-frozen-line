shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D ink : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D paper : filter_linear_mipmap,repeat_enable;
uniform sampler2D flecks : filter_linear_mipmap,repeat_enable;
uniform float curling = .0;
uniform float fold = .0;
uniform float warmth = .0;

float height(float x,float y) {
	float arch = 1.-x*x;
	float crease = exp(-17.*abs(x-.074));
	return (.004+.018*curling)*arch + (.002+.009*fold)*crease
		+ (.0045*fold+.0011)*sin(9.4*x+1.723*y)
		+ .006*arch*sin(1.81*y+.12*x)+.016*curling*sin(4.05*x+.46*y);
}

void vertex(){
	vec2 p = UV*2.-1.;
	float z=height(p.x,p.y);
	float slope_x=(height(p.x+.012,p.y)-z)/.00308;
	float slope_y=(height(p.x,p.y+.012)-z)/.000866;
	VERTEX.z+=z;
	VERTEX.y-=curling*.031*(1.-p.x*p.x)+.016*fold*pow(abs(p.x),9.);
	NORMAL=normalize(vec3(-slope_x,slope_y,1.));
}

void fragment() {
	vec2 p=UV*2.-1.;
	vec4 f=texture(flecks,UV*vec2(4.6,1.267));
	vec4 g=texture(paper,UV*vec2(7.4,2.1));
	float edge=max(abs(p.x),abs(p.y));
	float slot=fract(UV.x*33.+.37)-.5;
	vec2 punch=vec2(slot,(abs(p.y)-.883)*4.54);
	if ((length(punch)<.111 && abs(p.x)<.971) || edge>.995+.006*(g.g-.5)+.0032*sin(377.*p.x)) discard;
	float stain=texture(flecks,UV*vec2(1.12,.47)).a;
	float crease=exp(-92.*abs(p.x-.074));
	float fray=abs(g.g-.5)*.49+abs(f.a-.5)*.38;
	float rim=smoothstep(.72,1.01,edge);
	float logo=1.-texture(ink,UV).r;
	float pigment=clamp(logo*(.967+.17*(g.a-.5)-fray*.29-.177*crease),.0,.994);
	// Впитавшееся пятно скрывает вторую дату в отражённом свете.
	// У лампы Вера видит на просвет краску, пробившую бумагу.
	float washed=1.-smoothstep(.72,1.08,length((p-vec2(.458,.463))*vec2(4.6,2.52))+.16*(f.b-.5));
	float window=smoothstep(.79,.987,warmth);
	pigment*=1.-washed*(.941-.926*window);
	vec3 dye=mix(vec3(.006,.026,.067),vec3(.16,.027,.014),smoothstep(.451,.46,abs(p.x-.0)));
	vec3 sheet=mix(vec3(.843,.726,.502),vec3(.57,.376,.174),clamp(.19*stain+rim*.68+crease*.4,.0,1.));
	sheet*=1.-.189*washed*(1.-window);
	sheet*=.94+(g.g-.45)*.15+(f.a-.5)*.128;
	float warm=smoothstep(.11,.38,1.-distance(UV,vec2(.65,.44)));
	vec3 hue=mix(sheet,dye,pigment);
	ALBEDO=hue;
	EMISSION=hue*(.116+warmth*warm*.272)*vec3(1.,.809,.541);
	ROUGHNESS=.845;
	SPECULAR=.171;
}

