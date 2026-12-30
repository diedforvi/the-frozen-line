shader_type spatial;
render_mode cull_back, specular_disabled, diffuse_lambert;

uniform sampler2D geological: filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 horizons;

void vertex() {
	horizons=COLOR;
}

void fragment() {
	vec4 stone = texture(geological,UV);
	// Локальный наклон породы учитывает все складки исходного рельефа.
	vec2 slope = stone.rg*2.0-1.0;
	vec3 face = normalize(vec3(slope.x,max(0.0,1.0-abs(slope.x)-abs(slope.y)),slope.y));
	NORMAL = normalize(mat3(VIEW_MATRIX)*face);
	float snow = stone.b;
	float ambient = stone.a;
	vec3 granite = mix(vec3(.054,.057,.063),vec3(.22,.193,.162),ambient);
	vec3 firn = vec3(.816,.884,.953);
	ALBEDO = mix(granite,firn,snow)*mix(.48,1.,ambient);
	ROUGHNESS = .92;
	AO = ambient;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		// В четырёх проходах при запекании измеряется высота гор на пути
		// солнца. Одна и та же седловина отбрасывает тень на склон по часам.
		vec3 ray = mat3(INV_VIEW_MATRIX)*LIGHT;
		float bearing = clamp(atan(ray.x,-ray.z)*1.535+1.5,.0,2.999);
		int step_id = int(bearing);
		float limit=mix(horizons[step_id],horizons[step_id+1],fract(bearing))*1.570796;
		float above = asin(clamp(ray.y,0.,1.));
		float lit=smoothstep(limit-.107,limit+.094,above);
		DIFFUSE_LIGHT += LIGHT_COLOR * (clamp(dot(NORMAL,LIGHT),0.,1.) * lit * ATTENUATION * .392);
	}
}

