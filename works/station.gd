extends "res://works/form.gd"
## Машины станции. Справа от приёмной воронки находится круглый паровой
## котёл. Под ним видны топка и защитная решётка.

const BOILER := Vector3(-0.505,0.0,0.053)
const STACK := Vector3(-0.864,0.0,0.424)
const HOPPER := Vector3(0.583,0.0,-0.166)

func construct(id: int) -> ArrayMesh:
	if id==0:
		chassis()
		kettle()
		funnel()
		plumbing()
		board()
	elif id==1:
		storage()
	return mesh()

func chassis() -> void:
	for side in [-1,1]:
		var x: float = 0.858*side
		# Продольные салазки и строповочные отверстия.
		block(Vector3(x,0.069,0),Vector3(0.328,0.138,1.881),GRAPHITE,0.035)
		block(Vector3(x,0.139,0),Vector3(0.286,0.053,1.825),ZINC)
		for z in [-0.831,0.831]:
			pipe(Vector3(x,0.107,z),Vector3(x,0.257,z),0.103,GRAPHITE,0.015,0.43,10)
			pipe(Vector3(x,0.128,z),Vector3(x,0.151,z),0.107,ENAMEL,0.004)
	block(Vector3(0,0.208,0),Vector3(2.349,0.162,1.812),GRAPHITE,0.042)
	block(Vector3(0,0.275,0),Vector3(2.367,0.061,1.825),ZINC,0.017)
	block(Vector3(0,0.312,0),Vector3(2.302,0.051,1.766),PETROL)
	for f in [FRONT,Basis.IDENTITY]:
		hazard(f.z*0.909+Vector3.UP*0.219,Vector2(1.217,0.104),f,0.016,11)
		for side in [-1,1]:
			var p: Vector3 = f.z*0.910+Vector3.UP*0.220+f.x*side*1.013
			block(p,Vector3(0.222,0.125,0.058),ENAMEL,0.016,f)
			block(p+f.z*0.030,Vector3(0.149,0.041,0.010),CREAM,0.008,f)
	for f in [LEFT,RIGHT]:
		for u in [-0.650,0.650]:
			screw(f.z*1.177+Vector3.UP*0.204+f.x*u,f.z,0.026)

