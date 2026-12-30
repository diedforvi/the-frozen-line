shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D snow_pack : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float anchor=0.;
varying vec3 site;
varying vec3 world;
void vertex() {
	site=VERTEX;
	site.z+=anchor;
	vec3 f=vec3(.143989663,.353429174,.615228561);
	vec3 q=site.z*f+site.x*vec3(.35,.545,-.17);
	vec3 weights=vec3(.51,.28,.16);
	float crest=dot(weights,sin(q));
	VERTEX.y+=UV.x*crest;
	NORMAL=normalize(NORMAL-vec3(UV.y*crest+.125*UV.x*cos(q.x),0.,UV.x*dot(weights*f,cos(q))));
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 p=site.xz;
	vec4 banks=texture(snow_pack,p/12.);
	vec4 grain=texture(snow_pack,p*.76875);
	vec4 dust=texture(snow_pack,p*3.);
	float width=abs(p.x);
	float track=1.-smoothstep(.97,1.49,width+.18*banks.r);
	float near_factor=1.-smoothstep(8.,34.,-VERTEX.z);
	float base=.89+.125*banks.r+.068*banks.g+.064*grain.g;
	float glint=smoothstep(.742,.9,dust.g)*near_factor;
	float rut=1.-smoothstep(.015,.157,abs(width-1.865)-.067*banks.a);
	float bed=smoothstep(.482,.706,.68*grain.r+.32*banks.r)*track;
	float ballast=bed*(.46+.47*grain.b);
	vec3 snow=vec3(.764,.874,.942)*(base-.088*rut+.078*glint);
	vec3 dark=mix(vec3(.063,.074,.081),vec3(.334,.325,.31),dust.r);
	float train=smoothstep(-10.6,-8.7,world.z)*(1.-smoothstep(1.1,2.31,width));
	float wheels=1.-smoothstep(.18,1.4,abs(abs(mod(world.z+10.,20.)-10.)-6.408)-.716);
	float occlusion=1.-train*(.4+.22*wheels);
	ALBEDO=mix(snow,dark,ballast)*occlusion;
	ROUGHNESS=.75+.086*grain.r-.123*glint;
	SPECULAR=.26+.43*glint;
	AO=occlusion;
	vec2 roughness=(grain.ga-.5)*.084+(banks.rg-.5)*.073;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(roughness.x,0.,roughness.y));
}
