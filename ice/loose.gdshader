shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// На снегу различим холодный насыщенный излом, в тени видна светлая
// грань. Свет перемещается по ребру только рядом с наблюдателем.
varying vec3 center;

void vertex() {
	center = MODEL_MATRIX[3].xyz;
}

void fragment() {
	float edge = smoothstep(.67,.97,UV.x);
	float frost = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	float close = 1.-smoothstep(3.,7.,length(VERTEX));
	float phase = TIME*2.9+dot(center,vec3(3.21,1.67,.85));
	float facet = .5+.5*cos(phase+2.17*UV.y);
	float shine = smoothstep(.88,.995,facet)*close;
	vec3 blue = mix(vec3(.019,.186,.344),COLOR.rgb*.49,.42);
	vec3 tint = mix(blue,vec3(.672,.896,.994),.31*UV.y+.29*frost+.29*edge);
	ALBEDO = tint;
	EMISSION = tint*.136+vec3(.64,.92,1.)*shine*(.13+.48*edge);
	ROUGHNESS = .18+.21*edge;
	SPECULAR = .54;
}
