shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

// Камера предмета изолирована от стен. Направление солнца и зенита
// пересчитывается в её пространство из игровой камеры. Все цвета линейные.
uniform vec3 zenith = vec3(0.,1.,0.);
uniform vec3 sunlight = vec3(-0.54,0.83,0.32);
uniform vec3 direct_energy = vec3(1.38,1.18,.92);
uniform vec3 ambient_energy = vec3(.38,.57,.80);
uniform float daylight : hint_range(0.0,1.0) = 1.0;
uniform float charge : hint_range(0.0,1.0) = 0.0;
uniform float indoors : hint_range(0.,1.) = 0.;
uniform float lantern : hint_range(0.,1.) = 0.;
uniform float car_light : hint_range(0.,1.) = 0.;
uniform float snow : hint_range(0.,1.) = .30;
uniform vec3 primary_grip = vec3(.0);
uniform vec3 primary_axis = vec3(.0,1.,.0);
uniform vec3 second_axis = vec3(.0,1.,.0);
uniform vec3 second_grip = vec3(0.,9.,0.);
uniform vec3 cord_socket=vec3(.0,-.10,.004);
uniform vec3 cord_clip=vec3(.047,-.076,.042);
uniform vec3 cord_sag=vec3(.0,-.07,.018);
uniform vec3 cord_normal=vec3(.0,.0,1.);
uniform float gauge=.0;
uniform float fan_angle=.0;
uniform float scope=.0;
uniform float sight=.0;
uniform float impulse=.0;
uniform float grip_enabled=1.;
uniform float spread=.0;
uniform float warmth=.0;
uniform float coverage=.0;
uniform vec2 edge_band=vec2(.1,.3);
uniform vec3 ice_tint=vec3(.69,.85,.98);
uniform sampler2D hide_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D weave_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D wear_tex : repeat_enable, filter_linear_mipmap;

varying vec3 model_p;
varying vec3 model_n;

float contact(vec3 p,vec3 axis) {
	float d=dot(p,axis);
	return (1.-smoothstep(.037,.074,abs(d)))*(1.-smoothstep(.022,.061,length(p-d*axis)));
}

// UV2.y перчатки содержит номер детали кроя и координату вдоль пальца.
// Отдельные параметры для правой и левой ладони сохраняют единый материал.
// X / W — полуоси рукояти, Y — раскрытие, Z — усилие.
instance uniform vec4 palm_fit : instance_index(0) = vec4(.016,.0,.45,.016);
instance uniform vec4 palm_form : instance_index(1) = vec4(.0);
instance uniform vec2 palm_axis : instance_index(2) = vec2(1.,.0);

void phalanx(inout vec2 p,inout vec2 n,vec2 origin,float a) {
	float c=cos(a), s=sin(a);
	vec2 d=p-origin;
	p=origin+vec2(c*d.x-s*d.y,s*d.x+c*d.y);
	n=vec2(c*n.x-s*n.y,s*n.x+c*n.y);
}

void power_grip(inout vec3 v,inout vec3 n,float seam) {
	float digit=floor(seam);
	float t=fract(seam)/.85;
	float open_hand=palm_fit.y;
	float effort=(palm_fit.z-.45)*(1.-open_hand);
	float r=length(v.xz);
	vec2 ray=v.xz/max(.001,r);
	vec2 axes=clamp(palm_fit.xw+palm_form.xy*v.y,vec2(.014),vec2(.026));
	vec2 body_ray=vec2(dot(ray,palm_axis),dot(ray,vec2(-palm_axis.y,palm_axis.x)));
	float dr=1./length(body_ray/axes)-.016;
	float reach=1.-smoothstep(.030,.068,r);
	vec2 point=v.xz+reach*(ray*(dr-.00040*effort)+palm_form.zw);
	vec2 normal=n.xz;
	if(digit>5.5) {
		// Большой палец первым освобождает подушечки двух соседних.
		float tip=smoothstep(.15,.83,t);
		float lift=1.-pow(1.-open_hand,2.);
		float a=-lift*1.04*smoothstep(.06,.68,t)-tip*effort*.050;
		point.y-=tip*effort*.0025;
		v.y+=tip*(lift*.016-effort*.006);
		phalanx(point,normal,vec2(.041,.037),a);
	} else if(digit>1.5) {
		float bend=smoothstep(.22,.96,t);
		float index=digit-2.;
		float move=open_hand*(1.+(.16-.091*index)*(1.-open_hand));
		v.y+=bend*(1.46-index)*(move*.0076-effort*.0013);
		// Суставы разгибаются от концевой фаланги к пясти. Швы следуют коже.
		phalanx(point,normal,vec2(.0),bend*(dr*56.-effort*.085));
		if(move>.0) {
			phalanx(point,normal,vec2(-.028,.002),move*.89*smoothstep(.47,.80,t));
			phalanx(point,normal,vec2(-.011,-.027),move*.91*smoothstep(.18,.51,t));
			phalanx(point,normal,vec2(.031,-.023),move*.46*smoothstep(.06,.28,t));
		}
	}
	v.xz=point;
	n.xz=normal;
}

