shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Рельеф и буквы запечены в геометрию, варианты окраски делят одну сетку.
uniform vec4 enamel : source_color = vec4(0.83, 0.20, 0.13, 1.0);
uniform vec4 apron : source_color = vec4(0.35, 0.09, 0.08, 1.0);
uniform vec4 stripe : source_color = vec4(1.0, 0.92, 0.73, 1.0);
uniform float patina = 0.0;
// Экземпляры разделяют материал, но не состояние электрической сети.
// x — питание, y — сигнал связи, z — поворот скатов, w — скорость ротора.
instance uniform vec4 machinery : instance_index(0) = vec4(0.0);
// В витринном составе кузов качается отдельно от ходовых частей.
// Инверсия наклона удерживает контакт всех четырёх колёсных пар с рельсами.
instance uniform vec4 suspension : instance_index(1) = vec4(0.0);
varying vec3 lamps;

varying vec3 local;
varying float shade;
varying vec4 tint;
varying vec4 finish;
varying vec2 effects;
varying vec2 fibre;

float hash2(vec2 uv) {
	vec3 v = fract(uv.xyx * vec3(0.1031, 0.11369, 0.13787));
	v += dot(v, v.yzx + 19.19);
	return fract((v.x + v.y) * v.z);
}

float noise2(vec2 p) {
	vec2 u = floor(p);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash2(u), hash2(u + vec2(1.0, 0.0)), t.x),
		mix(hash2(u + vec2(0.0, 1.0)), hash2(u + vec2(1.0)), t.x), t.y);
}

