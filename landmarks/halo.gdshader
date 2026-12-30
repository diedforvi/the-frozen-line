shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, skip_vertex_transform;
uniform vec3 climate = vec3(.0,.22,1.);
instance uniform vec4 emitter = vec4(1.,.51,.19,.0);

void vertex() {
	float scale = length(MODEL_MATRIX[0].xyz);
	vec3 origin = MODELVIEW_MATRIX[3].xyz;
	VERTEX = origin+vec3(VERTEX.xy*scale,min(.15,.16*scale));
}

void fragment() {
	vec2 p = (UV-.5)*2.;
	float q = dot(p,p);
	float core = .62*exp(-33.*q)+.297*exp(-9.1*q);
	float haze = (.167+.34*climate.y)*climate.z*exp(-3.78*q);
	float power = max(emitter.a,climate.x);
	float reach = 1.-smoothstep(53.,82.,length(VERTEX));
	ALBEDO = emitter.rgb;
	ALPHA = (core+haze)*power*reach*(1.-smoothstep(.73,1.,q));
}
