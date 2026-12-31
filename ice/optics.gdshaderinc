// Красный и зелёный каналы pressure хранят светлую и тёмную грани трещины,
// синий — пузырьки воздуха, альфа — ориентацию мелких граней скола.
// В rime упакованы уклон поверхности, иней и неоднородность толщи.
uniform sampler2D opaque_scene : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D pressure : filter_linear_mipmap, repeat_enable;
uniform sampler2D rime : filter_linear_mipmap, repeat_enable;
uniform vec3 ice_tint : source_color = vec3(0.13,0.70,0.88);
uniform float cloudiness : hint_range(0,1) = 0.4;
uniform float micro_air : hint_range(0,1) = 0.3;
uniform int kind = 0;
varying vec3 drift;
varying vec3 local_point;
varying vec3 local_normal;

void vertex() {
	local_point = VERTEX;
	local_normal = NORMAL;
	drift = mod(-MODEL_MATRIX[3].z*vec3(.11931,.19673,.08721),17.);
}

// Слои прикреплены к объёму. При появлении нового среза проекция проходит
// через его свод и стенки непрерывно, в том числе по обе стороны стыка блоков.
vec4 triplanar(sampler2D source, vec3 q, vec3 w) {
	return texture(source,q.zy)*w.x + texture(source,q.xz)*w.y + texture(source,q.xy)*w.z;
}

vec2 skin(vec3 q,vec3 w,out vec3 bump) {
	vec4 a = texture(rime,q.zy);
	vec4 b = texture(rime,q.xz);
	vec4 c = texture(rime,q.xy);
	vec2 x = a.rg-.502;
	vec2 y = b.rg-.502;
	vec2 z = c.rg-.502;
	bump = vec3(w.y*y.x+w.z*z.x,w.x*x.y+w.z*z.y,w.x*x.x+w.y*y.y);
	return a.ba*w.x+b.ba*w.y+c.ba*w.z;
}

float needle(vec2 p) {
	vec2 cell = floor(p);
	vec3 val = fract(vec3(cell.xyx)*vec3(.1031,.1030,.0973));
	val += dot(val,val.yzx+33.33);
	vec2 seed = fract((val.xx+val.yz)*val.zy);
	vec2 axis = normalize(seed.yx-vec2(.51,.46));
	vec2 point = fract(p)-.21-.58*seed;
	float t = clamp(dot(point,axis),-.19,.19);
	float d = length(point-t*axis)+.037*abs(t);
	return (1.-smoothstep(.003,.018,d))*step(.59,seed.x);
}

