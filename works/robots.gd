extends "res://works/form.gd"
## Три шасси с разным характером движения. Все вращающиеся детали получают
## код шарнира в UV2 и остаются в той же сетке, что и неподвижная часть.

func construct(id: int) -> ArrayMesh:
	match id:
		3: crawler()
		4: courier()
		5: spider()
	return mesh()

func visor(pos: Vector3, width: float, r: float, tint: Color, lamps := true) -> void:
	block(pos,Vector3(width,2.1*r,0.084),GRAPHITE,r*0.63)
	block(pos+Vector3.FORWARD*0.043,Vector3(width-0.039,1.68*r,0.031),GASKET,r*0.55,Basis.IDENTITY,0.38,0.24)
	for s in [-1,1]:
		var eye := pos+Vector3(width*0.177*s,0,-0.064)
		paint(tint,0.23,0.18,8,2.14)
		box(eye,Vector3(r*0.542,r*0.925,0.017),r*0.25)
		if lamps:
			lamp(pos+Vector3((width*0.5+0.047)*s,0,0),FRONT,r*0.28,CREAM,0,1.41)
		else:
			screw(pos+Vector3((width*0.5-0.057)*s,0,-0.060),Vector3.FORWARD,r*0.101)

func beacon(point: Vector3, scale_value := 1.0) -> void:
	pipe(point,point+Vector3.UP*0.029*scale_value,0.056*scale_value,GRAPHITE,0.005,0.38)
	paint(LEMON,0.28,0.09,9,2.09)
	rod(point+Vector3.UP*0.028*scale_value,point+Vector3.UP*0.117*scale_value,0.047*scale_value,0.039*scale_value,0.008,14)
	pipe(point+Vector3.UP*0.111*scale_value,point+Vector3.UP*0.126*scale_value,0.041*scale_value,GRAPHITE,0.003,0.45)

func level_bar(p: Vector3) -> void:
	block(p,Vector3(0.528,0.083,0.042),GRAPHITE,0.014)
	paint(MARINE_COLOR,0.47,0.13,30,1.2)
	box(p+Vector3.FORWARD*0.021,Vector3(0.48,0.037,0.011),0.0026)

const MARINE_COLOR := Color("#3decf2")

func crate(pos: Vector3, half_x: float, half_z: float, h: float, hue: Color) -> void:
	block(pos,Vector3(2*half_x,0.071,2*half_z),GASKET,0.017)
	var profile := [
		loop(pos,half_x*0.96,half_z*0.94,0,20),
		loop(pos+Vector3.UP*h,half_x,half_z,0,20),
	]
	var inner := [
		loop(pos,half_x*0.87,half_z*0.84,0,20),
		loop(pos+Vector3.UP*h,half_x*0.925,half_z*0.89,0,20),
	]
	paint(hue,0.52,0.21,4)
	skin(profile)
	paint(GRAPHITE,0.56,0.23)
	skin(inner,-1.0)
	paint(ZINC,0.36,0.67)
	skin([profile.back(),inner.back()])
	var edge := Array(profile.back())
	edge.append(edge[0])
	path(edge,0.022,7,Vector3.UP)
	# Крупная фракция тары роботов видна над кромкой по мере заполнения.
	var start := _v.size()
	block(pos+Vector3.UP*h*0.502,Vector3(1.59*half_x,h,1.40*half_z),Color("#8ec9e6"),0.014)
	for i in 4:
		for j in 2:
			var p := pos+Vector3((i-1.5)*half_x*0.392,h+(0.022 if (i+j)%3==0 else 0.0),(j-0.5)*half_z*0.676)
			paint(Color("#74cddf") if (i+j)%2==0 else Color("#bcf1ff"),0.31,0.14)
			box(p,Vector3(half_x*0.389,half_z*0.401,half_z*0.503),0.009,Basis.from_euler(Vector3(cos(i),sin(i+j),0.41*j)),1)
	mark(start,28)

