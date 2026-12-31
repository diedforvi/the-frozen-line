shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float t = -1.;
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
float segment(vec2 p,vec2 a,vec2 b){
	vec2 ab=b-a;
	return length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.,1.));
}
float scratch(vec2 p){
	// Положение скола задано на самом стекле. Блик зависит от точки
	// наблюдения, а форма щербинки не меняется при смене ракурса.
	float d=segment(p,vec2(.362,.765),vec2(.429,.634));
	d=min(d,segment(p,vec2(.429,.634),vec2(.447,.623)));
	d=min(d,segment(p,vec2(.447,.623),vec2(.435,.577)));
	d=min(d,segment(p,vec2(.435,.577),vec2(.464,.535)));
	d=min(d,segment(p,vec2(.464,.535),vec2(.499,.37)));
	d=min(d,segment(p,vec2(.499,.37),vec2(.503,.311)));
	d=min(d,segment(p,vec2(.435,.577),vec2(.412,.548)));
	d=min(d,segment(p,vec2(.412,.548),vec2(.381,.473)));
	return d;
}
float tree(vec2 p, float seed){
	float index=floor(p.x);
	float size=.2+hash(vec2(index,seed))*.49;
	float y=(p.y+.078)/size;
	float d=abs(fract(p.x)-.5);
	float branch=fract(y*5.+seed)*.35+.65;
	return smoothstep(.034,-.034,d-(1.-y)*branch*.56);
}
float pane(vec2 p,float edge){
	vec2 d=abs(p)-vec2(.315,.41);
	float border=min(max(d.x,d.y),0.)+length(max(d,vec2(0.)))-.082;
	float glow=1.-smoothstep(edge*.16,edge+.035,border);
	float sill=1.-smoothstep(.007,.03+edge,abs(p.y-.197));
	float mullion=1.-smoothstep(.004,.023+edge,abs(p.x-.141));
	float drape=.81+.18*sin(9.*p.x-.32);
	return glow*(1.-max(sill,mullion)*.88)*drape;
}
float answer(float i) {
	float index=clamp(i,0.,10.);
	float delay=.529+.227*index+.139*floor(index*.341);
	float stage=t-delay;
	float on=smoothstep(.0,.117,stage);
	float blink=1.-.41*smoothstep(.097,.154,stage)*(1.-smoothstep(.157,.237,stage));
	return on*blink*(.92+.19*sin(7.*i));
}
void fragment(){
	vec2 uv=UV;
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec2 water=vec2(uv.x*2.8,uv.y);
	float grain=noise2(water*512.);
	float band=noise2(water*21.);
	vec2 edge=min(vec2(1.)-uv,uv)*vec2(2.8,1.);
	float dist=min(edge.x,edge.y);
	float frost=1.-smoothstep(.024,.141,dist-.129*(band-.42)-.041*(grain-.31));
	float lace=noise2(water*121.);
	float bloom=noise2(water*vec2(8.,83.));
	float wet=pow(grain,6.)+max(0.,bloom*.62-.23);
	float arc=0.;
	for(int j=0;j<2;j++){
		vec2 blade=water-vec2((.447+.433*float(j))*2.8,.001);
		float radius=length(blade);
		arc+=.197*exp(-abs(radius-.99)*98.)*step(.06,blade.y);
		arc+=.021*sin(radius*354.)*smoothstep(.32,.89,radius)*(1.-smoothstep(.91,.97,radius));
	}
	vec2 horizon=vec2(uv.x+.265*ray.z,uv.y+.104*ray.y-.1);
	float wood=tree(horizon*vec2(17.,.87),3.);
	float near=tree(horizon*vec2(9.,.73)+vec2(.41,.19),6.);
	vec3 col=mix(vec3(.045,.133,.211),vec3(.08,.15,.197),uv.y);
	col*=.79+.18*band+.07*grain;
	col*=1.-.57*wood;
	col*=1.-.53*near;
	float light=0.;
	float haze=0.;
	vec2 q=vec2((uv.x-.044-.024*ray.z)*12.,(uv.y-.499-.162*(uv.x-.5)+.043*ray.y)*3.54);
	q.y+=.21*pow(uv.x-.35,2.);
	q.x+=.016*(noise2(water*42.)-.5);
	float cell=floor(q.x);
	vec2 here=vec2(fract(q.x)-.5,q.y);
	for(int j=-1;j<2;j++){
		float i=cell+float(j);
		if (i>=0. && i<=10.){
			float step_lamp=answer(i);
			vec2 local=here-vec2(float(j),0.);
			local.y+=.033*sin(i*1.65);
			light+=step_lamp*pane(local,.025);
			light+=.164*step_lamp*pane(local+vec2(.061,-.053),.07);
			haze+=step_lamp*exp(-dot(local,local*vec2(1.38,1.64))*1.36);
		}
	}
	float thermal=light*(.739+.28*band+.126*grain);
	vec3 gold=mix(vec3(1.,.345,.061),vec3(1.,.753,.352),clamp(.65*thermal+.32*band,0.,1.));
	float run=pow(max(0.,noise2(water*vec2(126.,3.))-.37),3.)*haze;
	col+=gold*(.948*thermal+.109*haze+run*1.3);
	col+=vec3(.39,.685,.906)*(arc+.17*wet*band)*.4;
	float scar=scratch(uv+vec2(.0016,.0012)*(grain-.5));
	float chip=length((uv-vec2(.435,.577))*vec2(2.8,1.));
	float scratch_light=1.-smoothstep(.00046,.0021,scar);
	scratch_light+=.85*(1.-smoothstep(.0,.018,chip));
	col*=1.-.67*(1.-smoothstep(.0012,.0038,scar));
	col+=mix(vec3(.376,.68,.84),vec3(1.39,.77,.431),clamp(haze,0.,1.))*scratch_light*(.41+.64*grain);
	vec3 frost_light=vec3(.22,.37,.53)*(grain+.81*lace+.13);
	col=mix(col,frost_light,frost*.916);
	float glint=length((uv-vec2(.675+.19*ray.z,.799))*vec2(2.81,1.));
	col+=vec3(.712,.892,1.)*.061*exp(-glint*3.8);
	ALBEDO=col;
	ALPHA=clamp(.634+.083*band+.31*frost+.22*haze+.27*light+.28*scratch_light,.0,1.);
}
