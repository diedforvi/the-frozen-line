shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_lambert, specular_disabled, shadows_disabled;
uniform sampler2D rime : filter_linear_mipmap,repeat_enable;
instance uniform float age = 0.;
varying vec3 speck;

void vertex() {
	// Лёгкая взвесь быстро тормозится в воздухе. Вершина получает начальную
	// скорость из INSTANCE_CUSTOM, основная сетка обновляется только при ударе.
	vec3 velocity = INSTANCE_CUSTOM.xyz;
	float t = clamp(age/INSTANCE_CUSTOM.w,0.,1.);
	float range = t*(1.48-.62*t)*INSTANCE_CUSTOM.w;
	vec3 shift = velocity*range-vec3(.0,t*t*.198,.0);
	vec3 anchor = (MODELVIEW_MATRIX*vec4(.0,.0,.0,1.)).xyz+(VIEW_MATRIX*vec4(shift,.0)).xyz;
	float diameter = length(MODEL_MATRIX[0].xyz)*(.32+1.238*t);
	MODELVIEW_MATRIX = mat4(vec4(diameter,.0,.0,.0),vec4(.0,diameter,.0,.0),
		vec4(.0,.0,diameter,.0),vec4(anchor,1.));
	speck = vec3(velocity.xy,t);
}

void fragment() {
	vec2 q = UV-.5;
	vec2 texture_point = q*.45+speck.xy*.369;
	vec2 grain = texture(rime,texture_point).ba;
	float distance = length(q)+.29*(grain.y-.5);
	float fringe = 1.-smoothstep(.12,.49,distance);
	float veil = .246+.39*grain.y+.51*grain.x;
	float crystals = smoothstep(.69,.8,grain.x);
	float life = smoothstep(.0,.053,speck.z)*(1.-smoothstep(.083,1.,speck.z));
	ALBEDO = vec3(.79,.876,.946);
	NORMAL = (VIEW_MATRIX*vec4(.0,1.,.0,.0)).xyz;
	ALPHA = (.367*veil+.71*crystals)*fringe*life*smoothstep(.19,.62,length(VERTEX));
}