mat2 turn(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex() {
	local = VERTEX;
	if (abs(UV2.y) > 4.0 && abs(machinery.z) > 0.000001) {
		mat2 spin = turn(machinery.z);
		vec2 center = vec2(0.483, UV2.y);
		VERTEX.yz = center + spin * (VERTEX.yz - center);
		NORMAL.yz = spin * NORMAL.yz;
	}
	if (abs(UV2.y) > 3.0 && dot(suspension.xyz,suspension.xyz) > .000000001) {
		vec3 anchor = VERTEX - vec3(0.,suspension.y,0.);
		vec3 n = NORMAL;
		mat2 pitch = turn(-suspension.x);
		mat2 roll = turn(-suspension.z);
		anchor.yz = pitch * anchor.yz;
		n.yz = pitch * n.yz;
		anchor.xy = roll * anchor.xy;
		n.xy = roll * n.xy;
		float support = abs(UV2.y) > 3.6 ? 1.0 : 1.0 - smoothstep(.333,.653,local.y);
		VERTEX = mix(VERTEX,anchor,support);
		NORMAL = normalize(mix(NORMAL,n,support));
	}
	if (abs(UV2.y) > 2.85 && abs(UV2.y) < 3.0 && suspension.w > .00001) {
		mat2 sweep = turn(-sign(UV2.y)*suspension.w);
		vec2 spindle = vec2(1.217*sign(UV2.y),2.175);
		VERTEX.xy = spindle + sweep*(VERTEX.xy-spindle);
		NORMAL.xy = sweep*NORMAL.xy;
	}
	if (abs(machinery.w) > 0.001 && machinery.x > 0.5) {
		// В заставке привод синхронизирован с колёсами, включая статичный режим.
		float phase = suspension.w > .99 ? machinery.z : TIME * machinery.w;
		if (abs(UV2.y) > 0.001) {
			// Двенадцать крыльчаток охлаждения вращаются одним пакетом.
			mat2 spin = turn(phase * sign(VERTEX.x) + UV2.y);
			vec2 center = vec2(1.676, UV2.y);
			VERTEX.yz = center + spin * (VERTEX.yz - center);
			NORMAL.yz = spin * NORMAL.yz;
		} else {
			// Отрицательная частота обозначает качающуюся стрелку.
			if (machinery.w < 0.0) phase = -2.14 + 0.19*sin(phase) + 0.028*sin(phase*(suspension.w > .99 ? 5.0 : 4.8));
			mat2 spin = turn(phase);
			VERTEX.xy = spin * VERTEX.xy;
			NORMAL.xy = spin * NORMAL.xy;
		}
	}

	shade = clamp(UV2.x, 0.0, 1.0);
	float tag = floor(COLOR.a * 8.0 + 0.5);
	tint = vec4(pow(COLOR.rgb, vec3(2.2)), 0.0);
	if (tag == 1.0) { tint = vec4(enamel.rgb, 1.0); }
	if (tag == 2.0) { tint = vec4(apron.rgb, 1.0); }
	if (tag == 3.0) { tint = vec4(stripe.rgb, 1.0); }
	effects = vec2(float(tag == 5.0), float(tag == 6.0));
	lamps = vec3(float(tag == 4.0 && COLOR.r > 0.9 && COLOR.g > 0.37), float(tag == 7.0), float(tag == 8.0));
	if (tag == 7.0) {
		float active_lens = COLOR.g > 0.54 ? machinery.y : machinery.x;
		tint.rgb = mix(tint.rgb, vec3(0.041, 0.86, 0.38), active_lens);
	}
	finish = vec4(max(UV.x,0.), abs(UV.y), float(tag == 4.0), float(UV.y < 0.0));
	vec3 facing = abs(NORMAL);
	fibre = facing.y > 0.65 ? local.xz : (facing.z > 0.65 ? local.yx : local.yz);
	if (UV.x < -0.02) {
		fibre = facing.x > 0.65 ? local.zy : local.xy;
	} else if (UV.x < -0.005) {
		fibre = facing.y > 0.65 ? local.zx : local.yx;
	}
}

void fragment() {
	vec3 rgb = tint.rgb;
	float rough = finish.y;
	vec2 at = vec2(local.z + local.x * 0.73, local.y + local.x * 0.19);
	float px = max(length(dFdx(fibre)), length(dFdy(fibre)));
	float close = 1.0 - smoothstep(.002,.012,px);
	if (tint.a > 0.5) {
		// Вытянутые следы талой воды и мелкие сколы старого покрытия.
		float streak = noise2(at * vec2(35.0, 2.6) + vec2(patina));
		float dust = noise2(at * vec2(4.0, 7.0) - vec2(patina * 2.0));
		float chip = smoothstep(0.82, 0.88, 0.46 * streak + 0.54 * dust);
		float edge = 1.0 - smoothstep(0.85, 1.62, local.y);
		rgb *= 1.05 - 0.084 * streak - 0.057 * dust - 0.246 * edge;
		rgb = mix(rgb, vec3(0.16, 0.11, 0.072), chip * (0.38 + 0.41 * edge));
		float salt = smoothstep(.77, .97, noise2(at*vec2(212.,164.) + patina));
		rgb += close*salt*vec3(.056,.05,.029)*(.21+edge);
		rough += 0.12 * streak;
	}
	if (effects.x > 0.5) {
		// Внутренние кольца, медленные изгибы волокон и тонкие тёмные прожилки.
		float bow = noise2(fibre*vec2(5.96,2.38));
		float ring = fibre.x*76. + bow*1.912;
		float g = noise2(vec2(ring*.77, fibre.y*5.2));
		float edge = noise2(vec2(ring*2.7+g*1.9, fibre.y*11.3));
		float vein = smoothstep(.618,.945,sin(ring*3.48 + 4.17*g));
		rgb *= .817+.143*bow+.179*g + close*((edge-.5)*.177-.102*vein);
		rgb = mix(rgb,vec3(.076,.026,.008),close*smoothstep(.705,.884,bow*.7+edge*.3)*.51);
		rough += .083*g - .08*bow + .029*close*vein;
	}
	if (effects.y > 0.5) {
		float pull = noise2(fibre*vec2(18.,13.));
		float nap = hash2(floor(fibre*588.));
		float loose = smoothstep(.643,.938, pull*.64+nap*.36);
		float worn = .045+.191*loose;
		if (rough > .84) {
			// Мелкий ромбовый рисунок на плотной ткани спинок.
			vec2 twill = vec2(fibre.x + fibre.y,fibre.y-fibre.x);
			vec2 pattern = abs(fract(twill*27.)-.5);
			float line = 1.-smoothstep(.012,.067,min(pattern.x,pattern.y));
			rgb *= 1.+.179*line*close;
			worn += .078*smoothstep(.427,.89,pull)*close;
		}
		rgb *= .882+.162*pull+.182*close*(nap-.25);
		rgb = mix(rgb, vec3(.54,.371,.21),worn*close*(rough<.6?.569:.258));
		rough = clamp(rough+(.5-nap)*.13*close,.19,1.);
	}
	if (finish.x>.411) {
		// Следы проката на стали, лёгкая матовость полированной латуни.
		float scuff = noise2(fibre*vec2(121.,11.));
		float pitting = hash2(floor(fibre*391.));
		rgb *= 1.0 + ((scuff-.51)*.182+(pitting-.47)*.097)*close;
		rough += (scuff*.116-.042)*close;
	}
	float contact = (1.0 - 0.78 * shade) * (1.0 - 0.26 * shade);
	rgb *= mix(contact, 1.0, finish.z);
	ALBEDO = rgb;
	METALLIC = finish.x;
	ROUGHNESS = rough;
	float power = machinery.x;
	float hot = finish.w * (0.052 + 0.168 * (0.5 + 0.5 * cos(local.z * 2.257)));
	vec3 sky_face = vec3(0.053, 0.072, 0.107) * finish.w;
	vec3 cabin = mix(sky_face, vec3(1.0, 0.76, 0.51) * hot, power);
	float glowing = finish.z * mix(1.0, power, lamps.x);
	float lens = lamps.y * (0.88 + 1.22 * mix(0.6 + 0.4 * sin(TIME * 4.8), 0.8, machinery.y));
	vec3 pane = vec3(0.96, 0.49, 0.15) * (1.43 - 0.31 * abs(local.y - 2.66));
	EMISSION = rgb * (cabin + glowing * 2.19 + lens) + pane * lamps.z * power;
}
