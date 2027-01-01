shader_type spatial;
render_mode cull_disabled;

uniform bool lake=false;
uniform bool relief=false;
uniform bool pressed=false;
uniform bool footprints=false;
uniform float segment=0.0;
uniform float yard_z=1000.0;
uniform float lamp_z=0.0;
uniform ivec2 swept=ivec2(0);
uniform float map_span=32.0;
// X границы у вагона, X столба, дом, открытость ветру.
uniform vec4 shape_info=vec4(0.0);
uniform sampler2D wind_map : filter_linear_mipmap,repeat_enable;
uniform sampler2D pressure : hint_default_black,filter_linear,repeat_disable;
uniform sampler2D sole : filter_linear,repeat_disable;
varying vec3 wp;
varying vec2 local_xz;
varying vec3 wind_shade;

float hash(vec2 p){
	vec3 p3=fract(p.xyx*vec3(.1031,.103,.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise2(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
vec2 tex_uv(vec2 local) {
	return (local+vec2(16.0,11.0))/vec2(map_span,22.0);
}
vec4 read_mask(vec2 local){
	vec2 uv=tex_uv(local);
	if(pressed && uv.x>.0 && uv.x<1.0)return textureLod(pressure,uv,0.0);
	return vec4(0.0);
}
float lump(vec2 at, vec2 extent){
	vec2 q=at/extent;
	float t=max(0.0,1.0-dot(q,q));
	return t*t;
}
vec2 along(vec2 p){
	return vec2(dot(p,vec2(.845,.535)),dot(p,vec2(-.535,.845)));
}
// Положение по высоте. Порывы ветра читаются в единых координатах
// на обеих сторонах пути. Скаты у стен и опор затухают до торцов.
float retained(vec2 loc){
	int cleared=loc.x>.0?swept.x:swept.y;
	if(cleared==0)return 1.;
	float u=clamp(1.5*(loc.y+10.)-.5,.0,29.);
	int k=int(u);
	float x=float((cleared>>k)&1);
	float y=float((cleared>>min(29,k+1))&1);
	return 1.-mix(x,y,smoothstep(.0,1.,fract(u)));
}
float height_at(vec2 p,vec2 loc){
	float x=abs(p.x);
	float inset=smoothstep(1.43,1.94,x);
	if(inset<=0.)return 0.;
	vec4 info=shape_info;
	vec4 w=textureLod(wind_map,along(p)*vec2(.078,.031),0.);
	vec4 banks=textureLod(wind_map,p*vec2(.046,.039)+vec2(.16,.27),0.);
	vec4 tr=read_mask(loc);
	float cut=1.0-smoothstep(8.42,9.96,abs(loc.y));
	float wind=mix(.43,info.w,cut);
	float base=.004+pow(w.r,3.)*.207+pow(w.g,2.)*.074+pow(w.b,3.)*.037;
	float flank=smoothstep(9.,13.4,x)*wind;
	float plain=base*(.85+.9*flank)*wind;
	float mound=0.0;
	if(info.x>0.0){
		float unbroken=retained(loc);
		float toe=x-info.x;
		float apron=1.-smoothstep(.0,1.17+1.24*banks.r,max(0.,toe+(.5-w.g)*.43));
		float exposed=smoothstep(.352,.715,banks.r*.58+w.r*.42);
		mound=(.047+.484*exposed)*apron*(.64+.665*w.g)*unbroken;
		// Вся зона у входа до нижней кромки, обеих стоек и
		// наклонной плиты остаётся на уровне физического основания.
		float service=1.-smoothstep(1.26,2.31,abs(loc.y-5.8));
		if(p.x>0.0){
			mound*=1.-service;
			plain*=1.-service*(1.-smoothstep(3.87,5.51,x));
		}
		float close=1.-smoothstep(.42,1.13,toe);
		plain*=1.-close*cut*(1.-unbroken);
	}
	if(info.y>0.0 && loc.x>7.){
		vec2 lp=loc-vec2(info.y,lamp_z);
		mound+=.29*lump(lp-vec2(.21,-.12),vec2(.89,.68));
		mound+=.134*lump(lp-vec2(.42,.39),vec2(1.28,1.15));
	}
	if(loc.x< -6.8 && mod(segment,2.)==0.){
		mound+=.255*lump(loc-vec2(-9.18,7.88),vec2(1.11,1.20));
	}
	if(info.z>.0 && loc.x>10.){
		float e=abs(loc.y);
		float wall=1.-smoothstep(.0,1.58,abs(loc.x-12.31+.3*(w.r-.5)));
		mound+=wall*smoothstep(1.18,2.86,abs(loc.y-.84))*(1.-smoothstep(4.05,6.32,e))*(.17+.28*banks.g);
	}
	if(abs(segment)<1.5 && loc.x>10.){
		vec2 houses=vec2(loc.x,p.y);
		// У вывески и у дверей вокзала.
		if(p.y>9.0)mound+=.215*lump(houses-vec2(12.,12.31),vec2(1.08,.88));
		float porch=1.-smoothstep(.0,.7,length(max(abs(houses-vec2(16.5,.87))-vec2(5.5,1.48),vec2(.0))));
		plain*=1.-porch;
		mound*=1.-porch;
		// Доски и полы внутри мастерской, дома и крытой галереи.
		plain*=1.-smoothstep(13.15,15.25,loc.x);
		mound*=1.-smoothstep(14.55,16.3,loc.x);
	}
	float ridge=smoothstep(.21,.64,w.g)*smoothstep(.38,.78,banks.g);
	float cover=inset*(plain*(.72+ridge*.77)+mound*info.w*cut);
	// Утоптанная площадка и доски у входа. На общей кромке двух
	// секций расстояние до середины двора одинаково с обеих сторон.
	float yard=abs(p.y-yard_z);
	if(loc.x>10. && yard<26.){
		float swept_yard=smoothstep(10.,11.7,loc.x)*(1.-smoothstep(22.,26.,yard));
		cover=mix(cover,min(.011,cover*.08),swept_yard);
	}
	if(lake)cover*=.40;
	float compression=max(max(tr.r*.78,tr.g*.93),tr.a);
	return cover*(1.-compression);
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local_xz=VERTEX.xz;
	wind_shade=vec3(0.);
	if(relief){
		float h=height_at(wp.xz,local_xz);
		VERTEX.y+=h;
		wp.y+=h;
		if(abs(CAMERA_POSITION_WORLD.z-wp.z)<44.){
			vec2 a=vec2(.081,.0);
			float dx=height_at(wp.xz+a.xy,local_xz+a.xy)-h;
			float dz=height_at(wp.xz+a.yx,local_xz+a.yx)-h;
			NORMAL=normalize(vec3(-dx,a.x,-dz));
			wind_shade=vec3(NORMAL.xz,h);
		}
	}
}
void fragment(){
	vec2 uv=wp.xz;
	float dist=-VERTEX.z;
	float near_factor=1.-smoothstep(5.,17.,dist);
	vec4 layers=vec4(0.);
	float broad=.56;
	float ridges=.5;
	float grain=.5;
	float br=.975;
	float gloss=.0;
	float print_depth=0.0;
	float border=0.;
	if(relief && dist<70.){
		vec2 p=along(uv);
		vec4 d=texture(wind_map,p*vec2(.078,.031));
		vec4 f=texture(wind_map,p*vec2(.36,.185));
		broad=d.r;
		ridges=d.b;
		grain=f.a;
		float across=clamp(wind_shade.x*.94+wind_shade.y*.36,-.65,.65);
		float drift=mix(1.,.51,smoothstep(33.,69.,dist));
		float shelter=clamp(.19-(d.r-.5)*.49-(d.g-.5)*.346-(d.b-.5)*.14-.89*across,.0,.68);
		float edge=abs(local_xz.x)-shape_info.x;
		float pocket=shape_info.x>0.?(1.-smoothstep(.0,1.36,edge))*(1.-smoothstep(8.42,9.96,abs(local_xz.y))):0.;
		// Вогнутые полосы темнее гребней. Ветровая рябь ориентирована
		// поперёк дороги и не поворачивается вместе с наблюдателем.
		br=.99-drift*(.51*shelter+.155*pocket)+.086*across;
		float coarseness=texture(wind_map,p*vec2(.78,.32)+.03*d.rg).b;
		br+=near_factor*((grain-.5)*.173+(f.b-.5)*.096+(coarseness-.5)*.139);
		float scud=smoothstep(.39,.66,d.b+.13*(d.g-.42));
		br-=.055*(1.-scud)*near_factor;
		layers=read_mask(local_xz);
		if(footprints && dist<17.){
			vec2 coords=tex_uv(local_xz);
			float mark=texture(sole,coords).r;
			print_depth=max(.0,.50196-mark)*near_factor;
			border=max(.0,mark-.502)*near_factor;
			// Косой свет внутри следа различает утопленный носок,
			// край каблука и рыхлый валик вокруг подошвы.
			if(dist<8.0 && layers.r>.005){
				vec2 offset=vec2(.019,.011)/vec2(map_span,22.);
				float scuff=texture(sole,coords+offset).r-texture(sole,coords-offset).r;
				br+=scuff*.41*(1.-smoothstep(3.,7.8,dist));
			}
		}
		float rib=.5+.5*cos(wp.z*54.+sin(wp.x*14.)*1.9);
		float smooth_path=smoothstep(.22,.91,layers.r);
		br*=(max(.27,1.-layers.r*.264-layers.g*(.358+.164*rib)-print_depth*(.742-.161*smooth_path))+border*.356);
		br+=smooth_path*.055*(grain-.5);
		float film=smoothstep(.145,.65,layers.b*(.78+.44*d.r)+(.55-f.g)*.44);
		gloss=clamp(max(film,layers.r*.36+layers.g*.57+print_depth*.33),.0,1.);
		br*=1.-film*.524-layers.a*.14;
		br*=1.-smoothstep(.73,.995,layers.a)*.095;
	} else if(!relief) {
		broad=noise2(uv*.38);
		ridges=noise2(vec2(uv.x*1.8+uv.y*.42+1.5*broad,uv.y*.7));
		grain=noise2(uv*71.);
		br=.91+.06*ridges+.08*broad+(grain-.5)*.11*near_factor;
	}
	vec3 blue=vec3(.785,.891,.964);
	if(relief){
		float shadow=clamp(.23-(br-.84)*1.36,.0,.79);
		blue=mix(blue,vec3(.411,.633,.842),shadow);
		blue=mix(blue,vec3(.223,.369,.414),layers.b*.78);
	}
	ALBEDO=blue*br;
	ROUGHNESS=mix(.79,.24,gloss);
	if(lake && abs(wp.x)>4.) {
		float pools=smoothstep(.32,.68,broad+.1*ridges);
		ALBEDO=mix(ALBEDO,vec3(.18,.42,.64)*br,pools);
		ROUGHNESS=mix(.76,.11,pools);
		METALLIC=.3*pools;
	}
	float sparkle=smoothstep(.90,.99,grain)*near_factor;
	SPECULAR=.25+.65*sparkle+.1*gloss;
	NORMAL=normalize(NORMAL + vec3((grain-.5)*.126*near_factor,(ridges-.5)*.112,0.));
}
