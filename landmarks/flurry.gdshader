shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, skip_vertex_transform;
uniform vec3 climate = vec3(.0,.22,1.);
instance uniform vec4 emitter = vec4(1.,.51,.19,.0);
varying float intensity;

void vertex() {
	// Снежинки движутся по ветру в мировых координатах. Движущийся
	// прожектор освещает новые частицы, когда входит в следующий объём.
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 u = MODEL_MATRIX[0].xyz/scale.x;
	vec3 v = MODEL_MATRIX[1].xyz/scale.y;
	vec3 w = MODEL_MATRIX[2].xyz/scale.z;
	float angle = COLOR.y*6.2831853;
	float drift = sin(1.81*TIME+angle);
	vec3 speed = vec3(.296+.47*COLOR.y,-.92-1.42*COLOR.x,.043-.089*COLOR.z);
	vec3 movement = TIME*speed-MODEL_MATRIX[3].xyz;
	movement += vec3(.32*drift,.0,.129*cos(TIME+angle))*climate.y;
	vec3 shift = vec3(dot(movement,u),dot(movement,v),dot(movement,w))/scale;
	float extent = COLOR.z>.751?.342:1.;
	vec3 local = fract(VERTEX+shift*vec3(.5/extent,.5/extent,1.));
	local.xy = (local.xy*2.-1.)*extent;
	float width = .077+.923*local.z;
	float radial = length(local.xy)/max(width,.01);
	float visible = (1.-smoothstep(.29,1.,radial))*smoothstep(.0,.04,local.z)*(1.-smoothstep(.81,1.,local.z));
	visible *= (1.-smoothstep(.71,1.,length(local.xy)/extent))*(1.56-.79*local.z);
	vec3 view = (MODELVIEW_MATRIX*vec4(local,1.)).xyz;
	float distance_fade = smoothstep(.34,1.67,-view.z)*(1.-smoothstep(22.,44.,-view.z));
	float sparkle = .55+.43*sin(TIME*(2.43+COLOR.y)+angle);
	float flux = max(emitter.a,climate.x);
	intensity = visible*distance_fade*flux*(.43+.75*climate.y)*climate.z*(1.+sparkle);
	vec2 offset = UV-.5;
	float diameter = (.016+.027*COLOR.z)*(.8+.34*sparkle);
	vec2 projected = (VIEW_MATRIX*vec4(speed,.0)).xy;
	// На близком расстоянии виден короткий след падающей частицы.
	VERTEX = view+vec3((offset-projected*offset.y*.49)*diameter,.0);
}

void fragment() {
	float d = length(UV-.5);
	ALBEDO = mix(emitter.rgb,vec3(1.,.965,.873),.36);
	ALPHA = intensity*(1.-smoothstep(.072,.48,d));
}
