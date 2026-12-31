shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Толстые куски из фрезы имеют заметную тёмную сердцевину.
// На заснеженном фоне поток должен быть читаем даже без разметки.
uniform sampler2D rime : filter_linear_mipmap,repeat_enable;
uniform sampler2D pressure : filter_linear_mipmap,repeat_enable;
varying vec2 plane;

void vertex() {
	vec3 seed = INSTANCE_CUSTOM.xyz-.5;
	float tip = smoothstep(-.4,.51,VERTEX.y);
	VERTEX.x *= 1.+.87*seed.x*(2.*tip-1.);
	VERTEX.y += .41*VERTEX.x*seed.y;
	VERTEX.z *= 1.+.72*seed.z*sign(VERTEX.x);
	plane = VERTEX.xy+vec2(.72,-.37)*VERTEX.z+seed.xy*2.813;
}

void fragment() {
	vec4 vein=texture(pressure,plane*.289);
	vec4 r=texture(rime,plane*.45);
	float edge=smoothstep(.71,.97,UV.x+.19*(r.a-.38));
	float powder=smoothstep(.52,.81,.65*r.b+.35*r.a);
	vec3 facet=normalize(NORMAL+.163*vec3(r.g-.5,r.a-.5,vein.b-.5));
	float fresnel=pow(1.-clamp(dot(facet,VIEW),0.,1.),2.);
	float white=clamp(.015+.17*powder+.26*vein.r+.57*edge+.41*fresnel,0.,1.);
	vec3 deep=vec3(.006,.032,.058)+COLOR.rgb*mix(vec3(.156,.173,.247),vec3(.357,.474,.63),UV.y);
	vec3 face=mix(deep,vec3(.904,.971,1.),white);
	ALBEDO=face*(1.-vein.g*.48);
	NORMAL=facet;
	SPECULAR=.47;
	ROUGHNESS=.12+.23*edge+.19*powder;
	EMISSION=face*(.025+.078*fresnel+.11*edge);
}