void fragment() {
	vec3 p = local_point;
	vec3 n = normalize(local_normal);
	vec3 view = (INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz;
	float distance_m = max(length(VERTEX),.38);
	float near = 1.-smoothstep(5.,22.,distance_m);
	float fine = 1.-smoothstep(2.4,8.3,distance_m);
	vec3 w = n*n;
	w *= w;
	w /= w.x+w.y+w.z;
	vec3 q = p+drift;
	vec3 slope;
	vec2 veil = skin(q*.219,w,slope);
	vec3 small_slope;
	vec2 rind = skin(q*.842+vec3(.34,.17,.89),w,small_slope);

	// Глубина от обводов вагона до поверхности. У самостоятельной глыбы
	// под коркой нет полости под вагон.
	float thickness = max(max(abs(p.x)-1.52,p.y-4.03),abs(p.z)-9.365);
	thickness = monolith ? 1.99+1.94*veil.y : max(.046,thickness);
	float incidence = clamp(dot(view,n),0.,1.);
	float fresnel = pow(1.-incidence,3.8);
	vec3 ray = refract(-view,n,.758);
	float travel = thickness*(1.3-.3*incidence);
	vec3 facet = vec3(0.);
	vec4 seam = vec4(.0,.0,.502,.5);
	vec4 inner = seam;
	vec4 shock = seam;
	vec2 crystal = vec2(.40,.50);
	if (distance_m<22.) {
		// Два горизонта воздушных полостей. Преломлённый луч встречает
		// их на разной глубине, поэтому они сдвигаются относительно корки.
		vec3 upper = q+ray*min(.037,.21*thickness);
		upper.y += .157*p.z+.092*p.x+.193;
		upper.z -= .502;
		vec3 lower = q+ray*min(.191,.67*thickness);
		seam = triplanar(pressure,upper*.211,w);
		inner = triplanar(pressure,lower*vec3(-.457,.473,-.457)+.17,w);
		facet = vec3(inner.a-.50,seam.a-.50,inner.a+seam.a-1.);
		if (UV.x>.0) {
			shock = triplanar(pressure,q*1.371+.719,w);
		}
		if (distance_m<8.3) {
			crystal = triplanar(rime,q*4.363,w).ba;
		}
	}
	float grain = .43*rind.x+.31*veil.x+.26*crystal.x;
	float cloud = .58*veil.y+.23*rind.y+.19*veil.x;
	float dense = smoothstep(.44,.734,cloud+.21*(grain-.4));
	float air = ((seam.b-.502)*1.13+(inner.b-.502)*.91)*micro_air*fine;
	float frost_line = (seam.r*.86+.58*inner.r+shock.r*UV.x)*near;
	float cavity = (seam.g*.95+.65*inner.g+shock.g*UV.x)*near;
	float speck = max(0.,air);
	float dark = clamp(cavity*.97-min(.0,air),0.,.87);
	float broken = smoothstep(.033,.773,UV.x+.57*(grain-.42)*min(1.,UV.x*5.));
	float inside = smoothstep(.12,.86,UV.y);
	float lip = 3.75*broken*(1.-broken);
	float powder = .46*rind.x+.22*crystal.x+.23*crystal.y+.09*shock.a;
	float crush = clamp(lip*(.13+.59*smoothstep(.39,.55,powder))
		+broken*(1.-inside)*(.04+.36*powder),0.,1.);
	float pale = smoothstep(.45,.65,grain+.28*(rind.y-.52));
	float splinter = broken*(.19+.81*inside);
	float bruise = splinter*smoothstep(.21,.57,abs(shock.a-.5))*smoothstep(.25,.68,crystal.y);
	float flake = clamp(frost_line*1.12+speck+bruise*.49,0.,1.);

	// Плотный белёсый иней на верхних наплывах и у снежной кромки.
	float crown = monolith ? smoothstep(5.34,7.77,p.y) : smoothstep(3.21,4.68,p.y);
	float base = 1.-smoothstep(.05,.71,p.y+.36*(grain-.44));
	float sky = smoothstep(.32,.89,n.y+.52*(veil.y-.51));
	float dust = clamp((.67*crown+.78*base+sky*(.36+.56*crown))*(.42+.83*grain+.39*pale),0.,1.);
	float hoar = clamp(dust*(1.-.86*broken)+crush+.69*flake
		+(.14+.24*cloudiness)*dense+.132*pale,0.,1.);

	// Новый скол открывает небольшие грани кристаллов. Базовые нормали
	// и координаты треугольников по-прежнему совпадают с поверхностью физики.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 rough_normal = normalize(cross(dx,dy));
	rough_normal *= sign(dot(rough_normal,NORMAL));
	float bend_m = (dot(dx,dFdx(NORMAL))+dot(dy,dFdy(NORMAL)))/max(.0000001,dot(dx,dx)+dot(dy,dy));
	float hollow = smoothstep(.18,2.1,-bend_m)*broken;
	// Выпуклая тонкая кромка в пределах вытянутой руки ловит свет
	// даже на фоне снега. Сплошная стенка и дно лунки остаются матовыми.
	// У старых снимков без карты сколов ориентируемся на саму кривизну.
	float sharp = max(smoothstep(.03,.46,broken),.75*smoothstep(6.7,14.,bend_m));
	float rim = smoothstep(1.9,7.3,bend_m)*sharp*(1.-smoothstep(2.3,5.5,distance_m));
	float glint = smoothstep(.78,.998,.5+.5*cos(TIME*2.3+dot(q,vec3(4.7,2.3,3.8))+.62*grain));
	vec3 bump = slope*(.236+.094*broken)+small_slope*(.135+.165*crush);
	bump += facet*near*(.016+.137*broken);
	bump += vec3(-.133,.182,-.159)*(shock.a-.5)*broken*near;
	bump -= n*dot(bump,n);
	vec3 adjusted = mix(NORMAL,rough_normal,.047+.21*broken);
	adjusted = normalize(adjusted+(VIEW_MATRIX*vec4(bump,0.)).xyz);

	vec3 pigment = ice_tint;
	float haze = .703+.53*cloudiness+.62*dense;
	float satin = .16;
	float glow = .002;
	if (kind==1) {
		// Рассыпчатый фирн с плотными снежными комками.
		hoar = clamp(hoar+.56*smoothstep(.238,.67,.59*cloud+.41*grain),0.,1.);
		haze += .85;
		satin = .36;
	} else if (kind==2) {
		// Между прозрачными озёрными слоями оседает тонкая взвесь.
		float layer = p.y+.092*veil.y+.048*p.z+.016*rind.x;
		float strata = smoothstep(.81,.985,sin(layer*18.57+.92*rind.y));
		hoar = clamp(hoar+strata*(.043+.072*dense),0.,1.);
		haze *= .725;
		satin = .132;
	} else if (kind==3) {
		float salt = smoothstep(.47,.775,veil.x*.57+rind.y*.43+.13*frost_line);
		pigment = mix(pigment,vec3(.80,.26,.16),.67*salt);
		hoar = clamp(hoar+.15*salt*pale,0.,1.);
	} else if (kind==4 && distance_m<8.3) {
		float resin = needle((q.zy+vec2(.72,-.34)*q.x)*4.73)*fine;
		pigment = mix(pigment,vec3(.034,.12,.068),.94*resin);
		haze += resin*5.;
	} else if (kind==5) {
		float opal = smoothstep(-.41,1.,sin(1.7*p.y+7.13*veil.y+1.06*rind.y+fresnel*7.));
		pigment = mix(pigment,vec3(.17,.57,.71),.59*opal);
		glow += .017*opal;
	}

	// Короткие волны проходят через холодную толщу дальше красных.
	vec3 transmission = exp(-travel*(vec3(haze)+vec3(.643,.114,.036)));
	transmission *= (1.-hoar*.973)*(1.-fresnel*.87)*(1.-flake*.92)*(1.-.74*dark);
	vec3 ice = pigment*vec3(.445,.481,.524)*(.55+.83*cloud)+vec3(.01,.021,.025);
	ice *= 1.-.49*inside*(1.-smoothstep(-.7,.67,n.y));
	vec3 tint = mix(ice,vec3(.659,.787,.86),hoar);
	tint = mix(tint,vec3(.727,.872,.91),min(.71,fresnel*.56+.41*flake));
	tint *= 1.-dark*.73;
	tint *= 1.-hollow*.293;
	transmission *= 1.-hollow*.128;
	tint = mix(tint,pigment*vec3(.18,.36,.48)+vec3(.009,.027,.049),.79*rim);
	transmission *= 1.-.72*rim;
	tint *= mix(vec3(.67,.74,.836),vec3(1.),smoothstep(.0,.291,p.y));
	if (monolith) {
		float wall = min(3.71-abs(p.x),7.24-abs(p.z));
		float depth = smoothstep(.16,3.03,wall)*(1.-smoothstep(4.1,7.1,p.y));
		float vault = smoothstep(.0,.66,-n.y);
		vec2 center = -p.xz/max(.1,length(p.xz));
		float facing_in = smoothstep(.0,.77,dot(n.xz,center));
		float shade = clamp(depth*(.84+.21*facing_in)+.25*vault,0.,1.);
		tint *= mix(vec3(1.),vec3(.29,.50,.74),shade);
		transmission *= 1.-.68*shade;
	}

	vec2 bend = NORMAL.xy*(.063+.029*broken)+(adjusted.xy-NORMAL.xy)*(.066+.071*broken);
	vec2 distortion = bend*min(.97,travel)/max(.92,distance_m);
	vec2 coord = clamp(SCREEN_UV+distortion,vec2(.001),vec2(.999));
	float lod = clamp(.067+travel*1.62+hoar*1.47+(cloud-.5)*1.317,.0,4.);
	vec3 behind = textureLod(opaque_scene,coord,lod).rgb;

	ALBEDO = tint*(1.-transmission);
	BACKLIGHT = tint*.136*(1.-hoar);
	EMISSION = behind*transmission+tint*(glow+flake*.018)
		+vec3(.64,.92,1.)*rim*(.017+glint*(.183+.38*fresnel+.13*flake));
	ROUGHNESS = clamp(satin+.122*rind.y+.1*grain+.427*hoar-.074*inside,.143,.875);
	SPECULAR = .392;
	NORMAL = adjusted;
	ALPHA = 1.;
}
