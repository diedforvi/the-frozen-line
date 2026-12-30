shader_type spatial;
render_mode cull_back, specular_disabled;
uniform sampler2D bedrock : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool distant=false;
instance uniform float anchor_z=0.;
varying vec3 site;
varying vec3 outcrop;

void vertex() {
	site=VERTEX;
	if (distant) {
		// Вдали обе копии рельефа сходят под снег до конца повторяемой секции.
		float gap=abs((MODEL_MATRIX*vec4(VERTEX,1.)).z-CAMERA_POSITION_WORLD.z);
		VERTEX.y-=smoothstep(185.,234.,gap)*68.;
	} else {
		site.z+=anchor_z;
	}
	outcrop=NORMAL;
}

void fragment() {
	vec3 wall=normalize(outcrop);
	float side=sign(site.x);
	vec2 facing=vec2(site.z*side+site.x*.43,site.y+site.z*.15-site.x*.33)/24.;
	vec2 axial=vec2(site.x*side+site.z*.20,site.y*1.15+site.z*.15+site.x*.18)/24.;
	float show_x=wall.x*wall.x/(wall.x*wall.x+wall.z*wall.z+.003);
	vec4 cut=mix(texture(bedrock,axial),texture(bedrock,facing),show_x);
	vec4 layers=mix(texture(bedrock,vec2(axial.x*1.25,4.6666667*axial.y+.106*cut.r)),
					texture(bedrock,vec2(facing.x*1.35,4.6666667*facing.y+.106*cut.r)),show_x);
	vec4 grit=mix(texture(bedrock,axial*vec2(4.,8.)),texture(bedrock,vec2(facing.x*5.,facing.y*7.)),show_x);
	vec4 cap=texture(bedrock,site.xz/24.);
	float crevice=smoothstep(.018,.122,cut.b)*smoothstep(.0,.11,layers.b);
	float ledge=.58*layers.r+.22*grit.g+.2*cut.g;
	float roughness=(cut.g-.47)*.44+(ledge-.5)*.51+(grit.r-.47)*.31;
	float rise=wall.y+.82*roughness-.121*(1.-crevice)+.13*(cap.g-.44);
	float fracture=1.-smoothstep(.12,.398,layers.g);
	float stratum=smoothstep(.51,.68,layers.r+cut.g*.37+grit.g*.113);
	float snow=smoothstep(.395,.66,rise+.103*stratum-.04*fracture);
	vec3 stone=mix(vec3(.047,.063,.078),vec3(.236,.214,.185),.24*cut.g+.62*cut.r+.14*stratum);
	stone*=mix(.70,1.,crevice)*(.24+1.12*ledge+.37*(grit.a-.47))*(1.-.52*fracture);
	vec3 drift=vec3(.777,.866,.951)*(.81+.19*cap.r+.113*cap.g);
	ALBEDO=mix(stone,drift,snow);
	if (distant) {
		float underwood=clamp(COLOR.r*1.07-.175+.31*(cap.a-.47),.0,.95);
		ALBEDO=mix(ALBEDO,vec3(.058,.093,.092),underwood);
	}
	vec3 np=vec3(.12*side*(cut.a-.5),roughness+.126*stratum-.117*fracture,.42*(layers.g+cut.r-1.));
	np=mix(np,vec3(cap.gr-.48,.26*(cap.r-.47))*.148,snow);
	NORMAL=normalize(mat3(VIEW_MATRIX)*(wall+np));
	ROUGHNESS=.9;
	AO=clamp(.65+.4*rise+.16*(cut.g-.43),.48,1.);
}

