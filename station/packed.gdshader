shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never;
varying vec3 world_pos;
float rnd(vec2 p){
	vec3 z=fract(p.xyx*vec3(.1031,.1030,.0973));
	z+=dot(z,z.yzx+33.33);
	return fract((z.x+z.y)*z.z);
}
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(rnd(i),rnd(i+vec2(1.,0.)),f.x),mix(rnd(i+vec2(0.,1.)),rnd(i+vec2(1.)),f.x),f.y);
}
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 p=world_pos.xz;
	float m=noise(p*2.7+.61*noise(p*6.));
	float dotty=noise(p*32.);
	float width=COLOR.r;
	float k=m*.63+dotty*.37;
	float softness=1.-smoothstep(.42,.99,width+.31*(k-.5));
	vec3 cold=vec3(.53,.621,.669);
	vec3 warm=vec3(.596,.538,.45);
	float dirt=.17+.57*smoothstep(.57,.946,k);
	float gleam=.87+.17*dotty+.11*m;
	if(COLOR.g>.55){
		ALBEDO=vec3(.364,.423,.458)*gleam;
		ALPHA=.67*softness*(1.-smoothstep(8.,20.,-VERTEX.z));
	}else{
		ALBEDO=mix(cold,warm,dirt)*gleam;
		ALPHA=softness*(.53+.375*m);
	}
	ROUGHNESS=.79+.145*k;
	NORMAL=normalize(NORMAL + vec3((dotty-.5)*.064,(m-.5)*.18,0.));
}
