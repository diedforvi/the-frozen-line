shader_type spatial;
render_mode depth_draw_never, cull_disabled, blend_mix, unshaded, fog_disabled;
varying vec3 local;
void vertex() {local=VERTEX;}
void fragment() {
	vec3 normal=normalize(NORMAL);
	float edge=1.-abs(dot(normal,VIEW));
	float angle=atan(local.x,local.z);
	float faceted=pow(max(0.,cos(angle*16.)),11.);
	float band=smoothstep(.013,.023,local.y)*(1.-smoothstep(.078,.097,local.y));
	float cool=pow(max(0.,cos(angle-1.11)),29.);
	float warm=pow(max(0.,cos(angle+.756)),63.);
	float shine=faceted*band;
	ALBEDO=mix(vec3(.321,.447,.521),vec3(.802,.891,1.),edge);
	ALBEDO+=vec3(.77,.91,1.)*cool+vec3(1.,.752,.41)*warm+shine*.31;
	ALPHA=.046+edge*edge*.46+.108*cool+.167*warm+.124*shine;
}
