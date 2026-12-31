shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Медная патина и потёртости на видимых под косым углом плоскостях.
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float metal = .28;
uniform float matte = .46;
varying vec3 object;
varying vec3 plane;

void vertex() {
	object=VERTEX;
	plane=abs(NORMAL);
}

void fragment() {
	vec2 uv=plane.z>max(plane.x,plane.y)?object.xy:(plane.x>plane.y?object.zy:object.xz);
	vec4 cut=texture(wear,uv*vec2(4.3,4.7));
	vec4 flecks=texture(wear,vec2(.37,.23)+uv*vec2(1.63,23.618));
	vec4 etched=texture(grain,uv*8.637);
	vec4 smear=texture(wear,uv*vec2(2.214,.964));
	vec3 pigment=pow(COLOR.rgb,vec3(2.2));
	float woody=step(.16,COLOR.r)*step(COLOR.g*1.52,COLOR.r)*step(COLOR.r,.52);
	float brass=smoothstep(.57,.84,COLOR.r)*smoothstep(.72,.879,COLOR.r+COLOR.g-COLOR.b*1.25);
	float depth=clamp(1.076-.291*smear.r+.216*(cut.b-.5)+.261*(cut.a-.5),.69,1.22);
	float rub=clamp(1.41*cut.g+.62*flecks.g+smoothstep(.651,.927,cut.a*.73+.47*smear.b)*.54,.0,1.);
	float grainline=sin(39.*smear.r+352.*uv.x+3.1*flecks.g);
	vec3 base=pigment*depth*(1.+.242*(flecks.g-.17)+.089*woody*grainline);
	base*=1.+brass*((flecks.b-.512)*.361+(etched.r-.5)*.167);
	vec3 bare=mix(vec3(.169,.173,.158),vec3(.69,.424,.179),brass);
	base=mix(base,bare,.51*rub*(1.-woody));
	base*=1.-.239*smoothstep(.687,.813,smear.a)*smoothstep(.671,.889,cut.r);
	ALBEDO=base;
	METALLIC=clamp(metal+.217*brass-.121*cut.r+.193*rub-.283*woody,.0,.67);
	ROUGHNESS=clamp(matte+.212*(cut.r-.5)+.104*(cut.b-.5)+.124*woody-.083*brass,.224,.816);
	vec2 ridge=(etched.rg-.5)*.185+(cut.rb-.5)*.121;
	NORMAL=normalize(NORMAL+vec3(ridge,.0)*.39);
	SPECULAR=.489;
}
