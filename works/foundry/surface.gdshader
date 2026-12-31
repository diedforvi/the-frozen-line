shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Материал плавильни. Каждый комплект получает один экземпляр на станцию.
// Марка узла, назначение поверхности и высота стекла запечены в UV2.
uniform float elapsed = 0.0;
uniform float running = 0.0;
uniform float enabled = 1.0;
uniform float supply = 0.0;
uniform float water_fraction = 0.0;
uniform float shaft = 0.0;
uniform bool incoming = false;
uniform int module_level = 0;
uniform int pack_level = 0;
uniform int model_id = 0;
uniform float lift = 1.0;
uniform vec4 fractions = vec4(1.0);
uniform sampler2D wear_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 hopper = vec4(.695,.053,.492,1.0);
uniform vec4 kettle = vec4(0.0);
uniform vec3 rake = vec3(0.0);
uniform bool draining = false;

varying vec3 local;
varying vec3 before;
varying vec3 shade;
varying float group;

vec2 turn(vec2 p,float a){
	float c=cos(a), s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c))*p;
}

void vertex(){
	local=VERTEX;
	before=NORMAL;
	shade=pow(COLOR.rgb,vec3(2.2));
	group=round(UV2.x);
	int tag=int(group+.1);
	vec3 v=VERTEX;
	vec3 n=NORMAL;
	if(tag==92){
		float f=pow(clamp(supply,.0,1.0),.61);
		v.y=mix(hopper.z,v.y,f)+.0045*f*running*sin(16.*elapsed+31.*v.x);
		v.xz=hopper.xy+(v.xz-hopper.xy)*smoothstep(.0,.004,f)*mix(hopper.w,.98,f*UV2.y);
	} else if(tag==81){
		vec2 center=vec2(-.54,kettle.y);
		float angle=1.88*(1.0-enabled*.27)-2.94*running+.046*running*sin(elapsed*11.);
		v.xy=turn(v.xy-center,angle)+center;
		n.xy=turn(n.xy,angle);
	} else if(tag==82){
		vec2 center=vec2(.55,-.17);
		v.yz=turn(v.yz-center,shaft*9.)+center;
		n.yz=turn(n.yz,shaft*9.);
	} else if(tag==83){
		vec2 center=vec2(-.54,-.17);
		v.xz=turn(v.xz-center,shaft*3.2)+center;
		n.xz=turn(n.xz,shaft*3.2);
	} else if(tag==84){
		v.y+=.047*running*sin(shaft*7.26);
	} else if(tag==85){
		vec2 center=vec2(.54,.677);
		v.yz=turn(v.yz-center,shaft*7.26)+center;
		n.yz=turn(n.yz,shaft*7.26);
	} else if(tag==89){
		v.y+=.061*running*sin(shaft*7.26);
	} else if(tag==93){
		vec2 center=vec2(.568,.996);
		v.xy=turn(v.xy-center,-shaft*9.)+center;
		n.xy=turn(n.xy,-shaft*9.);
	} else if(tag==94){
		v.yz=turn(v.yz-rake.yz,shaft*3.77)+rake.yz;
		n.yz=turn(n.yz,shaft*3.77);
	} else if(tag==95){
		vec2 center=vec2(.61,-.17);
		v.yz=turn(v.yz-center,-shaft*4.8)+center;
		n.yz=turn(n.yz,-shaft*4.8);
	} else if(tag==96){
		v.z+=.039*running*sin(shaft*5.15);
	} else if(tag==55){
		v.y+=running*(.008+.009*sin(elapsed*4.+v.x*4.));
	}
	VERTEX=v;
	NORMAL=n;
}

vec4 wear(vec3 p,vec3 normal){
	vec3 w=normal*normal;
	w*=w;
	w/=max(dot(w,vec3(1.0)),.0001);
	return texture(wear_tex,p.zy)*w.x+texture(wear_tex,p.xz)*w.y+texture(wear_tex,p.xy)*w.z;
}

float cell(vec2 p){
	vec3 m=fract(vec3(p.xy,p.x)*vec3(.113,.097,.171));
	m+=dot(m,m.yzx+33.33);
	return fract((m.x+m.y)*m.z);
}