void vertex() {
	// Ротор имеет собственную систему координат и группу 96 в UV2.
	float tag=mod(round(UV2.x),32.);
	model_p=VERTEX;
	if(UV2.y<-.5 && UV2.x>=31.5 && UV2.x<63.5) {
		power_grip(VERTEX,NORMAL,-UV2.y);
	}
	if (tag==15.) {
		float t=UV2.y;
		vec2 section=VERTEX.xz-cord_socket.xz;
		vec3 tangent=normalize(cord_clip-cord_socket+cord_sag*(4.-8.*t));
		vec3 u=normalize(cross(tangent,cord_normal));
		vec3 v=cross(tangent,u);
		vec3 radius=section.x*u+section.y*v;
		VERTEX=mix(cord_socket,cord_clip,t)+4.*t*(1.-t)*cord_sag+radius;
		NORMAL=normalize(radius);
	} else if (tag==12. || tag==14.) {
		// Стрелка манометра и крыльчатка получают угол своего привода.
		vec3 origin=tag==12.?vec3(-.106,-.024,.070):vec3(-.121,.113,.084);
		vec3 axis=tag==12.?vec3(0.,-.637151,.770739):vec3(0.,0.,1.);
		float angle=tag==12.?1.45-2.27*gauge:fan_angle;
		float s=sin(angle);
		float c=cos(angle);
		vec3 p=VERTEX-origin;
		VERTEX=origin+p*c+cross(axis,p)*s+axis*dot(axis,p)*(1.-c);
		NORMAL=NORMAL*c+cross(axis,NORMAL)*s+axis*dot(axis,NORMAL)*(1.-c);
	} else if (tag==13.) {
		float dx=(VERTEX.x+.115)/.071;
		float ripple=.0036*cos(23.*dx+scope)*cos(dx*3.14159);
		VERTEX.y=.032+(VERTEX.y-.032)*(.61+charge*.49-spread*.48)+ripple;
	} else if(tag>=19. && tag<=23.) {
		// Пять шарниров. Оси привязаны к ударной головке, шнеку и кожуху.
		bool shoe=tag<=20.;
		bool shield=tag==23.;
		float side=(tag==19. || tag==21.) ? -1.:1.;
		vec3 anchor=shield ? vec3(-.145,.348,.040):
			(shoe ? vec3(.0,.237,.013*side):vec3(.022*side,.433,.0));
		vec3 axis=shoe || shield ? vec3(1.,.0,.0):vec3(.0,.0,1.);
		float angle=shield ? -.69*spread:(shoe?1.39:-1.45)*(1.-spread)*side;
		float s=sin(angle);
		float c=cos(angle);
		vec3 arm=VERTEX-anchor;
		VERTEX=anchor+arm*c+cross(axis,arm)*s+axis*dot(axis,arm)*(1.-c);
		if(shield) VERTEX.y-=.036*spread;
		NORMAL=NORMAL*c+cross(axis,NORMAL)*s+axis*dot(axis,NORMAL)*(1.-c);
	}
	model_n=NORMAL;
}

// Проекции привязаны к детали. Сдвиг камеры и вращение винта не двигают фактуру.
vec4 triplanar(sampler2D atlas,vec3 p,vec3 w) {
	return texture(atlas,p.zy)*w.x+texture(atlas,p.xz)*w.y+texture(atlas,p.xy)*w.z;
}