func kettle() -> void:
	var p := BOILER
	block(p+Vector3(0,0.568,-0.098),Vector3(0.974,0.515,1.245),PETROL,0.068)
	block(p+Vector3(0,0.584,-0.360),Vector3(0.882,0.419,0.689),BURNT,0.035)
	var furnace := p+Vector3(0,0.533,-0.724)
	frame_box(furnace,Vector3(0.753,0.325,0.127),GRAPHITE,0.031,FRONT,ZINC)
	paint(Color("#ff912d"),0.43,0.14,32,1.24)
	box(furnace+Vector3.FORWARD*0.085,Vector3(0.573,0.187,0.029),0.038)
	for i in range(-3,4):
		block(furnace+Vector3(i*0.074,0,-0.108),Vector3(0.026,0.232,0.024),GRAPHITE,0.008,Basis.IDENTITY,0.63)
	for side in [-1,1]:
		screw(furnace+Vector3(side*0.324,0,-0.078),Vector3.FORWARD,0.022)
	# Днище, выпуклые пояса котла и обжимные хомуты.
	paint(ENAMEL,0.41,0.27,4)
	loft(p,[[0.681,0.374,0.374],[0.701,0.424,0.424],[0.759,0.466,0.466],[0.850,0.485,0.485],
		[1.410,0.480,0.480],[1.618,0.470,0.470],[1.742,0.452,0.452],[1.829,0.414,0.414],
		[1.907,0.327,0.327],[1.951,0.216,0.216],[1.975,0.122,0.122]],32)
	for y in [0.796,1.648]:
		var r := 0.494 if y<1.0 else 0.483
		pipe(p+Vector3.UP*(y-0.032),p+Vector3.UP*(y+0.032),r,GRAPHITE,0.007,0.61,32)
		for side in [-1,1]:
			paint(BRASS,0.34,0.75)
			torus(p+Vector3.UP*(y+side*0.034),Vector3.UP,r-0.006,0.009,32,6)
		for j in 10:
			var dir := Vector3(sin(TAU*j/10),0,cos(TAU*j/10))
			screw(p+dir*r+Vector3.UP*y,dir,0.014)
	pipe(p+Vector3.UP*1.932,p+Vector3.UP*2.013,0.206,GRAPHITE,0.017,0.51,20)
	pipe(p+Vector3.UP*2.006,p+Vector3.UP*2.039,0.161,BRASS,0.008,0.67,22)
	# Смотровой иллюминатор в крышке.
	var door := Vector3(-0.505,1.267,-0.592)
	pipe(door+Vector3.BACK*0.302,door,0.310,BURNT,0.014,0.37,30)
	pipe(door+Vector3.BACK*0.072,door,0.337,GRAPHITE,0.013,0.57,32)
	pipe(door,door-Vector3.BACK*0.026,0.305,ZINC,0.008,0.73,32)
	paint(COPPER,0.33,0.77)
	torus(door+Vector3.FORWARD*0.022,Vector3.FORWARD,0.251,0.023,36,9)
	paint(GASKET,0.53,0.16)
	torus(door+Vector3.FORWARD*0.026,Vector3.FORWARD,0.225,0.014,36,7)
	paint(CYAN,0.18,0.20,33,0.5)
	rod(door+Vector3.FORWARD*0.023,door+Vector3.FORWARD*0.033,0.224,-1,0.002,34)
	stud_ring(door+Vector3.FORWARD*0.026,FRONT,0.282,12,0.015)
	paint(Color("#bdeef4"),0.17,0.21,0,0.36)
	path([door+Vector3(0.012,0.177,-0.036),door+Vector3(0.089,0.149,-0.036),
		door+Vector3(0.147,0.080,-0.036)],[0.006,0.014,0.005],8,Vector3.BACK,1.0,4)
	for side in [-1,1]:
		var fastener := door+Vector3(side*0.335,0,0.012)
		block(fastener,Vector3(0.068,0.119,0.088),ZINC,0.012)
		pipe(fastener-Vector3.UP*0.089,fastener+Vector3.UP*0.089,0.027,BRASS)
	block(Vector3(-0.505,0.861,-0.482),Vector3(0.420,0.121,0.089),GRAPHITE)
	words("ВОДА",Vector3(-0.505,0.861,-0.530),0.276)
	dial(Vector3(-0.504,1.785,-0.435),FRONT,0.133,0.53)
	# Перепускной клапан и контрольная трубка на внешней стороне.
	for h in [0.891,1.526]:
		pipe(Vector3(-0.911,h,-0.139),Vector3(-1.111,h,-0.139),0.051,COPPER)
		sleeve_connector(Vector3(-1.061,h,-0.139),Vector3.UP,0.052)
	pipe(Vector3(-1.074,0.891,-0.139),Vector3(-1.074,1.526,-0.139),0.039,ALLOY)
	pipe(Vector3(-1.074,0.991,-0.139),Vector3(-1.074,1.404,-0.139),0.042,PETROL)
	wheel(Vector3(-1.148,1.527,-0.139),LEFT,0.118,STOP)
	vent(Vector3(-0.996,0.532,0.011),Vector2(0.732,0.292),LEFT,5,ZINC)

