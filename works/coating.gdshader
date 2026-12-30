shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// На одной поверхности хранятся и неподвижные детали, и группы привода.
// Это позволяет оставить один вызов рендеринга корпуса даже у восьминогого робота.
uniform float elapsed = 0.0;
uniform float running = 0.0;
uniform float lift = 1.0;
uniform float enabled = 1.0;
uniform float supply = 0.0;
uniform float water_fraction = 0.0;
uniform int model_id = 0;
uniform float shaft = 0.0;
uniform bool incoming = false;
uniform int module_level = 0;
uniform int pack_level = 0;
uniform vec4 fractions = vec4(1.0);
uniform sampler2D wear_tex : repeat_enable, filter_linear_mipmap;

varying vec3 local_pos;
varying vec3 local_n;
varying vec3 albedo_linear;
varying float group;
varying float pulse;

vec2 turn(vec2 p,float a) {
	float c=cos(a), s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c))*p;
}

void vertex() {
	local_pos=VERTEX;
	local_n=NORMAL;
	group=round(UV2.x);
	pulse=1.0;
	albedo_linear=pow(COLOR.rgb,vec3(2.2));
	int tag=int(group+0.1);
	vec3 v=VERTEX;
	vec3 n=NORMAL;
	if(tag>=42 && tag<=45) {
		// «Стриж». Короба поворачиваются по тангажу вместе с винтами.
		float side=(tag==42 || tag==44) ? -1.0:1.0;
		if(tag>=44) {
			vec2 hub=vec2(0.308*side,0.0);
			v.xz=turn(v.xz-hub,shaft*side)+hub;
			n.xz=turn(n.xz,shaft*side);
		}
		float pitch=-0.14-0.18*running+0.036*sin(elapsed*3.0+side*0.42);
		v.yz=turn(v.yz-vec2(0.316,0.0),pitch)+vec2(0.316,0.0);
		n.yz=turn(n.yz,pitch);
	} else if(tag==46) {
		float blink=1.0-0.91*pow(max(0.0,cos(elapsed*1.6)),195.0);
		v.y=0.326+(v.y-0.326)*blink;
		v.x+=0.005*sin(elapsed*1.3)*(1.0-running);
	} else if(tag==47) {
		v.y=mix(0.056,v.y,pow(max(supply,0.0),0.78));
	} else if(tag==49) {
		pulse=0.8+0.32*cos(elapsed*5.8)+0.4*running;
	} else if(tag==8) {
		// Мигание сенсоров. При выключении остаётся тонкая полоска.
		float eye_y=model_id==3 ? 0.937 : (model_id==4 ? 1.220 : 0.735);
		float blink=1.0-0.86*pow(max(0.0,cos(elapsed*1.63)),176.0);
		v.y=eye_y+(v.y-eye_y)*mix(0.18,blink,enabled);
	} else if(tag==9) {
		pulse=mix(0.15,0.82+0.24*sin(elapsed*6.9),running);
	} else if(tag==10) {
		vec2 center=vec2(0.0,0.478);
		v.xy=turn(v.xy-center,shaft*15.0)+center;
		n.xy=turn(n.xy,shaft*15.0);
		v.z-=0.029*running*(0.5+0.5*sin(elapsed*21.0));
	} else if(tag>=11 && tag<=14) {
		vec2 center=vec2(tag<13 ? -0.458 : 0.458,tag%2==1 ? -0.365 : 0.365);
		float s=(tag==11 || tag==14) ? 1.0:-1.0;
		float t=s*(elapsed*32.0+shaft*31.0);
		v.xz=turn(v.xz-center,t)+center;
		n.xz=turn(n.xz,t);
	} else if(tag>=15 && tag<=22) {
		float t=shaft*7.7+float(tag-15)*3.14159+floor(float(tag-15)*0.25)*3.14159;
		float k=running*(1.0-smoothstep(0.0,0.58,v.y));
		v.y+=k*max(sin(t),0.0)*0.106;
		v.z+=k*cos(t)*0.062;
	} else if(tag==23 || tag==24) {
		float excitation=running*(0.48+0.52*sin(elapsed*12.0));
		v.x+=excitation*(tag==23 ? 0.046 : -0.046);
		v.z-=excitation*0.036;
	} else if(tag==25) {
		vec2 center=vec2(0.0,0.273);
		float t=0.61*sin(elapsed*1.57);
		v.xz=turn(v.xz-center,t)+center;
		n.xz=turn(n.xz,t);
	} else if(tag==26) {
		vec2 center=vec2(1.861,-0.502);
		v.yz=turn(v.yz-center,shaft*5.7)+center;
		n.yz=turn(n.yz,shaft*5.7);
	} else if(tag==27) {
		vec2 center=vec2(0.575,1.036);
		v.xy=turn(v.xy-center,shaft*6.4)+center;
		n.xy=turn(n.xy,shaft*6.4);
	} else if(tag==28) {
		float bottom=model_id==0 ? 0.881 : (model_id==1 ? 0.213 : (model_id==3 ? 0.642 : 0.579));
		float fraction=supply;
		// В надстроенном накопителе сначала наполняется нижний отсек.
		if(model_id==1 || model_id==3) fraction/=max(fractions.x,0.001);
		float h=pow(clamp(fraction,0.0,1.0),0.66);
		v.y=mix(bottom,v.y,h);
		if(model_id==0) {
			float throat=h*clamp((local_pos.y-0.963)*1.99,0.0,1.0);
			v.x=0.583+(v.x-0.583)*mix(0.53,0.97,throat);
			v.z=-0.166+(v.z+0.166)*mix(0.56,0.94,throat);
		} else if (model_id==1) {
			v.xz*=mix(0.90,0.97,h*clamp(local_pos.y-0.213,0.0,1.0));
		}
		v.y+=h*running*0.007*sin(15.0*elapsed+33.0*v.x);
	} else if(tag==34) {
		v.y+=running*0.009*sin(elapsed*16.0+v.z*33.0);
	} else if(tag>=36 && tag<=38) {
		vec2 center=vec2(0.184,-0.305+float(tag-36)*0.358);
		v.yz=turn(v.yz-center,shaft*3.1)+center;
		n.yz=turn(n.yz,shaft*3.1);
	} else if(tag==53) {
		vec2 center=model_id==3 ? vec2(0.191,-0.145) :
			(model_id==4 ? vec2(0.116,0.097) : vec2(-0.171,-0.154));
		float scan=sin(elapsed*1.1)*(0.43+0.28*running)*enabled;
		v.xz=turn(v.xz-center,scan)+center;
		n.xz=turn(n.xz,scan);
	} else if(tag==55) {
		v.y+=running*(0.008+0.009*sin(elapsed*4.0+v.x*4.0));
	} else if(tag>=60 && tag<=62) {
		float row=float(tag-60);
		float bottom=1.332+0.57*row+0.045;
		float start=fractions[tag-60];
		float fraction=clamp((supply-start)/max(fractions[tag-59]-start,0.001),0.0,1.0);
		v.y=mix(bottom,v.y,pow(fraction,0.69));
		v.xz*=smoothstep(0.0,0.017,fraction);
	} else if(tag==63) {
		float fraction=supply;
		float bottom=model_id==3 ? 0.976 : (model_id==4 ? 0.522:0.740);
		vec2 center=vec2(0.0,0.351);
		if(model_id==3) {
			float onset=fractions.x;
			fraction=clamp((supply-onset)/max(0.001,1.0-onset),0.0,1.0);
		} else if(model_id==4) {
			center=vec2(sign(v.x)*(0.359+(0.105+0.052*float(pack_level))*0.5),0.0);
		} else {
			center=vec2(sign(v.x)*(0.253+(0.087+0.039*float(pack_level))*0.5),0.242);
		}
		v.y=mix(bottom,v.y,pow(fraction,0.72));
		v.xz=mix(center,v.xz,smoothstep(0.0,0.017,fraction));
	}
	if(model_id==4) {
		// Обтекатели, пропеллеры и контейнер движутся вместе.
		v.y+=lift*0.038*sin(elapsed*2.6)+0.021*sin(elapsed*4.12)*running;
		v.y-=0.431*(1.0-lift);
		v.x+=0.024*sin(elapsed*1.53)*v.y;
	}
	VERTEX=v;
	NORMAL=n;
}