vec3 small_relief(sampler2D atlas,vec3 p,vec3 w,out vec2 pigment) {
	vec4 a=texture(atlas,p.zy);
	vec4 b=texture(atlas,p.xz);
	vec4 c=texture(atlas,p.xy);
	pigment=a.ba*w.x+b.ba*w.y+c.ba*w.z;
	vec3 dx=vec3(0.,a.g-.5,a.r-.5);
	vec3 dy=vec3(b.r-.5,0.,b.g-.5);
	vec3 dz=vec3(c.r-.5,c.g-.5,0.);
	return dx*w.x+dy*w.y+dz*w.z;
}

vec3 reflection(vec3 r,float rough,float sunlit) {
	float y=dot(zenith,r);
	float edge=.07+.54*rough;
	float high=smoothstep(-edge,.54+edge,y);
	float low=1.-smoothstep(-.44-edge,edge*.46,y);
	vec3 sky=mix(vec3(.25,.36,.48),vec3(.46,.69,.97),high);
	sky=mix(sky,vec3(.86,.91,.98),low);
	float ridge=abs(y-.035);
	sky*=.31+.69*smoothstep(.011,.09+edge,ridge);
	vec3 bounce=mix(vec3(.08,.14,.24),vec3(.87,.93,1.),daylight);
	vec3 outside=sky*bounce;
	outside+=direct_energy*.32*sunlit;
	vec3 cabin=vec3(.082,.109,.13)+vec3(.11,.095,.073)*high;
	cabin+=vec3(1.,.72,.44)*car_light*(.32+.24*high+1.04*smoothstep(.57,.98,y));
	return mix(outside,cabin,indoors*.85);
}

