shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Мелкие следы щётки, волокна, просветы старой эмали и выцветание.
// Внутренняя координата закреплена на мебели и следует за поездом.
varying vec3 local;
varying vec3 pigment;
varying vec3 world_n;
varying vec3 form_n;

float speck(vec2 corner) {
	vec3 v = fract(corner.xyx * vec3(0.1031,0.153,0.0973));
	v += dot(v,v.yzx + 33.3);
	return fract((v.x+v.z)*v.y);
}
float fibre(vec2 p) {
	vec2 m=floor(p);
	vec2 d=fract(p);
	d=d*d*(3.-2.*d);
	return mix(mix(speck(m),speck(m+vec2(1.,0.)),d.x),mix(speck(m+vec2(0.,1.)),speck(m+1.),d.x),d.y);
}

void vertex(){
	local=VERTEX;
	form_n=abs(NORMAL);
	world_n=NORMAL;
	pigment=COLOR.rgb;
}

void fragment(){
	vec2 p=form_n.x>max(form_n.y,form_n.z)?local.zy:(form_n.y>form_n.z?local.xz:local.xy);
	float edge=smoothstep(.02,.24,local.y);
	float t=fibre(4.*p);
	float sig=fibre(p*vec2(51.,113.));
	float cell=speck(floor(p*431.));
	float dist_fade=1.-smoothstep(.0012,.008,length(fwidth(p)));
	float grains=(fibre(vec2(17.*p.x,228.*p.y+5.*t))-.5)*dist_fade;
	float dent=smoothstep(0.67,.85,sig*.78+cell*.22);
	float wood=step(.24,pigment.r-pigment.b)*step(pigment.r,.61)*step(.18,pigment.g);
	float yellow=step(.63,pigment.r)*step(.22,pigment.r-pigment.b)*step(pigment.b,.35);
	float worn=step(.23,pigment.r)*step(pigment.r,.51)*(1.-wood);
	float paper=step(.72,pigment.b);
	float contrast=(t-.5)*.24+(cell-.5)*.19*dist_fade+(sig-.5)*.13;
	vec3 albedo=pow(pigment,vec3(2.17));
	albedo=albedo*(1.+contrast+grains*(wood*.56+.10));
	albedo=mix(albedo,vec3(.39,.285,.178),worn*dent*.57);
	albedo=mix(albedo,vec3(.125,.061,.019),wood*dent*.24);
	float ao=1.-.235*(1.-smoothstep(.0,.155,abs(local.y-.81)))*(1.-abs(world_n.y));
	ALBEDO=albedo*ao*mix(.68,1.,edge);
	METALLIC=.46*yellow+.075*worn;
	ROUGHNESS=clamp(.65+.16*wood-.28*yellow+.18*grains+.1*t+paper*.12,.32,.94);
	SPECULAR=.38;
}
