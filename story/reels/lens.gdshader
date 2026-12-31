shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;

// Круг рассеяния в зависимости от расстояния до плоскости фокуса.
// Весь кадр берётся из этого SubViewport. Прозрачные стёкла и бумажные
// надписи проходят позже и на читаемых поверхностях остаются резкими.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D distance_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float focus=1.;
uniform float aperture=.8;
uniform float softness=2.65;
void vertex() {
	POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment() {
	vec2 uv=SCREEN_UV;
	float depth=textureLod(distance_map,uv,0.).x;
	vec4 ndc=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,depth,1.);
	float defocus=abs(1.+focus*ndc.w/min(ndc.z,-.00001));
	float level=smoothstep(.031,aperture,defocus)*softness;
	float border=smoothstep(.11,.54,dot(uv-.5,uv-.5));
	vec3 sample_color=textureLod(screen,uv,level).rgb;
	ALBEDO=sample_color*(1.-.39*border);
	ALPHA=1.;
}
