shader_type spatial;
render_mode cull_disabled;
uniform bool lake=false;
varying vec3 wp;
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
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 uv=wp.xz;
	float broad=noise2(uv*.38);
	float ridges=noise2(vec2(uv.x*1.8+uv.y*.42+1.5*broad,uv.y*.7));
	float grain=noise2(uv*71.);
	float bright=.91+.06*ridges+.08*broad;
	float near_factor=1.-smoothstep(4.,15.,-VERTEX.z);
	bright+=(grain-.5)*.11*near_factor;
	ALBEDO=vec3(.785,.891,.964)*bright;
	ROUGHNESS=.79;
	if(lake && abs(wp.x)>4.) {
		float pools=smoothstep(.32,.68,broad+.1*ridges);
		ALBEDO=mix(ALBEDO,vec3(.18,.42,.64)*bright,pools);
		ROUGHNESS=mix(.76,.11,pools);
		METALLIC=.3*pools;
	}
	float sparkle=smoothstep(.93,.99,grain)*near_factor;
	SPECULAR=.25+.7*sparkle;
	NORMAL=normalize(NORMAL + vec3((grain-.5)*.048*near_factor,(ridges-.5)*.07,0.));
}
