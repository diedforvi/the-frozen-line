shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 pos;
varying vec3 local_n;
uniform float fibre=1.0;
uniform float varnish=.13;
float h(vec2 p){
	vec3 p3=fract(p.xyx*vec3(.1031,.1030,.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(h(i),h(i+vec2(1.,0.)),f.x),mix(h(i+vec2(0.,1.)),h(i+vec2(1.)),f.x),f.y);
}
void vertex(){
	pos=VERTEX;
	local_n=abs(NORMAL);
}
void fragment(){
	vec2 uv=local_n.y>.61?pos.xz:(local_n.x>local_n.z?pos.zy:pos.xy);
	float cloud=noise(uv*vec2(3.2,2.4));
	float grain=noise(vec2(uv.x*2.7,uv.y*82.+cloud*4.5));
	float speck=noise(uv*115.);
	float wear=mix(.95+.22*speck,.83+.27*grain+.07*speck,fibre)+.15*(cloud-.5);
	ALBEDO=pow(COLOR.rgb,vec3(2.15))*wear;
	ROUGHNESS=clamp(.89-varnish+.18*cloud-.15*grain,.32,.96);
	SPECULAR=.26+varnish;
}
