shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

// 16-миллиметровая плёнка. Смещение канала, царапины и дрожание
// определяются номером кадра, которое поступает от монтажной шкалы.
uniform float frame_index = 0.;
uniform float middle = 1.;

float hash(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
		mix(hash(i+vec2(.0,1.)),hash(i+1.),f.x),f.y);
}
float dot_light(vec2 p,float strength,float seed) {
	p+=.00125*(vec2(hash(vec2(frame_index,seed)),hash(vec2(seed,frame_index)))-.5);
	float d=length(p);
	float center=1.-smoothstep(.006,.015,d);
	float bloom=.46*exp(-d*59.)+.104*exp(-d*12.);
	return strength*(center+bloom);
}
void fragment() {
	vec2 uv=UV;
	vec2 pos=(uv-.5)*vec2(1.86,1.);
	pos.x*=1.-.031*pos.y;
	vec2 drift=vec2(hash(vec2(frame_index,19.)),hash(vec2(frame_index,11.)))-.5;
	vec2 film=pos+.0041*drift;
	film.y+=.0019*sin(.12*frame_index)+.001*sin(.29*frame_index);
	float gate=(1.-smoothstep(.765,.822,abs(pos.x)))*(1.-smoothstep(.373,.418,abs(pos.y)));
	float edge=(1.-smoothstep(.777,.91,abs(pos.x)))*(1.-smoothstep(.375,.496,abs(pos.y)));
	float grain=hash(floor(pos*720.));
	float salt=hash(floor(film*370.)+frame_index);
	float stain=noise(pos*vec2(11.,16.))*.3+noise(pos*vec2(116.,128.))*.21+.46;
	float curve=max(.0,1.-dot(film,film)*.71);
	float roll=.957+.042*hash(vec2(frame_index,2.));
	// В нижней части кадра остаются кромка насыпи и след от стыка плёнки.
	float slope=.131+.098*noise(film*vec2(7.,1.))+.019*noise(film*vec2(59.,2.));
	float horizon=smoothstep(slope-.006,slope+.012,film.y);
	float bank=smoothstep(.204,.221,film.y);
	float sky=.104+.057*noise(film*vec2(3.9,11.4))+.037*salt;
	sky=mix(sky,.062+.027*salt,horizon);
	sky=mix(sky,.041+.015*salt,bank);
	float jitter=fract(frame_index*.013);
	float scratch=1.-smoothstep(.0004,.002,abs(film.x+.634-.0016*sin(14.*film.y+jitter)));
	sky+=.058*scratch*(.69+.3*sin(film.y*9.+frame_index*.164));
	float dust=step(.992,hash(floor(film*111.)+frame_index));
	sky*=1.-.32*dust;
	float lamps=dot_light(film-vec2(-.271,-.012),1.,.04)
		+dot_light(film-vec2(.0,-.013),middle,.08)
		+dot_light(film-vec2(.265,-.015),1.,.19);
	vec3 base=vec3(.92,.876,.74)*(sky+.019*grain)*curve*roll*stain;
	ALBEDO=base*gate+vec3(1.,.968,.893)*(3.1*pow(lamps,1.3)+.21*lamps)*roll;
	ALPHA=.92*gate+.076*edge;
}
