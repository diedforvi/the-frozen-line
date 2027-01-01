shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 anchor_world = vec3(0.0);
uniform vec2 drift = vec2(0.0);
uniform float field_time = 0.0;
uniform float snowfall : hint_range(0.0,1.0) = 0.6;
uniform float exposure : hint_range(0.0,1.0) = 1.0;
uniform float gust : hint_range(0.0,1.0) = 0.0;
uniform vec2 wind = vec2(0.2,0.0);
uniform float daylight : hint_range(0.0,1.0) = 1.0;
uniform float ground_y = 0.0;
varying float flake_alpha;
varying float seed_value;

void vertex() {
	vec3 key = INSTANCE_CUSTOM.xyz;
	float rank = INSTANCE_CUSTOM.w;
	float phase = key.x*6.2831853;
	float tier = floor(key.z*3.0);
	// Integral multiples of a common period make the 768s vertical phase seam exact.
	float fall_speed = (66.0 + tier*17.0) * (12.0/768.0);
	vec3 span = vec3(24.0,12.0,24.0);
	vec3 adv = vec3(drift.x, -field_time*fall_speed, drift.y);
	// Periodic sway with integral cycle counts over the same phase.
	adv.x += 0.16 * sin(field_time * (6.2831853*71.0/768.0)+phase);
	adv.z += 0.10 * cos(field_time * (6.2831853*47.0/768.0)+phase);
	vec3 center = mod(key*span + adv - anchor_world + span*0.5,span)-span*0.5;
	float streak = step(0.655,rank);
	if (streak > 0.5) {
		center.y = ground_y-anchor_world.y + 0.11+0.38*key.y*key.y + 0.035*sin(field_time*(6.2831853*71.0/768.0)+phase);
	}
	float near_fade = smoothstep(1.6,3.8,length(center));
	float skirt = 1.0-smoothstep(0.78,1.0,max(abs(center.x)/12.0,abs(center.z)/12.0));
	float top_bottom = 1.0-smoothstep(4.4,6.0,abs(center.y));
	float ground = smoothstep(0.02,0.50,anchor_world.y+center.y-ground_y);
	float density = smoothstep(rank-0.045,rank+0.045,snowfall);
	float size = mix(0.013,0.048,key.y);
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 wind3 = vec3(wind.x,0.0,wind.y);
	float lean = dot(wind3,right) * (0.25 + gust*0.75);
	vec2 quad = VERTEX.xy;
	VERTEX = center + right*((quad.x*0.80 + quad.y*lean)*size) + up*(quad.y*size*(1.15+gust*0.5));
	if (streak > 0.5) {
		float broad = mix(0.19,0.57,key.y);
		VERTEX = center + right*(quad.x*broad) + up*((quad.y*0.095+quad.x*lean*0.12)*broad);
	}
	flake_alpha = near_fade*skirt*top_bottom*ground*density*exposure * mix(1.0,0.37+0.30*gust,streak);
	seed_value = key.y;
}
void fragment() {
	vec2 d = abs(UV*2.0-1.0);
	float profile = 1.0-smoothstep(0.24,1.0,d.x*0.72+d.y*0.75);
	ALBEDO = mix(vec3(0.14,0.22,0.31),vec3(0.78,0.87,0.92),daylight) * mix(0.86,1.0,seed_value);
	ALPHA = profile*flake_alpha*0.78;
}