func thrusters(id: int) -> void:
	for x in [-1,1]:
		for z in [-1,1]:
			var p := nozzle(id,x,z)
			pipe(p+Vector3.UP*0.176,p+Vector3.UP*0.057,0.051,GRAPHITE,0.005,0.43,10)
			paint(ZINC,0.38,0.63)
			rod(p+Vector3.UP*0.078,p,0.046,0.067,0.004,12)
			paint(CYAN,0.30,0.18,41,0.92)
			rod(p+Vector3.UP*0.024,p+Vector3.UP*0.009,0.068,-1,0.0016,12)

static func nozzle(id: int, x: int, z: int) -> Vector3:
	return Vector3(x*0.195,0.107,z*0.206) if id==3 else Vector3(x*0.143,0.236,z*0.197)

func crawler() -> void:
	thrusters(3)
	# Две замкнутые ленты, три опорных катка на каждом борту.
	for side in [-1,1]:
		var x: float = side*0.411
		var wall := RIGHT if side>0 else LEFT
		var center := Vector3(x,0.184,0.053)
		var hull := PackedVector2Array()
		for j in [0,1]:
			for i in 11:
				var a: float = i*PI/10.0-PI/2.0+j*PI
				hull.append(Vector2(0.358*(1-2*j)+0.165*cos(a),0.165*sin(a)))
		paint(GASKET,0.77,0.13,4)
		plate(center,hull,0.202,0.008,wall)
		for j in [0,1]:
			for i in 9:
				var a: float = i*PI/8-PI/2+j*PI
				var offset := Vector2(0.358*(1-2*j)+0.168*cos(a),0.168*sin(a))
				var p := center+wall*Vector3(offset.x,offset.y,0)
				block(p,Vector3(0.031,0.053,0.226),COVER,0.003,wall*Basis(Vector3.BACK,a),0.45,0.56)
			for i in range(-4,5):
				var p := center+Vector3(0,0.168*(1-2*j),i*0.077)
				block(p,Vector3(0.222,0.030,0.054),COVER,0.003)
		for j in 3:
			var axis := wall.z
			var pivot := Vector3(x,0.184,-0.305+0.358*j)+axis*0.102
			pipe(pivot,pivot+axis*0.018,0.135,PETROL,0.004,0.53,18)
			pipe(pivot+axis*0.017,pivot+axis*0.030,0.102,ENAMEL,0.005,0.29,16)
			var start := _v.size()
			stud_ring(pivot+axis*0.030,wall,0.074,5,0.009)
			pipe(pivot+axis*0.025,pivot+axis*0.042,0.046,GRAPHITE,0.004,0.49,10)
			pipe(pivot+axis*0.038,pivot+axis*0.055,0.029,ALLOY,0.002,0.74,6)
			mark(start,36+j)
		block(Vector3(x,0.408,0.047),Vector3(0.282,0.091,1.089),ENAMEL,0.028)
		hazard(Vector3(x*1.345,0.414,0.084),Vector2(0.651,0.064),wall,0.012,8)
		lamp(Vector3(x,0.412,-0.501),FRONT,0.032,CREAM,0,1.3)
	# Корпус, укрытая кабелями рама и приёмник кусков льда.
	for z in [-0.281,0.353]:
		pipe(Vector3(-0.355,0.185,z),Vector3(0.355,0.185,z),0.065,ZINC,0.011,0.72,12)
		for x in [-0.254,0.254]:
			pipe(Vector3(x,0.184,z),Vector3(x,0.340,z),0.062,GRAPHITE)
	block(Vector3(0,0.426,0.017),Vector3(0.700,0.341,0.871),GRAPHITE,0.073)
	block(Vector3(0,0.618,0.081),Vector3(0.936,0.227,0.852),SEAGREEN,0.043)
	block(Vector3(0,0.672,-0.081),Vector3(0.867,0.130,0.598),PETROL,0.028)
	for f in [LEFT,RIGHT]:
		vent(f.z*0.466+Vector3(0,0.612,0.172),Vector2(0.365,0.146),f,4,ZINC)
		sleeve_connector(f.z*0.463+Vector3(0,0.616,-0.214),f.z,0.053,BRASS)
	crate(Vector3(0,0.693,0.351),0.391,0.246,0.271,ENAMEL)
	frame_box(Vector3(0,0.812,0.598),Vector3(0.501,0.139,0.026),GRAPHITE,0.014,Basis.IDENTITY,ALLOY)
	words("БУР",Vector3(0,0.812,0.619),0.197,CREAM,Basis.IDENTITY)
	# Мягкое лицо с подсветкой и поперечиной.
	block(Vector3(0,0.923,-0.122),Vector3(0.750,0.394,0.482),ENAMEL,0.084)
	block(Vector3(0,1.105,-0.128),Vector3(0.691,0.078,0.450),BURNT,0.032)
	block(Vector3(0,1.148,-0.128),Vector3(0.619,0.035,0.383),ALLOY,0.015)
	visor(Vector3(0,0.937,-0.362),0.521,0.110,CYAN)
	level_bar(Vector3(0,0.751,-0.383))
	beacon(Vector3(-0.209,1.166,-0.115))
	for side in [-1,1]:
		var x: float = 0.374*side
		paint(COVER,0.54,0.43)
		path([Vector3(x,1.021,-0.105),Vector3(x*1.12,0.917,-0.059),Vector3(x*1.12,0.777,-0.051),
			Vector3(x,0.694,-0.126)],0.029,10,Vector3.RIGHT,1,3)
		pipe(Vector3(x*0.88,1.021,-0.105),Vector3(x*1.04,1.021,-0.105),0.039,ZINC)
		pipe(Vector3(x,0.542,-0.298),Vector3(0.167*side,0.475,-0.401),0.057,ZINC,0.012,0.67,10)
	# Бур с двумя спиральными ножами и пилотным остриём.
	var drill := Vector3(0,0.478,-0.339)
	pipe(drill,drill+Vector3.FORWARD*0.105,0.184,ENAMEL,0.008,0.38,20)
	pipe(drill+Vector3.FORWARD*0.082,drill+Vector3.FORWARD*0.142,0.157,GRAPHITE,0.007,0.63,20)
	stud_ring(drill+Vector3.FORWARD*0.142,FRONT,0.123,8,0.013)
	var start := _v.size()
	paint(ZINC,0.34,0.77,4)
	rod(drill+Vector3.FORWARD*0.132,drill+Vector3.FORWARD*0.379,0.117,0.021,0.005,19)
	for j in 2:
		var spiral := []
		var r := []
		for i in 34:
			var u := i/33.0
			var a := u*TAU*1.56+j*PI
			spiral.append(drill+Vector3(cos(a)*(0.117-0.093*u),sin(a)*(0.117-0.093*u),-0.142-u*0.239))
			r.append(0.024-0.015*u)
		paint(BRASS if j==0 else ALLOY,0.34,0.71,4)
		path(spiral,r,9,Vector3.FORWARD,1.31)
	paint(ALLOY,0.28,0.75)
	rod(drill+Vector3.FORWARD*0.369,drill+Vector3.FORWARD*0.411,0.026,0.001,0,7)
	mark(start,10)