func funnel() -> void:
	var c := HOPPER
	block(c+Vector3.UP*0.674,Vector3(0.958,0.710,1.259),SEAGREEN,0.044)
	block(c+Vector3.UP*0.751,Vector3(0.985,0.179,1.270),PETROL,0.016)
	var panel := c+Vector3(0,0.667,-0.646)
	frame_box(panel,Vector3(0.821,0.524,0.056),GRAPHITE,0.031,FRONT,ALLOY)
	snowflake(panel+Vector3(0.216,0.031,-0.056),0.117,FRONT,CYAN)
	words("ЛЁД",panel+Vector3(-0.091,0.038,-0.045),0.322)
	for j in 3:
		lamp(panel+Vector3(-.131+j*.082,-.132,-.039),FRONT,.027,CYAN,50+j,.45)
	for x in [-0.359,0.359]:
		for y in [-0.209,0.209]:
			screw(panel+Vector3(x,y,-0.038),Vector3.FORWARD,0.011)
	# Верхние кромки наклонены к игроку. Полость свободна до приёмного ролика.
	var rings := [
		loop(c+Vector3.UP*0.921,0.307,0.351),
		loop(c+Vector3.UP*1.031,0.319,0.362),
		loop(c+Vector3.UP*1.191,0.388,0.439,0.11),
		loop(c+Vector3.UP*1.549,0.513,0.610,0.26),
		loop(c+Vector3.UP*1.665,0.539,0.654,0.30),
	]
	var interior := [
		loop(c+Vector3.UP*0.973,0.280,0.318),
		loop(c+Vector3.UP*1.091,0.300,0.341),
		loop(c+Vector3.UP*1.195,0.345,0.401,0.11),
		loop(c+Vector3.UP*1.545,0.469,0.567,0.26),
		loop(c+Vector3.UP*1.665,0.495,0.608,0.30),
	]
	paint(ENAMEL,0.39,0.25,4)
	skin(rings,1,true,[0.56,0.63,0.90,1,1])
	paint(PETROL,0.51,0.39,4)
	skin(interior,-1,true,[0.42,0.49,0.69,0.91,1])
	_cap(interior[0],Vector3.UP,0.42)
	paint(BRASS,0.43,0.46)
	skin([rings.back(),interior.back()],1)
	var lip := Array(rings.back())
	lip.append(lip[0])
	paint(GRAPHITE,0.51,0.36)
	path(lip,0.041,9,Vector3.UP)
	paint(ALLOY,0.37,0.72)
	var edge := Array(interior.back())
	edge.append(edge[0])
	path(edge,0.012,7,Vector3.UP)
	hazard(c+Vector3(0,1.368,-0.642),Vector2(0.814,0.097),FRONT*Basis(Vector3.RIGHT,0.32),0.020,9)
	for side in [-1,1]:
		var x: float = c.x+0.471*side
		for z in [-0.646,0.258]:
			pipe(Vector3(x,0.366,z),Vector3(x,1.324,z),0.029,GRAPHITE)
			sleeve_connector(Vector3(x,0.987,z),Vector3.UP,0.036)
			pipe(Vector3(x,1.301,z),Vector3(c.x+side*0.358,1.356,z*0.66),0.044,ZINC,0.006)
	# Наружные органы управления и аварийная кнопка.
	vent(Vector3(1.082,0.702,-0.242),Vector2(0.600,0.329),RIGHT,7,ALLOY)
	block(Vector3(1.073,0.647,0.231),Vector3(0.061,0.281,0.198),GRAPHITE)
	lamp(Vector3(1.108,0.706,0.233),RIGHT,0.042,CYAN,31)
	lamp(Vector3(1.108,0.594,0.233),RIGHT,0.044,STOP,0,0.49)
	packed_ice(c+Vector3.UP*0.963,Vector3(0.809,0.503,0.909),8382)
	# Шарнирный привод справа от приёмника.
	pipe(Vector3(0.893,0.909,0.476),Vector3(0.893,0.909,0.750),0.131,ZINC,0.009,0.51,18)
	wheel(Vector3(0.898,0.921,0.794),Basis.IDENTITY,0.156)
	paint(COPPER,0.35,0.64)
	path([Vector3(0.895,0.899,0.623),Vector3(0.898,0.701,0.669),Vector3(0.872,0.407,0.660),
		Vector3(0.720,0.382,0.660),Vector3(0.580,0.383,0.553)],0.037,12,Vector3.RIGHT,1,3)

