shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix, fog_disabled;

// Дополнительный проход ровно по исходным треугольникам. Вершины не
// выдвигаются к камере. Проверку глубины выполняет обычный буфер сцены.
uniform vec3 contact;
uniform vec4 companion;
uniform int zone;
uniform bool aimed;
uniform vec3 extent_min;
uniform vec3 extent_max;
uniform vec4 cut_plane;
// Шесть отрезков траектории капсулы в сечении XY, ось прохода по Z,
// радиус и половина длины прямой части капсулы.
uniform vec4 path[6];
uniform vec3 capsule;
uniform vec4 touch;

varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

float ramp(vec3 p) {
	vec3 d = max(extent_min-p,p-extent_max);
	return max(max(d.x,d.y),max(d.z,dot(cut_plane.xyz,p)-cut_plane.w));
}

// Расстояние до точек, которые описывает ось капсулы на всём пути.
// Сечение каждого отрезка — параллелограмм с вертикальными торцами.
float doorway(vec3 p, bool primary) {
	float best = 100.;
	for (int i=0; i<6; i++) {
		vec4 segment = path[i];
		vec2 step_xy = segment.zw-segment.xy;
		vec2 q = p.xy-segment.xy;
		float t = clamp(q.x/step_xy.x,0.,1.);
		float side = q.y-t*step_xy.y;
		q.y -= clamp(side,-capsule.z,capsule.z);
		t = clamp(dot(q,step_xy)/dot(step_xy,step_xy),0.,1.);
		q -= t*step_xy;
		best = min(best,dot(q,q));
	}
	float z = p.z-capsule.x;
	// У боковины игрок может встретить выступ плечом или в прыжке.
	// Берём полосу и высоту его капсулы в момент столкновения.
	if (primary && touch.w>.5) {
		vec2 shoulder = p.xy-touch.xy;
		shoulder.y -= clamp(shoulder.y,-capsule.z,capsule.z);
		best = min(best,dot(shoulder,shoulder));
		z = p.z-touch.z;
	}
	return sqrt(best+z*z)-capsule.y;
}

void fragment() {
	vec3 p = local_point;
	float r = length(p-contact);
	float other = length(p-companion.xyz)+(1.-companion.w)*4.;
	float focus = min(r,other*1.35);
	float distance_m = length(VERTEX);
	float size = clamp(distance_m*.252,.114,.64);
	bool roof = zone==3;
	if (roof) { size = .94; }
	if (focus>size) { discard; }
	float gate = roof ? 0. : (zone==1 ? ramp(p) : doorway(p,r<=other));
	float fade = (1.-smoothstep(.48,1.,focus/size))*(1.-smoothstep(4.5,6.65,distance_m));
	fade *= r<=other ? 1. : .49;
	if (fade<.001 || gate>.43) { discard; }

	// Угол взгляда и кривизна самого льда. На просвет могут быть видны
	// колёса или поручни, их силуэт не участвует в расчёте кромки.
	float grazing = 1.-smoothstep(.03,.44,abs(dot(VIEW,NORMAL)));
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	float bend = (dot(dx,dFdx(NORMAL))+dot(dy,dFdy(NORMAL)))/max(.0000001,dot(dx,dx)+dot(dy,dy));
	float crest = smoothstep(4.,15.,bend);
	float rim = max(.93*grazing,crest);
	float width = max(.0018,fwidth(gate));
	float line = 1.-smoothstep(.97,2.52,abs(gate)/width);
	float border = 1.-smoothstep(2.1,4.7,abs(gate)/width);
	float core = 1.-smoothstep(.0,.044,gate);
	float pulse = .5+.5*cos(TIME*3.25+dot(p,vec3(3.2,1.3,5.1)));
	vec3 edge = aimed ? vec3(.32,1.,.72) : vec3(1.,.54,.12);
	vec3 ocean = vec3(.016,.257,.368);
	if (roof) {
		// Бирюзовый отблеск проходит по настоящей крыше волной.
		// Не продолжаем контур за геометрией и не ставим указатель.
		float light = pow(pulse,10.);
		ALBEDO = mix(vec3(.004,.185,.347),vec3(.32,.93,1.),max(rim,light));
		ALPHA = fade*(.139+rim*(.355+.37*pulse)+.268*light*(1.-rim));
	} else {
		float mask = 1.-smoothstep(.036,.14,gate);
		float thread = (1.-smoothstep(.12,.43,gate))*crest;
		float outer_face = 0.;
		if (zone==1) {
			// Тонкий зубец различим вплоть до его перехода в стенку.
			float narrow = 1.-smoothstep(.045,.127,abs(p.y-contact.y));
			thread = max(thread,narrow*(1.-smoothstep(.18,.415,gate))*smoothstep(2.,7.,bend));
			// Если носок погружён в лёд, у видимой точки на ближней
			// грани остаётся блик. Линию пересечения не сдвигаем.
			outer_face = (1.-smoothstep(.025,.20,r))*smoothstep(.036,.105,gate);
			thread = max(thread,(1.-smoothstep(.02,.085,r))*outer_face);
		}
		float shine = max(rim*(1.-outer_face*.68),line);
		float brush = .5+.5*cos(dot(p,vec3(33.,46.,-38.))-TIME*1.5);
		vec3 blue = mix(ocean,vec3(.21,.90,1.),.29*brush+.13*pulse);
		// Едва заметная штриховка различима и на больших плоских гранях
		// без силуэта. Шаг и наклон фиксированы относительно вагона.
		float stripe = dot(p,vec3(6.,10.,-9.));
		float spacing = clamp(fwidth(stripe),.012,.12);
		float hatch = 1.-smoothstep(spacing*.4,spacing*1.44,abs(fract(stripe)-.5));
		blue = mix(blue,edge,.60*core*hatch);
		vec3 body = mix(blue,vec3(.004,.033,.06),max(border,.82*outer_face));
		ALBEDO = mix(body,edge*(.92+.19*pulse),max(shine,thread));
		float fill = max((.55+.24*hatch)*core+.056*brush,max(.79*border,shine));
		ALPHA = fade*max(max(mask*fill,thread),.82*outer_face);
	}
}
