shader_type spatial;
varying vec2 ground;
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
void vertex(){
	ground=VERTEX.xz;
}
void fragment(){
	float u=-ground.y;
	float t=(u-4.4)*.0188;
	float x=ground.x-40.5*cos(t);
	float side=abs(x)*inversesqrt(1.+pow(.7614*abs(sin(t)),2.));
	float pole=mod(u-37.+22.,44.)-22.;
	float spot=length(vec2(x+4.49,pole));
	float track=smoothstep(2.05,3.72,side);
	float outskirts=smoothstep(8.21,17.4,side);
	float banks=noise2(ground*.63);
	float shade=noise2(ground*.163);
	float forest=clamp(.17+.37*shade+.18*banks,.0,1.);
	float drift=mix(.267,.93,track);
	drift*=mix(1.,forest,outskirts);
	drift*=.9+.16*shade+.116*banks;
	ALBEDO=vec3(.723,.871,1.)*drift;
	EMISSION=vec3(1.,.412,.095)*exp(-spot*.386)*.389;
	AO=drift;
	ROUGHNESS=.873;
}