func plumbing() -> void:
	var p := STACK
	# Теплоизолированная труба с защитным козырьком.
	paint(BURNT,0.42,0.39,4)
	path([Vector3(-0.586,1.596,0.291),Vector3(-0.793,1.669,0.393),
		p+Vector3.UP*1.833,p+Vector3.UP*2.045],[0.148,0.148,0.140,0.139],20,Vector3.RIGHT,1,3)
	pipe(p+Vector3.UP*1.804,p+Vector3.UP*2.928,0.144,GRAPHITE,0.019,0.52,24)
	pipe(p+Vector3.UP*1.897,p+Vector3.UP*2.627,0.150,COPPER,0.013,0.48,24)
	for y in [1.894,2.104,2.516,2.657,2.811]:
		pipe(p+Vector3.UP*(y-0.027),p+Vector3.UP*(y+0.027),0.163,ZINC,0.007,0.76,22)
	pipe(p+Vector3.UP*2.883,p+Vector3.UP*2.959,0.184,ENAMEL,0.010,0.34,24)
	for i in 6:
		var theta := TAU*i/6.0
		var point := p+Vector3(cos(theta)*0.141,0,sin(theta)*0.141)
		pipe(point+Vector3.UP*2.948,point+Vector3.UP*3.067,0.013,ALLOY,0.001,0.75,8)
	paint(GRAPHITE,0.44,0.53,4)
	rod(p+Vector3.UP*3.041,p+Vector3.UP*3.124,0.218,0.043,0.010,25)
	paint(SNOW,0.81)
	loft(p,[[3.066,0.196,0.196],[3.094,0.168,0.169],[3.132,0.072,0.073],[3.137,0.032,0.033]],24)
	# Коллектор на задней стенке.
	paint(COPPER,0.34,0.62,4)
	path([Vector3(-0.490,0.768,0.338),Vector3(-0.491,0.807,0.669),
		Vector3(-0.446,1.343,0.797),Vector3(-0.191,1.550,0.828),Vector3(0.106,1.507,0.801),
		Vector3(0.152,1.193,0.734),Vector3(0.203,0.616,0.615),Vector3(0.423,0.559,0.443)],0.069,13,Vector3.RIGHT,1,4)
	sleeve_connector(Vector3(-0.481,1.207,0.774),Vector3.UP,0.072)
	sleeve_connector(Vector3(0.147,1.206,0.740),Vector3.UP,0.072)
	wheel(Vector3(-0.173,1.571,0.928),Basis.IDENTITY,0.145)
	pipe(Vector3(-0.173,1.566,0.823),Vector3(-0.173,1.572,0.941),0.025,BRASS)
	frame_box(Vector3(0.575,1.036,0.552),Vector3(0.540,0.575,0.261),PETROL,0.046,Basis.IDENTITY,GRAPHITE)
	var fan := Vector3(0.575,1.036,0.695)
	pipe(fan,fan+Vector3.BACK*0.028,0.215,GRAPHITE,0.003,0.38,24)
	var start := _v.size()
	for i in 7:
		var t := TAU*i/7.0
		var b := Basis(Vector3.BACK,t)
		block(fan+b.y*0.119+Vector3.BACK*0.043,Vector3(0.061,0.148,0.023),ZINC,0.009,b*Basis(Vector3.UP,0.50),0.67)
	mark(start,27)
	pipe(fan+Vector3.BACK*0.051,fan+Vector3.BACK*0.080,0.065,ENAMEL,0.004,0.22,16)
	for r in [0.106,0.154,0.206]:
		paint(ALLOY,0.39,0.73)
		torus(fan+Vector3.BACK*0.083,Vector3.BACK,r,0.0065,22,6)
	for i in [-1,1]:
		var delta := Vector3(i*0.150,0.150,0)
		pipe(fan-delta+Vector3.BACK*0.088,fan+delta+Vector3.BACK*0.088,0.008,ZINC,0.0,0.64,7)
	# Передний барабан подачи пара.
	var spindle := Vector3(-0.917,1.861,-0.502)
	paint(BRASS,0.41,0.66)
	path([Vector3(-0.791,1.643,-0.222),Vector3(-0.891,1.660,-0.409),Vector3(-0.926,1.762,-0.487),
		spindle],0.033,12,Vector3.RIGHT,1,3)
	pipe(spindle+Vector3.LEFT*0.056,spindle+Vector3.RIGHT*0.034,0.065,GRAPHITE)
	var start_wheel := _v.size()
	wheel(spindle+Vector3.LEFT*0.067,LEFT,0.129,LEMON)
	mark(start_wheel,26)
	# Мостик между секциями.
	paint(BRASS,0.37,0.71,4)
	path([Vector3(-0.287,1.848,0.100),Vector3(-0.226,2.016,0.216),Vector3(0.030,2.014,0.338),
		Vector3(0.081,1.781,0.461),Vector3(0.171,1.422,0.510),Vector3(0.307,1.404,0.401)],0.055,12,Vector3.RIGHT,1,4)
	# Защитная ручка вокруг панели.
	paint(GRAPHITE,0.47,0.57)
	path([Vector3(0.108,0.357,-0.710),Vector3(0.092,0.927,-0.792),Vector3(0.042,1.123,-0.841),
		Vector3(-0.031,1.129,-0.827),Vector3(-0.082,1.075,-0.613),Vector3(-0.090,0.894,-0.284)],0.024,12,Vector3.RIGHT,1,4)

