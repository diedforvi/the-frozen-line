shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float haze : hint_range(0.0,1.0) = 0.4;
uniform float snowfall : hint_range(0.0,1.0) = 0.4;
uniform float exposure : hint_range(0.0,1.0) = 1.0;
uniform float daylight : hint_range(0.0,1.0) = 1.0;
uniform float gust : hint_range(0.0,1.0) = 0.0;
uniform float phase = 0.0;
varying vec2 arc;
varying float elevation;
void vertex() { arc = normalize(VERTEX.xz); elevation = VERTEX.y/150.0; }
void fragment() {
	vec2 a = normalize(arc);
	float edge = smoothstep(-0.15,-0.07,elevation)*(1.0-smoothstep(0.96,1.12,elevation));
	float horizon = 1.0-smoothstep(0.018,0.26,abs(elevation));
	float cloud_deck = smoothstep(-0.04,0.22,elevation)*(1.0-smoothstep(0.66,1.02,elevation));
	float w = sin(dot(a,vec2(4.1,2.4))+phase+4.0*elevation);
	float t = cos(dot(a,vec2(-2.2,6.0))-phase+13.0*elevation);
	float bank = clamp(0.73+0.15*w+0.12*t,0.0,1.0);
	float mist = smoothstep(0.70,0.96,haze)*(1.0-smoothstep(0.12,0.35,snowfall));
	float front = smoothstep(0.14,0.91,snowfall);
	// A snow front darkens the sky, while ice mist slightly whitens the far horizon.
	// This shell begins 150m from the anchor; no screen-space fog or close opacity.
	vec3 near_horizon = mix(vec3(0.55,0.66,0.73),vec3(0.79,0.84,0.83),mist);
	vec3 storm_tint = mix(vec3(0.37,0.48,0.58),vec3(0.105,0.17,0.24),cloud_deck);
	vec3 day_tint = mix(near_horizon,storm_tint,front*(0.62+0.38*bank));
	ALBEDO = mix(day_tint*vec3(0.11,0.16,0.22),day_tint,daylight);
	float veil_a = horizon*haze*(0.68+0.30*mist);
	float deck_a = cloud_deck*front*(0.39+0.25*gust)*(0.55+0.45*bank);
	ALPHA = clamp((veil_a + (1.0-veil_a)*deck_a)*edge*exposure,0.0,0.95);
}