void fragment() {
	vec3 v=normalize(VIEW);
	vec3 local_n=normalize(model_n);
	vec3 n=normalize(NORMAL);
	vec3 p=model_p;
	vec3 w=local_n*local_n;
	w*=w;
	w*=w;
	w/=max(dot(w,vec3(1.)),.0001);
	float pattern=mod(round(UV2.x),32.);
	bool woven=pattern==1. || pattern==6. || pattern==8. || pattern==9. || pattern==15.;
	bool hide=pattern==5.;
	bool rubber=pattern==2.;
	bool wood=pattern==3.;
	bool painted=pattern==4. || pattern==7.;
	bool sticker=pattern==10.;
	bool textile=woven || hide;
	float emissive=max(.0,UV2.y);
	float grip=(UV2.x<31.5 && pattern!=15.)?1.-.58*max(contact(p-primary_grip,primary_axis),contact(p-second_grip,second_axis)):1.;
	float ao=clamp(COLOR.a*grip,.16,1.);
	float metal=UV.y;
	float rough=UV.x;
	vec3 tint=pow(max(COLOR.rgb,vec3(0.)),vec3(2.2));
	if(pattern==15.) {
		float twine=smoothstep(.35,.76,cos(UV2.y*132.));
		tint=mix(tint,vec3(.062,.051,.041),twine);
		emissive=0.;
	} else if(pattern==11.) {
		float pulse=smoothstep(UV2.y-.11,UV2.y+.074,.076+charge*.91);
		tint=mix(tint,vec3(1.,.39,.036),spread);
		tint*=.15+.85*pulse;
		emissive=pulse*.75;
	} else if(pattern==16.) {
		tint*=.07+sight*.93;
		emissive=sight*(1.12+.6*impulse);
	} else if(pattern==17.) {
		tint=mix(vec3(.84,.102,.008),vec3(1.,.51,.062),impulse);
		emissive=.86+1.36*impulse;
	} else if(pattern==18.) {
		tint*=.12+.88*grip_enabled;
		emissive=grip_enabled*(.64+.44*impulse);
	}
	vec3 base=tint;
	vec4 marks=triplanar(wear_tex,p*5.96,w);
	vec3 relief;
	vec2 pigment;
	if(woven) {
		relief=small_relief(weave_tex,p*(pattern==9.? 8.3:11.2),w,pigment);
	} else {
		relief=small_relief(hide_tex,p*(hide?6.7:8.6),w,pigment);
	}
	float grain=marks.a-.5;
	float stain=marks.r-.5;
	float irregular=marks.b-.5;
	float fibre=pigment.x-.507;
	float edge_px=max(length(dFdx(model_p)),length(dFdy(model_p)));
	float bent=max(length(dFdx(n)),length(dFdy(n)));
	float rounded=clamp(.004*bent/max(edge_px,.00006),0.,1.);
	float weather=marks.g;
	float frost=0.;
	float normal_gain=.13;
	float paleness=smoothstep(.56,.88,marks.r+grain*.16);
	float grit=smoothstep(.54,.91,marks.a+irregular*.13);
	if(woven) {
		base*=clamp(.91+fibre*.95+stain*.37+grain*.42,.48,1.42);
		base+=vec3(.033,.033,.03)*(grit*.43+paleness*.5);
		rough=mix(rough,.91,.28);
		normal_gain=pattern==8.?.17:.38;
	} else if(hide || rubber) {
		// В складках темнеет замша, на выпуклостях видны потёртые волокна.
		float dry=clamp(grit*.46+paleness*.35+rounded*.33,0.,1.);
		base*=clamp(.95+stain*.50+fibre*1.52+grain*.27,.41,1.32);
		base=mix(base,base*1.23+vec3(.041,.032,.022),dry*(hide?.61:.75));
		base+=vec3(.12,.10,.079)*weather;
		normal_gain=hide?.49:.31;
		rough+=fibre*.15-dry*.12;
	} else if(wood) {
		vec4 cut=triplanar(wear_tex,p*vec3(13.7,.92,12.6),w);
		vec4 streak=triplanar(wear_tex,p*vec3(28.,.48,27.),w);
		float ring=sin(56.*(cut.r+.029*stain)+3.*streak.b);
		float grainline=sin(754.*length(p.xz+vec2(.015,.006))+cut.r*7.);
		base*=clamp(.88+ring*.061+grainline*.042+(cut.r-.5)*.51+(streak.b-.5)*.47+fibre*.28,.36,1.25);
		base=mix(base,vec3(.55,.28,.112),weather*.64);
		normal_gain=.19;
	} else {
		// Пластик белеет у царапин. С изношенных граней эмали проступает сталь.
		float worn_edge=smoothstep(.54,.87,grit*.33+paleness*.38+rounded*.50+irregular*.25);
		float chip=clamp(weather*1.46+worn_edge,.0,1.);
		bool raw_metal=metal>.60;
		float finish=painted || metal>.18 ? 1.:.55;
		float amount=mix(.92,.52,float(sticker));
		float wear=clamp(finish*chip*amount,0.,.93);
		float dents=smoothstep(.46,.82,marks.b+stain*.28)*.103;
		base*=.91+stain*.27+fibre*.21+grain*.18-dents;
		if(raw_metal) {
			vec4 brushed=triplanar(wear_tex,p*vec3(1.22,18.3,1.22),w);
			base*=.91+.28*(brushed.b-.5)+.18*(brushed.a-.5);
			base=mix(base,vec3(.86,.87,.85),wear*.64);
			rough+=.09*irregular+.16*grain+.18*grit-.10*wear;
			normal_gain=.082;
		} else if(painted && !sticker) {
			base=mix(base,vec3(.044,.045,.045),wear*.81);
			float bare=smoothstep(.46,.82,wear);
			base=mix(base,vec3(.40,.415,.42),bare);
			metal=mix(metal,.82,bare);
			rough+=.11*stain+.16*grit;
		} else {
			base=mix(base,base*.67+vec3(.42,.40,.34),wear);
			rough+=.08+wear*.28+.072*stain;
		}
	}
	float up=dot(n,zenith);
	float lip=rounded*.16+weather*.15;
	float catch_snow=smoothstep(.02,.84,up)*(.64+.36*ao);
	float flake=smoothstep(.72,.94,marks.b+.15*grain+lip);
	frost=clamp((flake*.68+.41*smoothstep(.68,.94,marks.a+stain*.35+lip*.23))*(.07+catch_snow)*snow,0.,.68);
	frost*=textile || rubber ? .68 : 1.;
	frost*=emissive>.03?.08:(1.-.93*indoors);
	base=mix(base,vec3(.75,.85,.94),frost);
	bool rotor=UV2.x>95.5;
	if(coverage>.001 && (UV2.x<31.5 || rotor) && emissive<.03 && !sticker) {
		float contact_area=smoothstep(edge_band.x,edge_band.y,p.y);
		if(rotor && edge_band.y>.385) contact_area=smoothstep(.04,.107,length(p.yz));
		float streak=smoothstep(.57,.84,marks.b+stain*.36+lip*.71);
		float fleck=smoothstep(.56,.91,marks.a+stain*.63);
		float chips=clamp(.65*streak+.48*fleck+.31*grit,0.,1.);
		float dirt=coverage*contact_area*(.17+.83*chips);
		float wet=dirt*(.23+warmth*.76);
		float dust=dirt*(1.-warmth*.92);
		base=mix(base,ice_tint,dust*.84);
		base*=1.-wet*.34;
		rough=mix(rough,.76,dust);
		rough=mix(rough,.17,wet);
		metal*=1.-dust;
	}
	rough=clamp(rough+grain*.09+frost*.21,.19,.97);
	metal*=1.-frost;
	base*=mix(.67,1.,smoothstep(.18,.92,ao));
	vec3 projected=mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*relief;
	n=normalize(n+(projected-n*dot(projected,n))*normal_gain);
	float nv=clamp(dot(n,v),.001,1.);
	float nl=clamp(dot(n,sunlight),0.,1.);
	vec3 r=reflect(-v,n);
	float broad=smoothstep(.77,1.,dot(r,sunlight));
	vec3 sky=reflection(r,rough,broad);
	vec3 sun=direct_energy*(1.-.96*indoors);
	vec3 fill=mix(vec3(.095,.12,.17),vec3(.64,.74,.84),daylight);
	vec3 floor_light=fill*(.75-.19*up);
	vec3 air=ambient_energy*(.65+.25*up);
	vec3 ambient=(air*.56+floor_light*.64)*(1.-.66*indoors);
	ambient+=vec3(.085,.113,.146)*indoors*(1.-.65*car_light);
	vec3 bulb=vec3(1.,.715,.414)*car_light;
	ambient+=bulb*(.38+.09*up);
	vec3 lamp=vec3(1.,.884,.71)*lantern;
	vec3 led=normalize(vec3(.24,.09,.96));
	float beam=max(0.,dot(n,led));
	float scatter=clamp((dot(n,sunlight)+.12)/1.12,0.,1.);
	vec3 diffuse=base*(ambient+sun*(.04+scatter*.57)+lamp*(.12+.72*beam));
	diffuse+=base*bulb*(.16+.63*max(0.,up));
	vec3 r0=mix(vec3(textile?.032:.044),mix(base,vec3(.72),.16),metal);
	float grazing=1.-nv;
	float fresnel=grazing*grazing*grazing*grazing*grazing;
	vec3 f=mix(r0,max(vec3(1.-rough),r0),fresnel);
	float width=rough*rough;
	float exponent=2.3+6./max(width*width,.005);
	float peak=pow(max(0.,dot(n,normalize(sunlight+v))),exponent)*nl;
	float lamp_gleam=pow(max(0.,dot(n,normalize(led+v))),exponent*.62);
	vec3 spec=f*(sky*(.93-.54*rough)+sun*peak*min(8.,.47+.042*exponent)+lamp*lamp_gleam*1.5);
	spec+=f*bulb*pow(max(0.,dot(r,zenith)),3.+exponent*.038)*1.32;
	vec3 color=diffuse*(1.-metal*.92)+spec;
	if (textile) {
		vec3 lint=mix(vec3(.12,.14,.15),base,.62);
		color+=lint*grazing*grazing*(.64+.42*pigment.y)*(ambient+.53*sun*nl);
	}
	if (pattern==8.) {
		float glint=smoothstep(.72,.99,dot(led,v))*lantern;
		glint+=smoothstep(.76,.997,dot(v,sunlight))*nl*daylight*(1.-indoors);
		color+=vec3(.69,.76,.81)*glint*(.62+pigment.y);
	}
	color*=ao;
	color+=tint*emissive*(.61+1.6*charge);
	// Плечо экспозиции сохраняет рисунок на светлых манжетах и стальных кромках.
	color=max(color,vec3(0.));
	color=color/(vec3(1.)+.29*color);
	ALBEDO=color;
}


