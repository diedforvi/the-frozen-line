shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, shadows_disabled;
varying vec2 footprint;
void vertex() { footprint=COLOR.rg*2.-1.; }
void fragment(){
	// Очень короткая полутень под колесом или стойкой остаётся в пасмурный день.
	float r=length(footprint);
	ALBEDO=vec3(.017,.024,.033);
	ALPHA=(1.-smoothstep(.13,1.,r))*COLOR.a;
}
