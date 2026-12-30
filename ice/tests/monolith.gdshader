shader_type spatial;
render_mode unshaded, cull_back;

// Студийная подсветка для прозрачных миниатюр. В красном канале вершин
// записана доля видимого неба и незакрытых направлений над поверхностью.
uniform vec3 eye;
uniform vec3 key;
uniform vec3 fill;
uniform float height;
uniform float hue;
varying vec3 location;
varying vec3 slope;

void vertex() {
	location = VERTEX;
	slope = NORMAL;
}

vec2 cell(vec2 q) {
	vec3 a = fract(vec3(q, q.y) * vec3(0.1033, 0.0972, 0.1018));
	a += dot(a, a.yzx + 31.32);
	return fract((a.xx+a.zy)*a.yz);
}

float grain(vec2 q) {
	vec2 a = floor(q);
	vec2 t = smoothstep(vec2(0.), vec2(1.), fract(q));
	return mix(mix(cell(a).x, cell(a+vec2(1.,0.)).x, t.x),
		mix(cell(a+vec2(0.,1.)).x, cell(a+1.).x, t.x), t.y);
}

float crack(vec2 uv) {
	vec2 origin = floor(uv);
	vec2 offset = fract(uv);
	float a = 6.;
	float b = 6.;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 step_xy = vec2(float(x),float(y));
			vec2 d = step_xy + 0.12 + 0.76*cell(origin+step_xy)-offset;
			float r = dot(d,d);
			b = min(b,max(r,a));
			a = min(a,r);
		}
	}
	return 1. - smoothstep(.004,.03,b-a);
}

void fragment() {
	vec3 p = location;
	vec3 smooth_n = normalize(slope);
	vec3 facets = normalize(cross(dFdx(p),dFdy(p)));
	vec3 n = normalize(smooth_n + .37*facets*sign(dot(facets,smooth_n)));
	vec2 uv = vec2(p.z - p.x*.84,p.y + p.x*.17) + vec2(37.2,81.7);
	vec2 side = vec2(p.z*.64+p.x,p.y-.15*p.z);
	float drift = grain(uv*.82);
	float air = grain(side*vec2(5.,1.4));
	float scuff = grain(side*4.4);
	float vein = crack(uv*.64 + .09*vec2(drift,scuff));
	vein *= smoothstep(.34,.72,grain(side*.76));
	float streak = smoothstep(.17,.91,.47*air+.23*scuff+.3*drift);
	float t = clamp(p.y/height,0.,1.);
	float light = max(0.,dot(n,key));
	float reflection = max(0.,dot(n,fill));
	float sky = clamp(.5+.5*n.y,0.,1.);
	float ao = COLOR.r;
	float rim = pow(1.-clamp(dot(n,eye),0.,1.),2.3);
	vec3 deep = vec3(.08,.27,.54);
	vec3 mid = mix(vec3(.12,.62,.94),vec3(.16,.76,.89),hue);
	vec3 clear = mix(vec3(.51,.91,1.),vec3(.55,1.,.98),hue);
	float lum = .19 + .38*t + .46*light + .21*reflection + .23*(streak-.5) + .18*(sky-.5);
	vec3 col = mix(deep,mid,smoothstep(.04,.77,lum));
	col = mix(col,clear,smoothstep(.52,1.14,lum));
	float layer = sin(p.y*6.4+.84*drift+.28*air+.23*p.z);
	col = mix(col,clear,.085*smoothstep(.85,1.,layer));
	col += vec3(.27,.29,.26)*vein;
	col += .10*pow(air,3.);
	float snow = smoothstep(.40,.85,n.y+.29*drift+.16*streak-.16)*smoothstep(.26,.65,t);
	snow = max(snow,smoothstep(.787,.905,t+.126*streak-.052));
	vec3 cap = mix(vec3(.57,.78,.96),vec3(.98,1.,1.),.18+.63*light+.21*sky);
	col = mix(col,cap,snow);
	col *= mix(vec3(.18,.32,.5),vec3(1.),ao);
	float gloss = max(0.,dot(n,normalize(key+eye)));
	float fleck = max(0.,dot(n,normalize(fill+eye)));
	float sparkle = .27*pow(gloss,16.)+.62*pow(gloss,87.)+.31*pow(fleck,37.);
	col += (1.-.83*snow)*sparkle*ao;
	col = mix(col,clear,.46*rim*ao);
	col = mix(col,deep*.67,.28*smoothstep(.48,.97,rim));
	col *= mix(vec3(.59,.71,.83),vec3(1.),smoothstep(.01,.17,t));
	ALBEDO = pow(clamp(col,vec3(0.),vec3(1.)),vec3(2.2));
}