func board() -> void:
	# Высокая двусторонняя вывеска видна из обоих концов пути.
	for x in [-0.584,0.988]:
		pipe(Vector3(x,0.346,0.643),Vector3(x,2.160,0.643),0.047,GRAPHITE)
		pipe(Vector3(x,0.360,0.643),Vector3(x,0.618,0.643),0.071,ZINC)
		sleeve_connector(Vector3(x,1.836,0.643),Vector3.UP,0.049)
		pipe(Vector3(x,1.898,0.643),Vector3(x,2.132,0.243),0.035,ZINC)
		pipe(Vector3(x,2.160,0.643),Vector3(x,2.150,0.243),0.034,ZINC)
	var center := Vector3(0.189,2.349,0.218)
	block(center,Vector3(1.970,0.489,0.155),GRAPHITE,0.050)
	for f in [FRONT,Basis.IDENTITY]:
		frame_box(center+f.z*0.079,Vector3(1.925,0.445,0.023),PETROL,0.017,f,LEMON)
		var words_pos: Vector3 = center+f.z*0.104+f.x*0.137
		words("ПЛАВИЛЬНЯ",words_pos,1.431,CREAM,f,0.62)
		drop(center+f.z*0.106-f.x*0.763,0.139,f,CYAN)
		for a in [-1,1]:
			for b in [-1,1]:
				screw(center+f.z*0.101+f.x*(a*0.919)+f.y*(b*0.174),f.z,0.012)
	# Козырёк, комья снега и парные габаритные фонари.
	block(center+Vector3.UP*0.250,Vector3(2.003,0.061,0.255),ENAMEL,0.022)
	block(center+Vector3.UP*0.289,Vector3(1.980,0.051,0.244),SNOW,0.024,Basis.IDENTITY,0,0.9)
	paint(SNOW,0.87)
	for j in 6:
		bulb(center+Vector3(-0.73+j*0.246,0.304,0.012*cos(j)),Vector3(0.216,0.027+0.011*cos(j*2.0),0.132),Basis.IDENTITY,10,5)
	for x in [-0.487,0.857]:
		var pos := Vector3(x,2.677,0.153)
		pipe(pos-Vector3.UP*0.080,pos,0.073,GRAPHITE,0.008,0.42,14)
		paint(LEMON,0.33,0.11,9,1.9)
		rod(pos,pos+Vector3.UP*0.112,0.059,0.051,0.013,16)
		pipe(pos+Vector3.UP*0.103,pos+Vector3.UP*0.122,0.057,ZINC,0.003,0.52,16)

