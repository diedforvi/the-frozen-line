shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

varying vec3 local;
varying vec3 xnormal;
varying vec3 tone;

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
void vertex() {
	local=VERTEX;
	xnormal=NORMAL;
	tone=pow(COLOR.rgb,vec3(2.2));
}
void fragment() {
	vec3 n=abs(xnormal);
	vec2 xy=local.xy;
	if(n.y>max(n.x,n.z)) xy=local.xz;
	else if(n.x>n.z) xy=local.zy;
	int code=int(UV.x+.5);
	float rough=.68;
	float metal=.035;
	float rim=clamp(1.-dot(NORMAL,VIEW),0.,1.);
	float dist=length(VERTEX);
	vec3 col=tone;
	float grain=noise2(xy*673.);
	float patch=noise2(xy*83.);
	float cloud=noise2(xy*23.);
	float roughness=(.55*grain+.25*patch+.2*cloud);
	float prox=1.-smoothstep(3.,16.,dist);
	float weight=1.-smoothstep(.2,1.2,length(fwidth(xy*386.)));
	if (code==1 || code==2 || code==11) {
		rough=(code==11?.154:.244)+.16*(roughness-.4);
		metal=.74;
		float grainline=noise2(xy*vec2(82.,714.));
		col*=.9+.2*grainline;
		if (code==2) col*=.84+.28*cloud;
	} else if (code==3) {
		rough=.254+.21*roughness;
		metal=.26;
		col*=.82+.31*noise2(xy*9.);
		float chip=smoothstep(.73,.84,patch*.5+grain*.25+cloud*.25);
		col=mix(col,vec3(.31,.245,.17),chip*prox*.56);
	} else if (code==4 || code==10 || code==12) {
		rough=.94;
		metal=.0;
		vec2 knit=xy*vec2(297.,215.);
		float stitch=sin((knit.y+abs(fract(knit.x)-.5)*.81)*6.283);
		float rib=sin(knit.x*6.283);
		col*=mix(1.,.51+grain*.6+patch*.26+.09*stitch+.065*rib,prox*weight);
		if(code==12)col*=1.+.117*weight*sin(xy.x*2230.);
		float fuzz=smoothstep(.29,.98,rim);
		EMISSION=col*fuzz*(.034+.21*roughness);
	} else if (code==5) {
		rough=.44+roughness*.33;
		col*=.71+.28*grain+.26*noise2(xy*347.);
	} else if (code==6) {
		rough=.82;
		col*=.94+.08*cloud;
		EMISSION=col*pow(grain,21.)*.28*prox;
	} else if (code==7) {
		rough=.064;
		metal=.28;
		col*=.64;
		EMISSION=vec3(.027,.067,.088)*rim*rim;
	} else if (code==8) {
		rough=.25;
		EMISSION=col*2.85;
	} else if (code==9) {
		float grainline=noise2(xy*vec2(154.,12.));
		col*=.71+.42*grainline+.12*grain;
		rough=.76;
	} else if(code==13) {
		rough=.83;
		col*=.77+.325*grain;
		EMISSION=tone*.156;
	}
	ALBEDO=col;
	AO=UV.y;
	ROUGHNESS=rough;
	METALLIC=metal;
}