func courier() -> void:
	# Четыре винта в защитных ободах. Оси вращения задаёт шейдер.
	for i in 4:
		var s := -1.0 if i<2 else 1.0
		var forward := -1.0 if i%2==0 else 1.0
		var p := Vector3(s*0.458,1.209,forward*0.365)
		var petal := Vector3(0.161*s,1.129,0.188*forward)
		paint(COVER,0.46,0.38,4)
		path([petal,petal+Vector3(s*0.063,-0.040,forward*0.042),p-Vector3.UP*0.102,p-Vector3.UP*0.063],
			[0.049,0.049,0.037,0.028],10,Vector3.UP,1.21,3,0.71)
		pipe(p-Vector3.UP*0.103,p+Vector3.UP*0.017,0.056,GRAPHITE,0.009,0.43,14)
		pipe(p-Vector3.UP*0.081,p-Vector3.UP*0.036,0.061,ENAMEL,0.007,0.23,14)
		# Полый обтекатель со светлой наружной полосой.
		paint(ENAMEL if forward<0 else SEAGREEN,0.42,0.26,4)
		var rings := [
			loop(p-Vector3.UP*0.053,0.210,0.210,0,24,1.0),
			loop(p-Vector3.UP*0.046,0.226,0.226,0,24,1.0),
			loop(p+Vector3.UP*0.009,0.228,0.228,0,24,1.0),
			loop(p+Vector3.UP*0.018,0.220,0.220,0,24,1.0),
			loop(p+Vector3.UP*0.018,0.200,0.200,0,24,1.0),
		]
		skin(rings)
		paint(GRAPHITE,0.53,0.29)
		skin([rings[4],loop(p-Vector3.UP*0.052,0.197,0.197,0,24,1.0),rings[0]])
		paint(ALLOY,0.39,0.51)
		torus(p+Vector3.UP*0.014,Vector3.UP,0.220,0.007,24,6)
		for j in 3:
			var a := TAU*j/3
			var direction := Vector3(s*cos(a),0,forward*sin(a))
			pipe(p-Vector3.UP*0.057,p+direction*0.211-Vector3.UP*0.041,0.012,GRAPHITE,0,0.38,7)
		var start := _v.size()
		for j in 3:
			var a := TAU*j/3
			var direction := Vector3(s*cos(a),0,forward*sin(a))
			var b := basis(direction,Vector3.UP)
			paint(ZINC,0.32,0.74,4)
			loft(p,[[0.026,0.008,0.017],[0.060,0.009,0.036],[0.152,0.008,0.026],[0.183,0.004,0.017]],
				9,0.80,b*Basis(Vector3.UP,0.18))
			paint(CREAM,0.41,0.19)
			loft(p,[[0.144,0.009,0.029],[0.156,0.009,0.028]],8,0.80,b*Basis(Vector3.UP,0.18))
		mark(start,11+i)
		pipe(p,p+Vector3.UP*0.043,0.049,ALLOY,0.009,0.59,12)
		lamp(p+Vector3.UP*0.047,CEILING,0.024,CYAN if forward<0 else STOP,0,0.67)
	# Капсула навигации и боковые фонари.
	paint(Color("#d8e6e9"),0.38,0.24,4)
	loft(Vector3.ZERO,[
		[1.037,0.174,0.198],[1.069,0.220,0.251],[1.113,0.247,0.284],
		[1.214,0.260,0.302],[1.288,0.243,0.281],[1.337,0.201,0.226],[1.349,0.155,0.172],
	],24,0.56)
	paint(PETROL,0.42,0.22,4)
	loft(Vector3.ZERO,[[1.039,0.206,0.228],[1.080,0.238,0.274],[1.125,0.248,0.291],[1.151,0.245,0.289]],24,0.56)
	visor(Vector3(0,1.220,-0.284),0.358,0.076,CYAN,false)
	vent(Vector3(0,1.196,0.302),Vector2(0.275,0.126),Basis.IDENTITY,4,GRAPHITE)
	for s in [-1,1]:
		var f := RIGHT if s>0 else LEFT
		lamp(Vector3(s*0.251,1.212,-0.015),f,0.043,CYAN if s>0 else STOP,31,1.28)
	pipe(Vector3(0,1.330,0),Vector3(0,1.378,0),0.104,GRAPHITE,0.008,0.38,16)
	pipe(Vector3(0,1.370,0),Vector3(0,1.392,0),0.079,SEAGREEN,0.006,0.36,18)
	beacon(Vector3(0,1.389,0),0.65)
	# Подвесной термоконтейнер и четыре страховочных замка.
	for s in [-1,1]:
		for z in [-0.223,0.223]:
			var top := Vector3(s*0.172,1.096,z*0.72)
			var bottom := Vector3(s*0.268,0.844,z)
			pipe(bottom,top,0.016,GRAPHITE)
			sleeve_connector(bottom.lerp(top,0.28),bottom.direction_to(top),0.020,ENAMEL)
			block(bottom,Vector3(0.094,0.066,0.081),ZINC)
		var edge := Vector3(0.274*s,0.459,0)
		block(edge,Vector3(0.069,0.056,0.593),GASKET)
	block(Vector3(0,0.632,0),Vector3(0.717,0.347,0.573),ENAMEL,0.047)
	block(Vector3(0,0.778,0),Vector3(0.753,0.097,0.608),GRAPHITE,0.022)
	block(Vector3(0,0.826,0),Vector3(0.721,0.040,0.590),SEAGREEN,0.012)
	level_bar(Vector3(0,0.560,-0.289))
	frame_box(Vector3(0,0.680,-0.297),Vector3(0.467,0.115,0.026),PETROL,0.012,FRONT,ALLOY)
	words("КУРЬЕР",Vector3(0,0.678,-0.318),0.309)
	snowflake(Vector3(0,0.629,0.289),0.098,Basis.IDENTITY,CREAM)
	for f in [LEFT,RIGHT]:
		var p: Vector3 = f.z*0.359+Vector3.UP*0.629
		block(p,Vector3(0.189,0.199,0.028),PETROL,0.021,f)
		snowflake(p+f.z*0.020,0.067,f)
		for j in [-1,1]:
			block(p+f.x*j*0.167,Vector3(0.051,0.302,0.033),BURNT,0.006,f)
			screw(p+f.x*j*0.167+f.z*0.021,f.z)

