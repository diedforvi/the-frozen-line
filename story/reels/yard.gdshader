shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float seconds=0.;
float seed(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(seed(i),seed(i+vec2(1.,0.)),f.x),
		mix(seed(i+vec2(.0,1.)),seed(i+1.),f.x),f.y);
}
float flake(vec2 p,float level,float t) {
	vec2 q=(p+vec2(.013,-.106)*t*(1.+.13*level))*level;
	q.x+=.6*sin(.72*q.y+t*.87);
	vec2 k=floor(q);
	vec2 f=fract(q)-.5;
	float r=seed(k);
	return step(.67,r)*(1.-smoothstep(.007,.047+.064*r,length(f)));
}
void fragment() {
	vec2 p=UV;
	vec3 sky=mix(vec3(.032,.086,.173),vec3(.42,.64,.79),UV.y);
	sky*=.79+.27*noise(p*vec2(7.,19.))+.16*noise(p*vec2(21.,43.));
	float ridge=.346-.057*noise(vec2(p.x*7.,.1))-.014*noise(vec2(p.x*39.,.4));
	sky=mix(sky,vec3(.047,.128,.202),smoothstep(ridge-.016,ridge+.001,p.y));
	for(int i=0;i<2;i++) {
		float offset=float(i)*.461;
		float x=p.x+offset;
		float roof=.339+floor(x*5.)*.014+seed(vec2(floor(x*5.),.5))*.15;
		if (p.y>roof && fract(x*5.)<.713) {
			vec2 windows=vec2(x*56.,(p.y-roof)*29.);
			vec2 cell=abs(fract(windows)-.5);
			float on=seed(floor(windows)+offset);
			float pane=(1.-smoothstep(.169,.219,cell.x))*(1.-smoothstep(.156,.204,cell.y));
			vec3 emission=on>.84?vec3(1.,.616,.28):vec3(.101,.167,.198);
			vec3 wall=vec3(.029,.073,.118)+.031*fract(x*5.);
			vec3 snow=vec3(.25,.39,.45)*(1.-smoothstep(.0,.006,p.y-roof));
			sky=wall+emission*pane+snow;
		}
	}
	float trees=.741-.111*noise(vec2(p.x*47.,.71))-.063*noise(vec2(p.x*215.,1.824));
	sky=mix(sky,vec3(.022,.061,.084),smoothstep(trees-.011,trees+.005,p.y));
	sky+=.079*flake(p,56.,seconds*.17)+.157*flake(p,28.,seconds*.266)+.369*flake(p,17.,seconds*.421);
	vec2 d=abs(p*2.-1.);
	float fog=smoothstep(.531,.942,max(d.x,d.y))*.41;
	fog+=.059*noise(p*186.)+.114*noise(p*53.);
	ALBEDO=mix(sky,vec3(.47,.638,.741),fog);
}