func storage() -> void:
	# Открытая тара на стальных полозьях и cъёмная боковая панель.
	for x in [-0.62,0.62]:
		block(Vector3(x,0.057,0),Vector3(0.313,0.114,1.376),GRAPHITE,0.024)
		block(Vector3(x,0.133,0),Vector3(0.277,0.061,1.295),ZINC)
	block(Vector3(0,0.183,0),Vector3(1.699,0.138,1.344),PETROL,0.036)
	block(Vector3(0,0.223,0),Vector3(1.543,0.084,1.169),GRAPHITE,0.031)
	var rim := [
		loop(Vector3.UP*0.184,0.739,0.551,0,28),
		loop(Vector3.UP*0.282,0.756,0.580,0,28),
		loop(Vector3.UP*1.206,0.821,0.631,0,28),
		loop(Vector3.UP*1.292,0.821,0.631,0,28),
	]
	var inner := [
		loop(Vector3.UP*0.217,0.709,0.523,0,28),
		loop(Vector3.UP*1.294,0.776,0.581,0,28),
	]
	paint(SEAGREEN,0.46,0.26,4)
	skin(rim)
	paint(PETROL,0.60,0.23)
	skin(inner,-1.0)
	_cap(inner.front(),Vector3.UP)
	paint(ALLOY,0.41,0.63)
	skin([rim.back(),inner.back()],1)
	for side in [-1,1]:
		for z in [-0.582,0.582]:
			var p := Vector3(0.761*side,0.747,z)
			block(p,Vector3(0.131,1.166,0.122),GRAPHITE,0.017)
			for y in [0.237,1.206]:
				var q := Vector3(p.x,y,p.z)
				block(q,Vector3(0.190,0.184,0.185),ENAMEL,0.023)
				screw(q+Vector3.RIGHT*side*0.095,Vector3.RIGHT*side)
				screw(q+Vector3.BACK*signf(z)*0.093,Vector3.BACK*signf(z))
	for f in [FRONT,Basis.IDENTITY]:
		var c: Vector3 = f.z*0.611+Vector3.UP*0.773
		frame_box(c,Vector3(1.081,0.349,0.059),GRAPHITE,0.026,f,ZINC)
		snowflake(c+f.z*0.046-f.x*0.398,0.098,f,CYAN)
		words("КОНТЕЙНЕР",c+f.z*0.043+f.x*0.113,0.701,CREAM,f,0.33)
		hazard(f.z*0.606+Vector3.UP*0.291,Vector2(1.219,0.081),f,0.016,12)
		block(f.z*0.615+Vector3.UP*1.222,Vector3(1.624,0.105,0.092),PETROL,0.023,f)
		block(f.z*0.647+Vector3.UP*1.234,Vector3(1.304,0.037,0.055),LEMON,0.011,f)
		for j in [-1,1]:
			var p: Vector3 = c+f.x*0.589*j
			block(p,Vector3(0.128,1.013,0.096),ZINC,0.015,f,0.53)
			block(p+f.z*0.064,Vector3(0.137,0.193,0.044),ENAMEL,0.015,f)
			block(p+f.z*0.086,Vector3(0.080,0.116,0.026),GRAPHITE,0.012,f)
			screw(p+f.z*0.100,f.z,0.022)
	for f in [LEFT,RIGHT]:
		var c: Vector3 = f.z*0.807+Vector3.UP*0.792
		block(c,Vector3(0.590,0.342,0.068),PETROL,0.025,f)
		snowflake(c+f.z*0.043,0.149,f,CREAM)
		paint(LEMON,0.45,0.31)
		path([c+f*Vector3(-0.244,0.210,-0.014),c+f*Vector3(-0.231,0.290,0.055),
			c+f*Vector3(0.231,0.290,0.055),c+f*Vector3(0.244,0.210,-0.014)],0.020,9,f.x,1.0,3)
	var panel := Vector3(0,0.449,-0.622)
	block(panel,Vector3(0.579,0.109,0.048),GRAPHITE)
	paint(CYAN,0.40,0.18,30,0.38)
	box(panel+Vector3.FORWARD*0.025,Vector3(0.48,0.052,0.010),0.003)
	for f in [FRONT,Basis.IDENTITY]:
		var status:Vector3=f.z*.625+Vector3.UP*1.062
		block(status,Vector3(.405,.124,.048),GRAPHITE,.015,f)
		for i in 3:
			lamp(status+f.z*.029+f.x*((i-1)*.120),f,.035,CYAN,50+i,.62)
	packed_ice(Vector3.UP*0.240,Vector3(1.394,0.909,1.018),234)
