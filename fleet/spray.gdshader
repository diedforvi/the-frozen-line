shader_type spatial;
render_mode cull_disabled, unshaded;

instance uniform vec4 burst : instance_index(0) = vec4(0.0);
varying vec3 ice;

void vertex() {
	// Местная +Z выходит от режущей кромки, XY лежит в плоскости снега.
	float key = UV.x;
	float spread = UV.y;
	float column = burst.z;
	float intensity = burst.y;
	float age = burst.x - burst.w - UV2.x*.32;
	float life = .31+.35*UV2.y;
	float t = clamp(age,0.,life);
	float pulse = smoothstep(.0,.036,t)*(1.-smoothstep(life*.47,life,t));
	float phase = key*6.2831853;
	float a = phase+t*(8.+27.*spread);
	mat2 roll = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
	vec3 p = VERTEX;
	p.xy = roll*p.xy;
	p.zx = roll*p.zx;
	float width = mix(.72,.23,column);
	float height = mix(.18,.95,column);
	vec3 contact = vec3(width*(spread-.5)*1.62, height*(UV2.y-.5)*1.75, .21);
	vec3 velocity = vec3(cos(phase)*2.8, .83+sin(phase)*3.11, 1.08+1.764*spread);
	vec3 movement = contact + velocity*(.48+.52*intensity)*t;
	movement.y -= 4.905*t*t;
	// Сужение у снега не оставляет светлых осколков под вагоном.
	float world_y = MODEL_MATRIX[3].y + movement.y;
	pulse *= smoothstep(.0,.11,world_y);
	VERTEX = movement + p*(.49+.51*intensity)*pulse;
	vec3 rim = vec3(.71,.95,1.);
	ice = mix(vec3(.146,.463,.695),rim,COLOR.r);
	ice += .26*step(.89,sin(phase*7.+t*12.));
}

void fragment() {
	ALBEDO=ice;
}
