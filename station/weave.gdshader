shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 local;
varying vec3 n;
float grain(vec2 p){
	vec3 z=fract(p.xyx*vec3(.1031,.1030,.0973));
	z+=dot(z,z.yzx+33.33);
	return fract((z.x+z.y)*z.z);
}
void vertex(){
	local=VERTEX;
	n=abs(NORMAL);
}
void fragment(){
	vec2 uv=(n.y>.65?local.xz:(n.z>n.x?local.xy:local.zy));
	float g=grain(floor(uv*525.));
	float w=.5+.5*sin(1320.*(uv.x+.53*uv.y));
	float k=1.-smoothstep(.0007,.0025,length(fwidth(uv)));
	ALBEDO=pow(COLOR.rgb,vec3(2.12))*(.972+.058*g+k*((g-.5)*.122+.058*(w-.5)));
	ROUGHNESS=.845+.067*g;
	SPECULAR=.267;
}