float noise_at(vec3 p) {
	p=fract(p*vec3(0.1031,0.1030,0.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

// Стёртая краска остаётся на вращающейся детали. Координаты до анимации.
vec4 wear_sample(vec3 p,vec3 normal) {
	vec3 w=normal*normal;
	w*=w;
	w/=max(dot(w,vec3(1.0)),0.0001);
	return texture(wear_tex,p.zy)*w.x+texture(wear_tex,p.xz)*w.y+texture(wear_tex,p.xy)*w.z;
}

void fragment() {
	vec3 base=albedo_linear;
	float glow=UV2.y*pulse;
	float ao=COLOR.a;
	float rough=UV.x;
	float steel=UV.y;
	int tag=int(group+0.1);
	bool full=supply>=0.999 || (model_id==0 && water_fraction>=0.999);
	bool warning=supply>=0.84 || incoming;
	vec3 status=full ? vec3(1.0,0.033,0.012) :
		(warning ? vec3(1.0,0.48,0.029) : vec3(0.025,0.95,0.76));
	float shine=(incoming || full) ? 1.12+0.38*sin(elapsed*3.9):1.0;
	float close=1.0-smoothstep(6.0,17.0,-VERTEX.z);
	vec4 marks=vec4(0.5,0.0,0.5,0.5);
	if(close>0.0) {
		float scale=model_id<3 ? 1.55 : (model_id==6 ? 4.3:2.72);
		marks=wear_sample(local_pos*scale,local_n);
	}
	float grain=marks.a-0.5;
	float stain=marks.r-0.5;
	float edge_px=max(length(dFdx(local_pos)),length(dFdy(local_pos)));
	float bent=max(length(dFdx(NORMAL)),length(dFdy(NORMAL)));
	if(glow<0.03 && (tag==4 || tag==2 || tag==0 || tag==53 || (tag>=10 && tag<=27) ||
		(tag>=36 && tag<=38) || (tag>=42 && tag<=45))) {
		// Мелкие пятна коррозии, обнажённая сталь на скруглениях, осевший иней.
		float rounded=clamp(0.014*bent/max(edge_px,0.00006),0.0,1.0);
		float crust=smoothstep(0.46,0.92,marks.b+0.3*stain);
		float grit=smoothstep(0.53,0.91,marks.a+stain*0.46);
		float scar=smoothstep(0.63,0.91,grit*0.32+crust*0.49+rounded*0.48);
		float wear=close*clamp(marks.g*1.16+scar,0.0,0.9);
		base*=0.94+close*(stain*0.34+grain*0.22-crust*0.117);
		if(steel>0.59) {
			base=mix(base,vec3(0.69,0.72,0.75),wear*0.69);
			rough+=close*(0.15*grain+0.13*crust-0.09*wear);
		} else if(steel>0.15) {
			float bare=smoothstep(0.38,0.86,wear);
			base=mix(base,vec3(0.065,0.047,0.032),wear*0.79);
			base=mix(base,vec3(0.49,0.51,0.52),bare);
			steel=mix(steel,0.78,bare);
			rough+=close*(0.12*stain+0.14*grit);
		} else {
			base+=wear*vec3(0.23,0.22,0.21);
			rough+=wear*0.24;
		}
		float top=smoothstep(0.12,0.90,local_n.y);
		float frost=close*(0.08+top)*(0.56*smoothstep(0.71,0.92,marks.b+0.21*grain+rounded*0.16)
			+0.41*smoothstep(0.68,0.94,marks.a+stain*0.53));
		frost*=model_id==0 ? 0.56-0.30*running : 0.67;
		base=mix(base,vec3(0.79,0.88,0.97),frost);
		rough+=frost*0.33;
		steel*=1.0-frost;
		vec3 relief=mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*vec3(stain,grain,marks.b-0.5);
		NORMAL=normalize(NORMAL+close*(relief-NORMAL*dot(relief,NORMAL))*0.17);
	}
	if(tag==48) {
		float h=clamp((local_pos.y-0.0775)/0.099,0.0,1.0);
		float lit=(1.0-step(supply,h))*(1.0-smoothstep(0.70,0.78,fract(h*6.0)));
		base=mix(vec3(0.016,0.075,0.102),supply>0.97 ? vec3(1.0,0.39,0.023):vec3(0.04,0.93,0.81),lit);
		glow=1.3*lit;
	} else if(tag==9 && model_id==0) {
		if(full) base=status;
		else if(incoming) base=vec3(0.035,0.73,0.98);
		glow=enabled*shine*(0.63+running*0.79);
	} else if(tag==8 || tag==9) {
		glow*=enabled;
	} else if(tag==41) {
		glow=2.1*lift;
		base=mix(vec3(0.083,0.17,0.22),base,lift);
	} else if(tag==28 || (tag>=60 && tag<=63) || tag==47) {
		vec3 view_n=normalize(NORMAL);
		float edge=pow(1.0-clamp(dot(view_n,VIEW),0.0,1.0),2.0);
		float crystal=close*clamp(marks.g*1.6+smoothstep(0.61,0.93,marks.b+grain*0.19),0.0,1.0);
		base*=0.78+stain*0.26+grain*0.18;
		base=mix(base,vec3(0.82,0.96,1.0),clamp(edge*0.51+crystal*0.38,0.0,1.0));
		glow=0.076+edge*0.22;
		rough=0.235+crystal*0.28;
	} else if(tag==29) {
		float fill=0.04+0.96*supply;
		float band=1.0-step(fill,local_pos.y-0.313);
		float stripe=1.0-smoothstep(0.72,0.84,fract((local_pos.y-0.313)*11.0));
		base=mix(vec3(0.005,0.052,0.064),status,band*stripe);
		glow=1.32*band*stripe*enabled*shine;
	} else if(tag==30) {
		float t=(local_pos.x+0.24)/0.48;
		float stripe=1.0-smoothstep(0.72,0.91,fract(t*8.0));
		float band=1.0-step(supply,1.0-t);
		base=mix(vec3(0.004,0.045,0.055),status,stripe*band);
		glow=1.32*stripe*band*enabled*shine;
	} else if(tag==31) {
		base=mix(vec3(0.07,0.25,0.29),full || warning ? status : mix(vec3(0.21,0.98,0.66),vec3(1.0,0.49,0.055),running),enabled);
		glow=enabled*shine*(1.4+0.21*sin(elapsed*5.0));
	} else if(tag==32) {
		float heat=0.65+0.28*sin(local_pos.x*24.0+elapsed*5.4)+0.14*sin(local_pos.y*47.0-elapsed*8.0);
		base=mix(vec3(0.24,0.027,0.006),mix(vec3(1.0,0.224,0.020),vec3(1.0,0.54,0.10),heat),running);
		glow=enabled*(0.72+running*(2.45+heat*0.74));
	} else if(tag==33) {
		// Уровень в смотровом стекле и мелкие воздушные пузырьки.
		vec2 p=(local_pos.xy-vec2(-0.505,1.267))/0.212;
		float line=mix(-0.99,0.98,water_fraction)+0.049*sin(p.x*4.5+elapsed*2.1)*enabled;
		float water=(1.0-smoothstep(line-0.019,line+0.011,p.y))*step(0.00001,water_fraction);
		float foam=(1.0-smoothstep(0.013,0.045,abs(p.y-line)))*step(0.00001,water_fraction);
		vec2 b=vec2(p.x*6.0,p.y*5.0-elapsed*1.42);
		float dots=(1.0-smoothstep(0.073,0.125,length(fract(b)-0.5)))*step(0.65,noise_at(vec3(floor(b),7.0)));
		base=mix(vec3(0.016,0.097,0.157),vec3(0.016,0.57,0.68),water);
		base+=vec3(0.43,0.74,0.79)*(foam+water*dots*running);
		// Уплотнитель отбрасывает тень на воду по краю выпуклого стекла.
		float rim=smoothstep(0.68,0.99,length(p));
		base*=1.0-0.48*rim;
		vec3 lens=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*vec3(p.x*0.39,p.y*0.39,-1.0));
		vec3 refl=reflect(-VIEW,lens);
		float glint=smoothstep(0.71,0.92,dot(refl,normalize(vec3(0.49,0.55,0.63))));
		base+=vec3(0.54,0.66,0.72)*(glint*0.64+0.24*marks.g);
		rough=0.14+0.17*rim;
		NORMAL=lens;
		glow=enabled*(0.17+0.30*water+0.52*foam+0.19*running);
	} else if(tag>=50 && tag<=52) {
		// Сигналы дублируются положением лампы, в том числе при дальтонизме.
		int lit=full ? 52:(warning ? 51:50);
		float power=(lit==tag ? enabled:0.0);
		base=mix(base*0.086,status,power);
		glow=1.11*power*shine;
	} else if(tag==54) {
		base=full ? status:base;
		glow=enabled*(0.82+0.46*sin(elapsed*3.1)+running*0.31);
	} else if(tag==56) {
		base=mix(vec3(0.15,0.058,0.012),vec3(1.0,0.32,0.041),running);
		glow=enabled*running*(1.6+0.41*sin(4.0*elapsed+local_pos.x));
	} else if(tag==57) {
		float level=clamp((local_pos.y-2.962)/0.282,0.0,1.0);
		float stream=1.0-smoothstep(water_fraction,water_fraction+0.055,level);
		base=mix(vec3(0.012,0.075,0.11),vec3(0.029,0.84,0.89),stream);
		glow=enabled*stream*0.82;
	} else if(tag>=64 && tag<=66) {
		float portion=supply-fractions[tag-64];
		float on=smoothstep(0.0,0.006,portion)*enabled;
		base=mix(vec3(0.017,0.046,0.053),status,on);
		glow=on*shine;
	}
	ALBEDO=base*mix(0.51,1.0,ao);
	ROUGHNESS=clamp(rough,0.09,0.97);
	METALLIC=steel;
	AO=ao;
	EMISSION=base*glow;
}
