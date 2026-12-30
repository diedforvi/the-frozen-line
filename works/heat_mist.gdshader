shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_mix;

// 0 — струя из сопла, 1 — выхлоп маховика, 2 — забор крупинок в муфту.
uniform int mode=0;
uniform float age=0.;
uniform vec3 destination=vec3(0.,0.,-1.);
varying float seed;
varying float progress;
varying float strength;
varying vec3 tint;

void vertex(){
	float angle=COLOR.g*6.2831853;
	float clock=age*3.8;
	vec3 direction=normalize(destination);
	vec3 side=normalize(cross(direction,vec3(0.,1.,.0001)));
	vec3 above=normalize(cross(side,direction));
	seed=angle;
	float size=.042;
	float t=0.;
	vec3 origin=vec3(0.);
	strength=smoothstep(.0,.053,age)*(1.-smoothstep(.52,.98,age));
	if(mode==0){
		t=fract(COLOR.r+clock*.79);
		float reach=smoothstep(.0,.23,age);
		float cloud=.022+.075*t+.19*t*t*t*t;
		vec3 radial=cos(angle+t*7.)*side+sin(angle+t*7.)*above;
		origin=destination*min(reach,t)+radial*cloud*(.18+COLOR.b*.88);
		origin.y+=.14*t*t*t*age;
		size=(.044+.119*t+.21*pow(t,5.))*(.76+COLOR.b*.53);
		tint=mix(vec3(1.,.66,.35),vec3(.79,.92,1.),smoothstep(.02,.23,t));
		strength*=.55-.18*t;
	} else if(mode==1){
		t=clamp((age-.17*COLOR.r)*1.15,0.,1.);
		float radius=.16+(.82+.79*COLOR.b)*sqrt(t);
		vec3 radial=cos(angle)*side+sin(angle)*above;
		origin=destination+radial*radius-direction*(.32+COLOR.r*sqrt(t)*.67);
		origin.y+=.57*t*t;
		size=.109+.21*t+COLOR.b*.189;
		tint=mix(vec3(1.,.59,.18),vec3(.88,.97,1.),smoothstep(.0,.54,t));
		strength*=.76*smoothstep(.0,.047,t);
	} else {
		t=1.-clamp((age-.41*COLOR.r)*1.78,0.,1.);
		float width=.026+.126*sin(t*3.14159);
		origin=destination*t+width*(cos(angle+t*11.)*side+sin(angle+t*11.)*above);
		origin.y+=.201*sin(t*3.14159);
		size=.012+.029*COLOR.b;
		tint=mix(vec3(.05,.56,.63),vec3(.72,1.,1.),COLOR.g);
		strength*=smoothstep(.0,.08,t)*(1.-smoothstep(.9,1.,t));
	}
	progress=t;
	vec4 view=MODELVIEW_MATRIX*vec4(origin,1.);
	vec2 uv=VERTEX.xy;
	if(mode==2){
		float twist=angle+t*(6.+4.*COLOR.b);
		uv.y*=.61+.28*COLOR.g;
		uv=mat2(vec2(cos(twist),sin(twist)),vec2(-sin(twist),cos(twist)))*uv;
	}
	view.xy+=uv*size;
	POSITION=PROJECTION_MATRIX*view;
}

void fragment(){
	vec2 p=UV*2.-1.;
	float d=length(p);
	float a=seed+3.*progress;
	float edge=.871+.05*cos(6.*p.x+a)+.051*sin(8.*p.y-a)+.065*sin(6.6*(p.x+p.y)+a);
	float opacity=1.-smoothstep(.05,edge,d);
	if(mode==2){
		float facet=max(max(abs(p.x),abs(p.y+p.x*.39)),abs(dot(p,vec2(.73,-.84))));
		opacity=1.-smoothstep(.63,.78,facet);
		opacity*=.78+.22*smoothstep(-.3,.17,p.x-p.y);
	}
	ALBEDO=tint*(.94+.14*p.y);
	if(mode==2){
		ALBEDO*=.71+.43*step(.14,p.x+.52*p.y);
		ALBEDO=mix(ALBEDO,vec3(.88,.96,1.),.65*step(.23,p.y-.41*p.x));
	}
	ALPHA=strength*opacity;
}
