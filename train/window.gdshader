shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
instance uniform vec4 machinery : instance_index(0) = vec4(0.0);
uniform sampler2D hoarfrost : filter_linear_mipmap, repeat_disable;
varying vec3 p;
varying vec4 channel;
void vertex() {
	p = VERTEX;
	channel = COLOR;
}
void fragment() {
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	vec3 sky = vec3(0.39, 0.67, 0.88);
	vec3 blue = vec3(0.045, 0.19, 0.25);
	float bar = smoothstep(0.54, 0.68, cos(p.y * 10.0 - p.z * 6.0));
	float frost = clamp(dot(texture(hoarfrost, UV), channel),0.,1.) * (1.-.216*machinery.x);
	vec3 crystal = mix(vec3(.79,.918,1.),vec3(.99,.877,.691),machinery.x*.35);
	ALBEDO = mix(mix(blue, sky, edge + bar * 0.055),crystal,frost);
	METALLIC = 0.37 * (1.-frost);
	ROUGHNESS = 0.11 + .52*frost;
	float glow = machinery.x * (FRONT_FACING ? 1.0 : 0.048);
	float envelope = clamp((p.y - 1.9) * 0.75, 0.42, 0.98);
	EMISSION = vec3(1.85, 0.851, 0.259) * glow * envelope + crystal*frost*.284;
	ALPHA = mix(0.32 + edge * 0.37 + glow * 0.125,.926,frost);
}