func spider() -> void:
	thrusters(5)
	# Ноги закреплены попарно на широкой раме с низким центром тяжести.
	paint(GRAPHITE,0.49,0.29,4)
	loft(Vector3.ZERO,[
		[0.311,0.191,0.281],[0.360,0.241,0.337],[0.418,0.286,0.364],[0.526,0.298,0.379],
		[0.581,0.277,0.362],[0.619,0.231,0.318]],24,0.67)
	paint(SEAGREEN,0.43,0.21,4)
	loft(Vector3.ZERO,[[0.443,0.300,0.385],[0.456,0.316,0.392],[0.522,0.311,0.387],
		[0.544,0.298,0.385]],24,0.69)
	# Каждая лапа имеет собственную фазу и два плеча.
	for j in 8:
		var start := _v.size()
		var i := j%4
		var s := -1.0 if j<4 else 1.0
		var hip := Vector3(0.246*s,0.466,-0.222+0.151*i)
		var knee := Vector3([0.434,0.481,0.479,0.435][i]*s,[0.532,0.601,0.611,0.517][i],[-0.403,-0.134,0.158,0.401][i])
		var ankle := Vector3([0.524,0.618,0.619,0.514][i]*s,0.313,[-0.526,-0.194,0.202,0.519][i])
		var pad := Vector3([0.509,0.651,0.651,0.505][i]*s,0.071,[-0.601,-0.219,0.214,0.603][i])
		pipe(hip,knee,0.046,ZINC,0.004,0.54,10)
		paint(COVER,0.44,0.32,4)
		bulb(hip,Vector3(0.074,0.077,0.076),Basis.IDENTITY,10,6)
		paint(ENAMEL,0.39,0.23,4)
		loft(knee,[[0,0.065,0.060],[0.031,0.073,0.063],[knee.distance_to(ankle)-0.043,0.058,0.054],
			[knee.distance_to(ankle),0.048,0.042]],10,0.64,basis(knee.direction_to(ankle),Vector3.FORWARD))
		for p in [knee,ankle]:
			var dir := (ankle-hip).cross(Vector3.UP).normalized()
			pipe(p-dir*0.068,p+dir*0.068,0.060,GRAPHITE,0.006,0.49,12)
			for k in [-1,1]:
				pipe(p+dir*k*0.064,p+dir*k*0.074,0.033,ALLOY,0.0014,0.69,7)
		pipe(ankle,pad,0.029,ALLOY,0.004,0.71,10)
		pipe(ankle,ankle.lerp(pad,0.59),0.044,PETROL,0.002,0.38,10)
		sleeve_connector(ankle.lerp(pad,0.541),ankle.direction_to(pad),0.035,BRASS)
		pipe(pad+Vector3.UP*0.032,pad-Vector3.UP*0.036,0.063,COVER,0.008,0.36,11)
		paint(CYAN,0.35,0.25,0,1.05)
		rod(pad-Vector3.UP*0.035,pad-Vector3.UP*0.051,0.078,-1,0.002,12)
		pipe(pad-Vector3.UP*0.047,pad-Vector3.UP*0.071,0.083,GASKET,0.003,0.28,12)
		mark(start,15+j)
	# Камера с откидным козырьком и сменная кассета.
	block(Vector3(0,0.709,-0.176),Vector3(0.581,0.302,0.449),Color("#dce9e9"),0.074)
	block(Vector3(0,0.846,-0.172),Vector3(0.599,0.071,0.471),ENAMEL,0.032)
	visor(Vector3(0,0.735,-0.399),0.437,0.087,Color("#a9ffc2"))
	level_bar(Vector3(0,0.590,-0.390))
	crate(Vector3(0,0.616,0.229),0.263,0.178,0.180,SEAGREEN)
	for s in [-1,1]:
		var f := RIGHT if s>0 else LEFT
		var p := Vector3(s*0.289,0.740,-0.164)
		pipe(p-f.z*0.01,p+f.z*0.036,0.077,PETROL,0.004,0.35,14)
		snowflake(p+f.z*0.041,0.051,f)
	frame_box(Vector3(0,0.706,0.411),Vector3(0.386,0.121,0.036),GRAPHITE,0.014,Basis.IDENTITY,ZINC)
	words("ПАУК",Vector3(0,0.706,0.438),0.205,CREAM,Basis.IDENTITY)
	# Две рабочие клешни из карбида с нагревательными вставками.
	for side in [-1,1]:
		var s := float(side)
		var root := Vector3(0.197*s,0.419,-0.308)
		var pivot := Vector3(0.232*s,0.343,-0.515)
		pipe(root,pivot,0.058,COPPER,0.004,0.63)
		sleeve_connector(root.lerp(pivot,0.43),root.direction_to(pivot),0.058,ZINC)
		var start := _v.size()
		paint(GRAPHITE,0.39,0.59,4)
		bulb(pivot,Vector3(0.081,0.071,0.079),Basis.IDENTITY,12,7)
		paint(ENAMEL,0.39,0.32,4)
		path([pivot,Vector3(0.247*s,0.293,-0.593),Vector3(0.216*s,0.276,-0.646),
			Vector3(0.159*s,0.269,-0.692)],[0.067,0.051,0.047,0.038],10,Vector3.UP,0.81,3,0.63)
		paint(ALLOY,0.32,0.67,4)
		rod(Vector3(0.166*s,0.269,-0.684),Vector3(0.068*s,0.238,-0.730),0.044,0.009,0.003,9)
		paint(LEMON,0.29,0.18,0,0.88)
		rod(Vector3(0.162*s,0.305,-0.709),Vector3(0.076*s,0.245,-0.735),0.009,0.004,0,7)
		mark(start,23 if side<0 else 24)
	# Дальномер поворачивается над приёмным бункером.
	pipe(Vector3(0,0.674,0.273),Vector3(0,1.021,0.273),0.036,GRAPHITE)
	sleeve_connector(Vector3(0,0.928,0.273),Vector3.UP,0.043,BRASS)
	var radar := _v.size()
	block(Vector3(0,1.022,0.273),Vector3(0.232,0.113,0.120),ENAMEL,0.018)
	block(Vector3(0,1.022,0.214),Vector3(0.187,0.083,0.031),GRAPHITE,0.014)
	for x in [-0.045,0.045]:
		lamp(Vector3(x,1.021,0.192),FRONT,0.022,CYAN,0,1.47)
	mark(radar,25)
