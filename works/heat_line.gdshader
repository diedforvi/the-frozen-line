shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Гибкий шланг в теплоизоляционной оплётке. Точка привязки — муфта кузова.
// На снегу путь огибает ходовую часть, у печи выходит к запорному крану.
uniform vec3 destination=vec3(0.,0.,1.);
uniform vec3 joint_a=vec3(0.);
uniform vec3 joint_b=vec3(0.);
uniform vec3 joint_c=vec3(0.);
uniform vec3 joint_d=vec3(0.);
uniform vec4 lengths=vec4(.20,.40,.60,.80);
uniform float floor_y=-1.;
uniform float span=1.;
uniform float clock_s=0.;
varying float along;
varying float spiral;

vec3 curve(vec3 a,vec3 b,vec3 c,vec3 d,float t) {
	float n=min(length(c-b),1.25);
	vec3 u=(c-a)*n/max(.001,length(c-a));
	vec3 v=(d-b)*n/max(.001,length(d-b));
	return mix(b,c,t*t*(3.-2.*t))+t*(1.-t)*((1.-t)*u-t*v);
}

vec3 at(float t) {
	vec4 d=lengths;
	vec3 zero=vec3(0.);
	vec3 end=destination;
	if(t<d.x) return curve(joint_a-vec3(0.,0.,1.),zero,joint_a,joint_b,t/d.x);
	if(t<d.y) return curve(zero,joint_a,joint_b,joint_c,(t-d.x)/max(.0001,d.y-d.x));
	if(t<d.z) return curve(joint_a,joint_b,joint_c,joint_d,(t-d.y)/max(.0001,d.z-d.y));
	if(t<d.w) return curve(joint_b,joint_c,joint_d,end,(t-d.z)/max(.0001,d.w-d.z));
	return curve(joint_c,joint_d,end,end+(end-joint_d),(t-d.w)/max(.0001,1.-d.w));
}

void vertex(){
	float t=UV.y;
	along=t*span;
	spiral=UV.x;
	vec3 center=at(t);
	vec3 axis=normalize(at(t+.0005)-at(t-.0005));
	vec3 right=normalize(cross(vec3(0.,1.,.0001),axis));
	vec3 up=normalize(cross(axis,right));
	vec3 radial=right*VERTEX.x+up*VERTEX.y;
	float thick=.027+.006*step(.91,fract(along*6.));
	thick+=.024*(1.-smoothstep(.059,.127,min(t,1.-t)*span));
	center.y=max(center.y,floor_y);
	VERTEX=center+radial*thick;
	NORMAL=radial;
}

void fragment(){
	float line=smoothstep(.28,.34,abs(fract(4.5*along+spiral*3.)-.5));
	float gap=fract(along*1.98);
	float stripe=1.-smoothstep(.042,.061,abs(gap-.5));
	float pulse=pow(max(0.,cos(along*3.1-clock_s*9.)),11.);
	vec3 sleeve=mix(vec3(.024,.047,.052),vec3(.12,.068,.025),line);
	ALBEDO=mix(sleeve,vec3(.97,.433,.049),stripe);
	METALLIC=.37;
	ROUGHNESS=.42;
	EMISSION=vec3(1.,.378,.037)*(.71*stripe+.12*line+pulse*1.59);
}
