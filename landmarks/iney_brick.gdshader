shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec2 tile;
varying vec3 world;

void vertex() {
	tile = vec2(dot(VERTEX, vec3(NORMAL.z,0.,-NORMAL.x)), VERTEX.y);
	world = VERTEX;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float rough(vec2 p) {
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 i=floor(p);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment() {
	vec2 uv=tile*vec2(3.55,10.32);
	uv.x+=floor(uv.y)*.5;
	vec2 id=floor(uv);
	float soot=rough(tile*vec2(2.5,1.18));
	float fine=rough(tile*126.);
	vec2 edge=min(fract(uv),1.-fract(uv))*vec2(2.86,1.);
	float gap=min(edge.x,edge.y)+.034*(fine-.5);
	float mortar=smoothstep(.031,.076+min(.19,fwidth(gap)),gap);
	float tint=hash(id);
	vec3 clay=mix(vec3(.175,.067,.041),vec3(.409,.155,.086),tint)*(.887+.23*soot);
	vec3 paint=mix(vec3(.243,.192,.145),clay,mortar);
	paint*=.75+.39*fine+.10*smoothstep(.105,.5,gap);
	float drift=(.481+.316*soot-world.y)*2.514;
	ALBEDO=mix(paint,vec3(.698,.789,.854),clamp(drift*.682-.532*mortar,0.,.77));
	ROUGHNESS=.93-.135*tint;
	SPECULAR=.21;
}
