shader_type sky;
uniform vec3 luna=vec3(.247,.168,-.954);
uniform float radius=.034;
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
void sky(){
	vec3 d=EYEDIR;
	vec3 moon=normalize(luna);
	float high=max(.0,d.y);
	float q=distance(d,moon);
	vec3 col=mix(vec3(.106,.162,.301),vec3(.003,.012,.049),smoothstep(.028,.39,high));
	col=mix(col,vec3(.003,.007,.029),smoothstep(.44,.94,high));
	col+=vec3(.095,.023,.032)*exp(-17.*high);
	vec2 layer=vec2(d.x+.29*d.z,high+.075*d.x-.022*d.z);
	vec2 uv=layer*vec2(4.,33.);
	float wave=noise2(uv*.5);
	uv.y+=wave*1.95;
	float cloud=noise2(uv)*.43+noise2(uv*2.15)*.29+noise2(uv*4.4)*.162+noise2(uv*9.1)*.074+noise2(uv*19.7)*.044;
	float strand=smoothstep(.367,.641,cloud)*smoothstep(.013,.109,high);
	float stars=.0;
	for(int i=0;i<2;i++){
		vec2 p=layer*vec2(173.,154.)/(1.+float(i)*.78);
		float value=hash(floor(p)*mat2(vec2(.78,.93),vec2(-.93,.78)));
		float size=.395+.113*sin(value*12.7);
		stars+=smoothstep(.984,.9997,value)*(1.-smoothstep(.017,size,distance(fract(p),vec2(.5))))*(1.-.56*float(i));
	}
	col+=stars*smoothstep(.097,.452,high)*.55;
	float glow=.115*exp(-q*2.4)+.424*exp(-q*10.4)+1.4*exp(-q*57.);
	vec3 silver=vec3(.654,.857,1.);
	col+=silver*glow;
	if (q<radius*1.1) {
		vec2 p=layer*4./radius;
		float crater=noise2(p*.82)*.32+noise2(p*2.)*.23+noise2(p*5.)*.156+noise2(p*9.)*.093+.124;
		float phase=smoothstep(-.51,.131,(d.x-moon.x)/radius+.51);
		vec3 rock=mix(vec3(.821,1.,1.3),vec3(3.83,3.54,2.836),phase);
		col=mix(col,rock*(.037+crater*crater*2.21),1.-smoothstep(.967,1.01,q/radius));
	}
	vec3 dusk=mix(vec3(.017,.041,.092),vec3(.011,.026,.057),high);
	vec3 scatter=silver*glow*.74;
	float bright=exp(-q*4.)+.36;
	col=mix(col,dusk+scatter+vec3(.067,.099,.149)*bright*(1.-smoothstep(.434,.647,cloud)),strand*.867);
	COLOR=col;
}
