shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

uniform vec4 tint : source_color;
uniform int shape;
uniform float edge;
void fragment() {
	vec2 d=UV*2.-1.;
	float fade=1.;
	if (shape==0) {
		fade=pow(max(0.,1.-dot(d,d)),edge);
	} else if (shape==1) {
		fade=pow(max(0.,1.-abs(d.y)),edge);
	} else if (shape==2) {
		float stripe=sin(dot(UV,vec2(4.4,1.3)));
		fade=.22+smoothstep(.095,.12,stripe)*(1.-smoothstep(.12,.46,stripe))*.51;
	} else {
		fade=(1.-smoothstep(.87,1.,abs(d.x)))*(1.-smoothstep(.9,1.,abs(d.y)));
	}
	ALBEDO=tint.rgb;
	ALPHA=tint.a*fade;
}
