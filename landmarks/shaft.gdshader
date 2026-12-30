shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, blend_add, fog_disabled, shadows_disabled;
uniform sampler2D opaque_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 climate = vec3(.0,.22,1.);
instance uniform vec4 emitter = vec4(1.,.51,.19,.0);
varying vec3 local_point;
varying flat vec3 eye;
varying flat float radius;

void vertex() {
	local_point = VERTEX;
	eye = (inverse(MODELVIEW_MATRIX)*vec4(.0,.0,.0,1.)).xyz;
	radius = length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	// Видимая задняя грань ограничивает путь луча сверху. Рельеф, вагон
	// или строение могут обрезать его ещё раньше.
	float z = textureLod(opaque_depth,SCREEN_UV,.0).r;
	vec4 cut = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float end = min(1.,cut.z/(cut.w*VERTEX.z));
	vec3 ray = local_point-eye;
	float start = .0;
	if (abs(ray.z)>.00001) {
		start = max(.0,((ray.z>.0?.0:1.)-eye.z)/ray.z);
	}
	// Сечение конуса имеет радиус .077 у стекла и 1 у дальней границы.
	// Если глаз снаружи, находим ближайшую точку входа в это сечение.
	vec3 p = eye+ray*start;
	float r = .077+.923*p.z;
	float c = dot(p.xy,p.xy)-r*r;
	if (c>.0) {
		float slope = .923*ray.z;
		float b = dot(p.xy,ray.xy)-r*slope;
		float a = dot(ray.xy,ray.xy)-slope*slope;
		start += c/max(.000001,sqrt(max(.0,b*b-a*c))-b);
	}
	float interval = max(.0,end-start);
	float scatter = .0;
	for (int i=0;i<4;i++) {
		vec3 sample_p = eye+ray*(start+interval*(.125+.25*float(i)));
		float height = clamp(sample_p.z,.0,1.);
		float width = .077+.923*height;
		float falloff = max(.0,1.-dot(sample_p.xy,sample_p.xy)/(width*width));
		scatter += falloff*falloff*(1.-smoothstep(.63,1.,height))/(.152+height*height*3.23);
	}
	float air = .082+.284*climate.z*(.44+.56*climate.y);
	float path = interval*length(VERTEX)/max(radius,.23);
	float flux = max(emitter.a,climate.x);
	float distance_fade = 1.-smoothstep(42.,66.,length(VERTEX));
	float light = .81*(1.-exp(-.25*scatter*air*path))*flux*distance_fade;
	ALBEDO = emitter.rgb;
	ALPHA = light;
}