void fragment(){
	vec3 base=shade;
	float rough=UV.x;
	float steel=UV.y;
	int tag=int(group+.1);
	float glow=tag>=70 ? .0 : UV2.y;
	bool full=supply>=.999 || water_fraction>=.999;
	bool warning=supply>=.84 || incoming;
	vec3 status=full?vec3(1.,.04,.01):(warning?vec3(1.,.49,.045):vec3(.025,.95,.75));
	float blink=(incoming||full)?1.21+.53*sin(elapsed*3.94):1.;
	float near_factor=1.-smoothstep(5.5,15.,-VERTEX.z);
	vec4 marks=vec4(.5,.0,.5,.5);
	if(near_factor>.0) marks=wear(local*1.72,before);
	float stain=marks.r-.5;
	float grit=marks.a-.5;
	float span=max(.00001,max(length(dFdx(local)),length(dFdy(local))));
	float curvature=clamp(.015*max(length(dFdx(NORMAL)),length(dFdy(NORMAL)))/span,.0,1.);
	float fade=1.-smoothstep(.003,.018,span);
	float variation=stain*.37+grit*.28;
	float fres=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),2.);
	float fire=enabled*(.76+.49*running+.08*sin(elapsed*12.)+.066*sin(elapsed*7.96));
	if(tag>=70 && tag<=73){
		// Вдоль доски проступают тёмные годовые слои. Видимые с торца
		// поленья чуть светлее. Тонкие жилки исчезают за несколько метров.
		vec3 axis=tag==70?local.xyz:(tag==71?local.yxz:local.zxy);
		float radial=length(axis.yz+vec2(.025*cos(axis.x*4.1),.01*sin(axis.x*1.9)));
		float bent=axis.x*.63+radial*78.+stain*2.3+sin(axis.x*8.74+axis.y*21.)*.33;
		float veins=smoothstep(.17,.95,sin(bent*1.51))*smoothstep(-.8,.854,marks.b+stain);
		float lines=sin(bent*3.42+variation*1.36);
		if(tag==73) lines=sin(194.*length(mod(axis.yz,.136)-.068)+stain);
		base*=1.061+variation*1.07-veins*.217*near_factor+lines*.10*fade;
		rough=clamp(.76+grit*.3,.43,.98);
	} else if(tag==74 || tag==75){
		float burn=tag==74?smoothstep(.78,1.17,local.y+.09*stain):.0;
		vec3 smoked=mix(vec3(.026,.019,.016),base,burn*burn+.13);
		base=smoked*(.75+variation+.5*marks.b)+fres*.026;
		float ash=smoothstep(.67,.85,marks.b+grit*.17);
		base+=ash*vec3(.07,.058,.035)*near_factor;
		if(tag==75) {
			float edge=smoothstep(.47,.84,marks.a+stain*.36);
			base+=fire*edge*vec3(.49,.068,.011);
			glow=.9*edge*fire;
		}
		rough=.64+grit*.29;
		steel=.37+burn*.3;
	} else if(tag==76 || tag==32){
		float coal=.53+.41*sin(local.x*38.+elapsed*3.11)+.24*sin(local.y*35.-elapsed*8.86);
		base=mix(vec3(.064,.037,.021),mix(vec3(1.,.067,.006),vec3(1.,.41,.054),coal),enabled);
		glow=fire*(1.7+.61*coal);
	} else if(tag==78){
		base=mix(vec3(.28,.11,.031),vec3(1.,.52,.092),enabled);
		glow=fire*UV2.y*1.31;
	} else if(tag==79 || tag==80 || tag==86 || tag==91 || tag==57){
		float fill=water_fraction;
		vec2 b=vec2(local.x*8.,local.y*9.);
		float h=UV2.y;
		if(tag==79){
			b=local.xz*9.;
			h=.57;
			fill=.9;
		} else if(tag==80){
			b=(local.xy-vec2(-.54,kettle.x))/kettle.z;
			h=.5+.5*b.y;
			b*=5.3;
		} else if(tag==86){
			fill=.53+.22*running+.06*running*sin(5.*elapsed+local.x*14.);
		} else if(tag==57) {
			h=(local.y-2.962)/.282;
		}
		float wave=fill+.019*sin(b.x*1.5+elapsed*2.23)*enabled;
		float on=(1.-smoothstep(wave-.015,wave+.015,h))*step(.00001,fill);
		float crest=(1.-smoothstep(.009,.027,abs(h-wave)))*step(.00001,fill);
		vec2 cell_pos=b-vec2(.0,elapsed*1.157);
		float dots=(1.-smoothstep(.052,.126,length(fract(cell_pos)-.5)))*step(.61,cell(floor(cell_pos)));
		base=mix(vec3(.023,.081,.108),max(vec3(.019,.15,.23),shade*.72),on);
		base+=vec3(.62,.85,.85)*(crest+.47*on*dots*running+fres*.47);
		rough=.158+.07*stain;
		glow=enabled*(.124+.249*on+.41*crest+.19*running);
		if(tag==79){
			vec2 pool=local.xz-vec2(-.54,-.17);
			float ripple=sin(length(pool)*73.-elapsed*5.9+stain*2.7);
			vec2 q=pool*14.;
			float ring=fract(cell(floor(q))+.59*elapsed);
			float foam=1.-smoothstep(.009,.051,abs(length(fract(q)-.5)-.38*ring));
			base*=vec3(.39,.63,.77)*(.82+.21*ripple);
			base+=.49*foam*(1.-ring)*smoothstep(.37,.84,cell(floor(q)))*enabled;
			vec3 wave_n=vec3(.065*ripple,.0,.073*stain);
			NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*wave_n);
		} else if(tag==80){
			base*=1.-.52*smoothstep(3.47,5.4,length(b));
			if(draining){
				// После договора уровень воды остаётся у нуля. Через стекло
				// видна струя на пути к насосу, пока сам котёл в работе.
				float w=.69+.048*(b.y+5.)+.133*sin(elapsed*8.15+b.y);
				float u=b.x+.18*sin(1.05*b.y+elapsed*3.35);
				float stream=1.-smoothstep(w-.08,w+.16,abs(u));
				float cascade=sin(2.4*b.y+elapsed*19.+6.7*u);
				float rim=1.-smoothstep(.0,.16,abs(u-.76*w));
				vec3 tint=vec3(.015,.47,.59)*(.83+.22*cascade)+vec3(.28,.59,.63)*rim;
				float splash=smoothstep(.57,1.0,abs(b.y)*.229)*(.67+.33*cascade);
				vec2 bubble=b*vec2(1.1,.72)+vec2(.0,elapsed*4.12);
				float drip=(1.-smoothstep(.042,.129,length(fract(bubble)-.5)))*step(.89,cell(floor(bubble)));
				base+=running*(stream*tint+(splash+drip)*vec3(.09,.29,.41));
				glow+=(stream*.33+drip*.54)*running;
			}
			NORMAL=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*vec3(b*.058,-1.));
		}
	} else if(tag==87){
		base*=.75+.23*sin(elapsed*2.9+local.x*24.+local.y*11.);
		base+=fres*vec3(.31,.44,.69);
		glow=enabled*(.39+running*.6);
		rough=.17;
	} else if(tag==88){
		float pulse=running*(.61+.39*cos(12.*elapsed-6.283*UV2.y));
		base*=.11+.87*pulse;
		glow=pulse*1.57;
	} else if(tag==92){
		base*=.87+stain*.32+grit*.17;
		base=mix(base,vec3(.81,.95,1.),clamp(fres*.72+marks.g*.96,.0,1.));
		glow=.066+fres*.22;
		rough=.213+.19*marks.g;
	} else if(tag==97){
		float lit=step(UV2.y,supply)*enabled;
		base=mix(vec3(.021,.079,.081),supply>.997?vec3(1.,.049,.011):vec3(.069,.709,.824),lit);
		glow=1.07*lit;
	} else if(tag==9){
		if(full)base=status;
		else if(incoming)base=vec3(.024,.68,1.);
		glow=enabled*blink*(.68+running*.76);
	} else if(tag>=50 && tag<=52){
		int lit=full?52:(warning?51:50);
		float intensity=(lit==tag?enabled:.0);
		base=mix(base*.089,status,intensity);
		glow=1.43*intensity*blink;
	} else if(tag==56){
		base=mix(vec3(.15,.058,.012),vec3(1.,.32,.041),running);
		glow=enabled*running*(1.6+.41*sin(4.*elapsed+local.x));
	} else if(glow<.03){
		// Сколы краски, цинк и припорошённые снегом горизонтальные грани.
		float abrasion=near_factor*clamp(marks.g*1.1+smoothstep(.68,.92,marks.b*.42+marks.a*.22+curvature*.48),.0,.87);
		base*=.95+variation;
		if(steel>.56 || tag==77){
			base=mix(base,vec3(.58,.65,.71),abrasion*.58);
			rough+=.21*grit+.18*marks.g-.046*curvature;
		} else if(steel>.11){
			base=mix(base,vec3(.12,.069,.037),abrasion*.69);
			base=mix(base,vec3(.51,.58,.61),smoothstep(.45,.86,abrasion)*.77);
			rough+=variation*.49;
		}
		float snow=near_factor*smoothstep(.16,.91,before.y)*smoothstep(.59,.91,marks.b+grit*.21);
		base=mix(base,vec3(.68,.78,.85),snow*.48);
		rough+=snow*.18;
		steel*=1.-snow;
	}
	if(glow<.03){
		vec3 relief=mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*vec3(stain,grit,marks.b-.5);
		NORMAL=normalize(NORMAL+near_factor*(relief-NORMAL*dot(relief,NORMAL))*.174);
	}
	ALBEDO=max(base,.0)*mix(.48,1.,COLOR.a);
	ROUGHNESS=clamp(rough,.09,.96);
	METALLIC=steel;
	AO=COLOR.a;
	EMISSION=base*glow;
}
