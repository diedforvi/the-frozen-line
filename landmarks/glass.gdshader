shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform vec3 climate = vec3(.0,.22,1.);
instance uniform vec4 emitter = vec4(1.,.51,.19,.0);
varying vec3 point;

void vertex() {
	point = VERTEX;
}

void fragment() {
	float power = max(emitter.a,climate.x);
	float ridges = .5+.5*cos((point.x+point.z)*174.);
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),2.);
	vec3 tint = mix(vec3(.334,.417,.438),vec3(.62,.719,.746),.44*rim+.25*ridges);
	ALBEDO = tint*(1.-power*.65);
	EMISSION = emitter.rgb*power*(1.71+.28*ridges);
	ROUGHNESS = .214+.15*rim;
	SPECULAR = .54;
}
