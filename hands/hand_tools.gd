extends "res://hands/forge.gd"
## Инструменты с ручным приводом. Начало координат в правом кулаке,
## продольная ось идёт от рукоятки к рабочей части.

const COAL := Color("#172a39")
const ONYX := Color("#273e4f")
const STEEL := Color("#91aab8")
const EDGE := Color("#e8f4fb")
const BOLT := Color("#667d89")
const GOLD := Color("#ffbe18")
const RED := Color("#d63828")
const TANGERINE := Color("#ff610d")
const LIGHT_ORANGE := Color("#ff8428")
const MARINE := Color("#008497")
const INDICATOR=11
const POINTER=12
const TRACE=13
const FAN=14
const CORD=15
const SOCKETS=[Vector3.ZERO,Vector3(0.,-.100,.004),Vector3.ZERO,Vector3(.034,-.095,.010)]

func build(id: int) -> ArrayMesh:
	match id:
		0: toy()
		1: scraper()
		2: spade()
		3: axe()
		4: pick()
	return mesh()

func coin(p: Vector3, r: float, aspect := 1.0, sides := 28, depth := 0.00029) -> void:
	rod(p-Vector3.BACK*depth,p,r,-1,0,sides,aspect)

func bolt(p: Vector3, r := 0.005) -> void:
	paint(COAL,0.44,0.5)
	coin(p,r*1.35,1,16,0.0016)
	paint(STEEL,0.30,0.76,4)
	coin(p+Vector3.BACK*0.0017,r,1,10,0.002)
	paint(ONYX,0.49,0.65)
	coin(p+Vector3.BACK*0.0019,r*0.52,1,6)

func grip_cap(y:float,radius:float,hue:Color,metallic:=false) -> void:
	# Небольшое углубление торца и шесть граней посадочного гнезда.
	var p:=Vector3.UP*y
	paint(hue,.56,.0 if not metallic else .31)
	torus(p,Vector3.UP,radius*.79,radius*.064,28,6)
	paint(hue.darkened(.24),.65,.0)
	rod(p,p-Vector3.UP*.00074,radius*.67,-1.,.00031,24)
	paint(hue.lightened(.09),.48,.06)
	rod(p-Vector3.UP*.0006,p-Vector3.UP*.00142,radius*.33,-1.,.00025,6)
	paint(ONYX if metallic else hue.darkened(.46),.57,.12)
	rod(p-Vector3.UP*.00136,p-Vector3.UP*.00153,radius*.143,-1.,0.,6)

func tether(id:int,hue:Color) -> void:
	# Плоская плетёная стропа. Положение свободного участка между
	# проушиной и манжетой вычисляется по фактическому положению запястья.
	var socket:Vector3=SOCKETS[id]
	paint(ONYX,.53,.43,4)
	torus(socket+Vector3.UP*.007,Vector3.BACK,.0073,.00163,19,7)
	var origin:=_v.size()
	var rings:=[]
	for i in 31:
		var ring:=PackedVector3Array()
		var t:=float(i)/30.
		for j in 8:
			var a:=TAU*float(j)/8.
			ring.append(socket+Vector3(cos(a)*.00235,-t*.115,sin(a)*.00179))
		rings.append(ring)
	paint(hue,.83,.0,CORD)
	skin(rings,-1.)
	for i in range(origin,_v.size()): _d[i].y=floori((i-origin)/8.)/30.

func toy() -> void:
	paint(GOLD,0.31)
	loft(Vector3.ZERO,[
		[-0.083,0.019,0.019],[-0.080,0.023,0.023],[-0.073,0.024,0.024],
		[-0.061,0.019,0.019],[-0.049,0.017,0.017,0,0,0.60],[0.040,0.016,0.016,0,0,0.62],
		[0.057,0.0175,0.0175,0,0,0.85],[0.070,0.018,0.018],[0.129,0.0165,0.0165],
		[0.148,0.019,0.019],[0.155,0.020,0.020],[0.176,0.018,0.018]],28)
	paint(Color("#ffda29"),0.36)
	for j in 3:
		torus(Vector3.UP*(0.066+0.009*j),Vector3.UP,0.01735,0.0015,28,8)
	paint(Color("#e74213"),0.37)
	rod(Vector3.UP*-0.084,Vector3.UP*-0.076,0.020,0.0245,0.0025,26)
	rod(Vector3.UP*0.142,Vector3.UP*0.154,0.022,0.0225,0.002,26)
	grip_cap(-.084,.019,Color("#ef5018"))
	paint(Color("#fed237"),.42)
	for s in [-1,1]:
		path([Vector3(s*.010,-.076,.019),Vector3(s*.009,-.064,.0167),
			Vector3(s*.007,-.048,.0154)], [.00043,.00064,.00034],6,Vector3.BACK)
		path([Vector3(s*.007,.097,.016),Vector3(s*.007,.118,.0153),
			Vector3(s*.007,.136,.0168)], [.00041,.00062,.00037],6,Vector3.BACK)
	paint(TANGERINE,0.31)
	loft(Vector3.ZERO,[
		[0.146,0.021,0.020],[0.149,0.0235,0.021],[0.167,0.024,0.020,0,-0.002],
		[0.182,0.029,0.019,0,-0.004],[0.201,0.042,0.015,0,-0.006],[0.225,0.051,0.011,0,-0.011],
		[0.238,0.044,0.006,0,-0.010]],26,0.82)
	# Упругий формованный совок с закруглёнными бортами.
	var sections := [
		[0.182,0.023,0.007,0.002,0.010],[0.188,0.042,0.007,0.005,0.015],
		[0.200,0.057,0.006,0.009,0.020],[0.214,0.065,0.005,0.009,0.023],
		[0.235,0.071,0.005,0.004,0.024],[0.259,0.076,0.005,0.000,0.024],
		[0.292,0.081,0.005,0.000,0.022],[0.319,0.085,0.005,-0.002,0.018],
		[0.340,0.086,0.006,-0.007,0.012],[0.353,0.084,0.007,-0.011,0.009],
		[0.360,0.078,0.009,-0.014,0.007],[0.363,0.070,0.010,-0.014,0.006],
	]
	var front := []
	var back := []
	var left := []
	var right := []
	for s in sections:
		var outer := PackedVector3Array()
		var inner := PackedVector3Array()
		for j in 33:
			var u := float(j)/16.0-1.0
			var p := Vector3(u*s[1],s[0]+s[3]*u*u,s[2]+s[4]*pow(absf(u),4.4))
			outer.append(p)
			inner.append(p-Vector3.BACK*0.0065)
		front.append(outer)
		back.append(inner)
		left.append(outer[0]-Vector3.BACK*0.0024)
		right.append(outer[-1]-Vector3.BACK*0.0024)
	skin(front,-1,false,[0.84,0.85,0.88,0.92,0.96,1,1,1,1,1,1,1])
	paint(Color("#f2500c"),0.35)
	skin(back,1,false)
	paint(LIGHT_ORANGE,0.30)
	var rail := left.duplicate()
	for j in range(1,32,2):
		rail.append(front.back()[j]-Vector3.BACK*0.0024)
	right.reverse()
	rail.append_array(right)
	path(rail,0.0048,12,Vector3.BACK,1.0,2)
	for sign_x in [-1,1]:
		var rib := []
		for j in range(1,10):
			rib.append(front[j][16+12*sign_x]-Vector3.BACK*0.0006)
		path(rib,[0.001,0.002,0.002,0.0022,0.0022,0.0022,0.0020,0.0019,0.0010],8)
	paint(Color("#c43c1c"),.43)
	coin(Vector3(0,.165,.0218),.0079,1.,22,.0043)
	paint(Color("#ffcd34"),.37)
	coin(Vector3(0,.165,.0236),.0064,1.,22,.0024)
	paint(Color("#f2941a"),.43)
	box(Vector3(0.,.165,.0236),Vector3(.0072,.0014,.00047),.00032,Basis(Vector3.BACK,.62))
	penguin(Vector3(0,0.274,0.008))

func penguin(p: Vector3) -> void:
	_group=SURFACE_VINYL
	# Фигурная виниловая наклейка. Никаких внешних картинок или шрифтов.
	paint(Color("#fff8cf"),0.38)
	coin(p,0.043,1.0,48,0.0033)
	paint(Color("#22bddd"),0.32)
	coin(p+Vector3.BACK*0.00028,0.0395,1.0,44)
	paint(Color.WHITE,0.4)
	for dot in [Vector3(-0.027,0.011,0.0006), Vector3(0.030,-0.009,0.0006),Vector3(-0.016,0.027,0.0006),Vector3(0.026,0.017,0.0006)]:
		coin(p+dot,0.0024,1.0,12)
	paint(COAL,0.33)
	coin(p+Vector3(0,-0.004,0.0009),0.0235,1.11,36)
	for s in [-1,1]:
		bulb(p+Vector3(s*0.022,-0.007,0.0009),Vector3(0.005,0.012,0.00035),Basis(Vector3.BACK,s*0.52),12,8)
	paint(Color("#fffce1"),0.42)
	coin(p+Vector3(0,-0.010,0.0012),0.0172,1.02,36)
	for s in [-1,1]:
		coin(p+Vector3(0.008*s,0.001,0.0013),0.0106,1.08,24)
		paint(COAL,0.34)
		coin(p+Vector3(0.009*s,0.0018,0.0016),0.003,1.30,18)
		paint(Color("#ff8862"),0.36)
		coin(p+Vector3(0.013*s,-0.004,0.0017),0.003,0.70,12)
		paint(Color("#fffce1"),0.38)
		coin(p+Vector3(0.009*s+0.00068,0.0033,0.0019),0.00093,1.0,10)
	paint(GOLD,0.35)
	plate(p+Vector3.BACK*0.0019,PackedVector2Array([Vector2(-0.006,0),Vector2(0,-0.006),Vector2(0.006,0),Vector2(0,0.0012)]),0.00034,0.0001)
	for s in [-1,1]:
		coin(p+Vector3(0.010*s,-0.027,0.0015),0.0075,0.53,18)
	paint(RED,0.34)
	coin(p+Vector3(-0.002,0.018,0.0019),0.0177,0.61,28)
	box(p+Vector3(0,0.0135,0.0021),Vector3(0.041,0.0075,0.0008),0.0035,Basis(Vector3.BACK,0.117))
	paint(Color("#fffddd"),0.4)
	coin(p+Vector3(-0.009,0.029,0.0024),0.0054,1.0,20)
	path([p+Vector3(-0.017,0.011,0.00265),p+Vector3(0.017,0.015,0.00265)],0.0008,6)

func scraper() -> void:
	# Рукоятка из прорезиненного полимера, сменный латунный нож с гребнем.
	paint(MARINE,0.38,0,4)
	loft(Vector3.ZERO,[[-0.091,0.016,0.014],[-0.088,0.022,0.018],[-0.077,0.023,0.019],
		[-0.064,0.018,0.016],[-0.054,0.017,0.016,0,0,0.78],[0.051,0.017,0.016,0,0,0.71],
		[0.066,0.019,0.018],[0.072,0.021,0.018],[0.078,0.021,0.018],[0.090,0.017,0.014],
		[0.119,0.015,0.012],[0.134,0.016,0.012],[0.155,0.023,0.012],[0.175,0.029,0.011]],20,0.79)
	paint(COAL,0.80,0,2)
	rod(Vector3.UP*-0.072,Vector3.UP*0.069,0.0188,0.019,0.003,20,0.957)
	for i in 12:
		torus(Vector3.UP*(-0.066+i*0.0116),Vector3.UP,0.0187,0.00155,24,7,0.95)
	paint(GOLD,0.34)
	rod(Vector3.UP*-0.085,Vector3.UP*-0.080,0.0252,-1,0.0007,22,0.86)
	rod(Vector3.UP*0.073,Vector3.UP*0.078,0.0230,-1,0.0008,22,0.91)
	paint(Color("#03536a"),0.38)
	loft(Vector3.ZERO,[
		[0.126,0.014,0.011],[0.143,0.022,0.012],[0.159,0.039,0.012],[0.177,0.073,0.012],
		[0.192,0.097,0.011],[0.200,0.105,0.011],[0.208,0.107,0.010],
		[0.237,0.107,0.008],[0.245,0.105,0.007]],32,0.40)
	for side in [-1,1]:
		paint(Color("#12afc1"),0.33)
		path([Vector3(side*0.009,0.119,0.006),Vector3(side*0.017,0.148,0.007),Vector3(side*0.038,0.170,0.009),
			Vector3(side*0.077,0.194,0.010),Vector3(side*0.094,0.209,0.010)], [0.0039,0.0043,0.0054,0.005,0.0042],10,Vector3.BACK,1.3,3)
	paint(MARINE,0.32)
	path([Vector3(0,0.102,0.002),Vector3(0,0.151,0.006),Vector3(0,0.188,0.007),Vector3(0,0.208,0.003)],
		[0.012,0.010,0.008,0.006],12,Vector3.BACK,1.4,2)
	paint(Color("#f4b24e"),0.31,0.74,4)
	plate(Vector3(0,0.250,0),PackedVector2Array([Vector2(-0.101,-0.015),Vector2(0.101,-0.015),
		Vector2(0.111,0.020),Vector2(0.110,0.024),Vector2(-0.110,0.024),Vector2(-0.111,0.020)]),0.006,0.0014)
	paint(Color("#ffed9d"),0.24,0.67,4)
	box(Vector3(0,0.271,0.0026),Vector3(0.221,0.005,0.0019),0.00088)
	# На латуни выгравированы сантиметровые деления. Линейку можно
	# приложить к сколу, чтобы прикинуть толщину корки.
	paint(Color("#5a3f24"),.58,.22)
	for g in range(-10,11):
		var depth:=.009 if g%5==0 else .0046
		box(Vector3(.010*g,.265-depth*.5,.00307),Vector3(.00096,depth,.00031),.00011)
	paint(COAL,0.58,0.16)
	box(Vector3(0,0.226,0.008),Vector3(0.217,0.037,0.014),0.007)
	paint(ONYX,0.47,0.28)
	box(Vector3(0,0.227,0.014),Vector3(0.205,0.027,0.006),0.003)
	for i in range(-5,6):
		var anchor := Vector3(0.013*i,0.242,0.012)
		paint(STEEL,0.29,0.69,4)
		box(anchor,Vector3(0.006,0.024,0.008),0.0026)
	for i in [-1,1]:
		bolt(Vector3(i*0.087,0.226,0.017),0.0065)
	paint(GOLD,0.43)
	for j in 3:
		box(Vector3(0.011*(j-1),0.218,0.017),Vector3(0.005,0.010,0.0015),0.0012,Basis(Vector3.BACK,-0.42))
	paint(COAL,0.62)
	rod(Vector3.UP*-.086,Vector3.UP*-.094,.012,-1.,.0018,18,.84)
	tether(1,Color("#d47732"))

func spade() -> void:
	# Снеговая лопата. Ковш не плоский — жёсткость дают боковые загибы и рёбра.
	paint(Color("#d5964d"),0.63,0,3)
	rod(Vector3.UP*-0.115,Vector3.UP*0.656,0.0175,0.0186,0.003,24)
	paint(ONYX,0.77,0,1)
	rod(Vector3.UP*-0.101,Vector3.UP*0.084,0.0215,0.0193,0.003,20)
	rod(Vector3.UP*0.219,Vector3.UP*0.383,0.0189,-1,0.003,22)
	for h in [-0.100,0.077,0.220,0.372]:
		paint(RED,0.44)
		rod(Vector3.UP*h,Vector3.UP*(h+0.009),0.0223,-1,0.002,24)
	paint(RED,0.43)
	rod(Vector3.UP*-0.117,Vector3.UP*-0.099,0.025,0.022,0.003,22)
	paint(COAL,0.62,0,2)
	rod(Vector3.UP*-0.122,Vector3.UP*-0.114,0.0245,-1,0.003,22)
	grip_cap(-.122,.0235,ONYX,true)
	paint(Color("#5e676a"),.54,.56,4)
	for y in [-.099,.080,.223,.376]:
		torus(Vector3.UP*y,Vector3.UP,.0223,.00088,23,6)
	paint(Color("#273847"),.81,.0,SURFACE_TWILL)
	for coil in 2:
		var wrap:=[]
		for j in 145:
			var angle:=j*TAU/18.
			var y:=(-.081 if coil==0 else .231)+.137*j/144.
			var rx:float=.0212-.0020*j/144. if coil==0 else .01872
			wrap.append(Vector3(rx*sin(angle),y,rx*cos(angle)))
		path(wrap,.00086,5,Vector3.UP)
	paint(BOLT,0.50,0.65,4)
	var inner := []
	var outer := []
	for j in 17:
		var row := PackedVector3Array()
		var second := PackedVector3Array()
		var t := float(j)/16
		for i in 57:
			var u := float(i-28)/28.0
			var edge := pow(absf(u),12)
			var groove := pow(maxf(0.0,cos(u*5.0*PI)),2.0)
			var p := Vector3((0.140+0.031*t)*u,0.534+0.282*t+0.008*absf(u)*(1-t),
				-0.021+0.031*t*t+edge*0.081*(1-t*t)+0.006*groove*sin(PI*t))
			row.append(p)
			second.append(p-Vector3.BACK*0.0047)
		inner.append(row)
		outer.append(second)
	paint(Color("#b1c6d1"),0.41,0.73,4)
	skin(inner,-1.0,false)
	paint(BOLT,0.44,0.68,4)
	skin(outer,1.0,false)
	for j in [0,56]:
		var rib := []
		for row in inner:
			rib.append(row[j])
		paint(RED,0.41,0.14)
		path(rib,0.0041,10,Vector3.BACK)
	paint(EDGE,0.26,0.75,4)
	path(Array(inner.front()),0.004,10,Vector3.UP)
	paint(ONYX,0.42,0.45,4)
	box(Vector3(0,0.799,0.009),Vector3(0.348,0.033,0.012),0.004,Basis(Vector3.RIGHT,0.16))
	paint(EDGE,0.24,0.71,4)
	box(Vector3(0,0.813,0.011),Vector3(0.345,0.008,0.012),0.002,Basis(Vector3.RIGHT,0.16))
	for j in 7:
		bolt(Vector3(0.052*(j-3),0.796,0.015),0.0038)
	paint(RED,0.44,0.24,4)
	loft(Vector3.ZERO,[[0.447,0.020,0.020],[0.449,0.022,0.022],[0.485,0.024,0.023],
		[0.530,0.035,0.025],[0.592,0.048,0.024],[0.647,0.051,0.022,0,-0.003],
		[0.681,0.040,0.019,0,-0.005],[0.705,0.028,0.015,0,-0.007],[0.726,0.008,0.009,0,-0.007]],24,0.70)
	paint(COAL,0.61,0.18)
	rod(Vector3.UP*0.448,Vector3.UP*0.461,0.0238,-1,0.0025,24)
	bolt(Vector3(0,0.484,0.023),0.0052)
	for x in [-0.030,0.030]:
		bolt(Vector3(x,0.61,0.0205),0.0049)
	bolt(Vector3(0,0.675,0.014),0.0049)

func axe() -> void:
	# Согнутое древко и зубчатый клюв ледоруба.
	paint(RED,0.33,0.32,4)
	path([Vector3(0.010,-0.101,0),Vector3(0,-0.053,0),Vector3(0,0.054,0),
		Vector3(0.014,0.145,0),Vector3(0.032,0.245,0),Vector3(0.026,0.307,0),Vector3(0.004,0.368,0)],
		[0.0175,0.0168,0.016,0.0165,0.018,0.019,0.022],20,Vector3.BACK,1.11,4,0.73)
	paint(COAL,0.79,0,2)
	path([Vector3(0.012,-0.105,0),Vector3(0.003,-0.075,0),Vector3(-0.001,-0.037,0),Vector3(0,0.048,0),
		Vector3(0.003,0.089,0),Vector3(0.009,0.121,0)],[0.020,0.0235,0.019,0.019,0.0235,0.018],20,Vector3.BACK,1.02,3)
	paint(ONYX,0.75,0,1)
	for i in 15:
		var y := 0.011*i-0.071
		torus(Vector3(0,y,0),Vector3.UP,0.0186,0.0018,20,7)
	paint(Color("#ff9821"),0.38,0.11)
	path([Vector3(0.001,0.104,0),Vector3(0.004,0.114,0),Vector3(0.006,0.120,0)],[0.022,0.022,0.021],18,Vector3.BACK,1.14,2)
	path([Vector3(-0.035,-0.061,0),Vector3(-0.007,-0.078,0),Vector3(0.012,-0.088,0),Vector3(0.028,-0.082,0)],
		[0.008,0.014,0.018,0.014],15,Vector3.BACK,1.18,3)
	paint(STEEL,0.26,0.68,4)
	rod(Vector3(0.009,-0.093,0),Vector3(0.021,-0.151,0),0.017,0.002,0.001,10)
	paint(ONYX,0.60,0.0,1)
	torus(Vector3(0.025,-0.089,0.009),Vector3.BACK,0.013,0.0026,22,9)
	tether(3,Color("#da5a2a"))
	# Армирующая вставка и контрастная насечка на металле.
	paint(Color("#ff8423"),0.28,0.31)
	path([Vector3(0.009,0.130,0.016),Vector3(0.026,0.192,0.017),Vector3(0.032,0.245,0.0175),
		Vector3(0.027,0.296,0.019)],[0.0009,0.0037,0.0039,0.0009],8,Vector3.BACK,1.25,3)
	for j in 3:
		paint(EDGE,0.32,0.12)
		box(Vector3(0.030,0.219+j*0.012,0.0193),Vector3(0.024,0.004,0.0014),0.001,Basis(Vector3.BACK,0.42))
	paint(ONYX,0.43,0.64,4)
	var blade := PackedVector2Array([
		Vector2(-0.216,0.304),Vector2(-0.200,0.323),Vector2(-0.171,0.351),Vector2(-0.135,0.373),
		Vector2(-0.098,0.385),Vector2(-0.049,0.391),Vector2(0.018,0.392),
		Vector2(0.041,0.378),Vector2(0.039,0.348),Vector2(-0.007,0.345),Vector2(-0.041,0.357),
		Vector2(-0.081,0.360),Vector2(-0.125,0.353),Vector2(-0.164,0.338),Vector2(-0.197,0.311)])
	plate(Vector3.ZERO,blade,0.018,0.0024)
	paint(STEEL,0.36,0.84,4)
	plate(Vector3.BACK*0.009, PackedVector2Array([Vector2(-0.216,0.304),Vector2(-0.200,0.323),
		Vector2(-0.171,0.351),Vector2(-0.135,0.373),Vector2(-0.098,0.385),Vector2(-0.050,0.391),
		Vector2(-0.030,0.391),Vector2(-0.060,0.383),Vector2(-0.119,0.369),Vector2(-0.166,0.345)]),0.0016,0.0004)
	for j in 8:
		var x := -0.181+j*0.014
		var y := 0.364 - pow(x+0.080,2.0)*3.1
		paint(STEEL if j<3 else BOLT,0.35,0.79,4)
		plate(Vector3(x,y,0),PackedVector2Array([Vector2(-0.010,0.008),Vector2(0.007,0.009),Vector2(0.006,-0.011)]),0.016,0.0009)
	paint(COAL,0.45,0.58,4)
	plate(Vector3(0.008,0.357,0),PackedVector2Array([Vector2(-0.034,0.029),Vector2(-0.011,0.037),
		Vector2(0.021,0.033),Vector2(0.047,-0.028),Vector2(0.036,-0.047),Vector2(0.007,-0.041)]),0.048,0.005)
	paint(BOLT,0.33,0.78,4)
	rod(Vector3(0.026,0.372,0),Vector3(0.079,0.377,0),0.017,0.021,0.002,10)
	paint(EDGE,0.29,0.82,4)
	rod(Vector3(0.074,0.376,0),Vector3(0.094,0.378,0),0.023,0.025,0.002,12)
	bolt(Vector3(0.003,0.370,0.024),0.0075)
	bolt(Vector3(0.026,0.335,0.024),0.0065)

func pick() -> void:
	# Тяжёлая кирка с ясенным топорищем, широкой пяткой и стальным клином.
	paint(Color("#bb743f"),0.65,0,3)
	loft(Vector3.ZERO,[[-0.175,0.020,0.017],[-0.164,0.024,0.018],[-0.131,0.021,0.018],
		[-0.096,0.0188,0.017],[0.075,0.018,0.017],[0.290,0.0185,0.017],[0.405,0.019,0.017],
		[0.527,0.025,0.020],[0.643,0.026,0.022],[0.700,0.031,0.022],[0.724,0.032,0.023],
		[0.73,0.028,0.019]],22,0.87)
	# Спираль ложится на кожаную втулку. Один лишь шнур оставил бы между
	# витками просветы, а у мизинца обмотка обрывалась бы раньше рукояти.
	paint(Color("#75422b"),.84,.0,SURFACE_LEATHER_GRAIN)
	rod(Vector3.UP*-.139,Vector3.UP*.082,.02275,.02265,.0025,32,.929)
	var wrap:=[]
	var seam:=[]
	for i in 294:
		var h:=i/17.
		var a:=h*TAU
		var point:=Vector3(-cos(a)*.0203,-.132+h*.012,sin(a)*.01854)
		wrap.append(point)
		seam.append(point+Vector3(-cos(a)*.00265,.0025,sin(a)*.00252))
	paint(Color("#a96135"),.76,.0,SURFACE_LEATHER_GRAIN)
	path(wrap,.00382,10,Vector3.UP,.93)
	paint(Color("#dd9950"),.8,.0,SURFACE_TWILL)
	path(seam,.00043,5,Vector3.UP)
	for y in [-0.150,0.073,0.250,0.393,0.504]:
		paint(MARINE,0.64,0,1)
		rod(Vector3.UP*y,Vector3.UP*(y+0.019),0.0233,0.0225,0.0023,17,0.93)
	paint(ONYX,0.62,0.28,4)
	rod(Vector3.UP*0.516,Vector3.UP*0.665,0.029,0.035,0.004,18,0.91)
	for h in [0.533,0.548,0.563,0.578]:
		paint(Color("#ef8029"),0.45)
		rod(Vector3.UP*h,Vector3.UP*(h+0.006),0.032,-1,0.001,15,0.94)
	paint(Color("#394e5d"),0.38,0.74,4)
	var outline := PackedVector2Array([Vector2(-0.327,0.569),Vector2(-0.278,0.617),Vector2(-0.210,0.653),
		Vector2(-0.120,0.685),Vector2(-0.057,0.701),Vector2(-0.041,0.717),Vector2(0.059,0.717),
		Vector2(0.083,0.698),Vector2(0.173,0.672),Vector2(0.238,0.641),Vector2(0.264,0.612),
		Vector2(0.238,0.593),Vector2(0.165,0.625),Vector2(0.084,0.645),Vector2(0.046,0.615),
		Vector2(-0.046,0.615),Vector2(-0.078,0.637),Vector2(-0.157,0.629),Vector2(-0.231,0.606),Vector2(-0.304,0.572)])
	plate(Vector3.ZERO,outline,0.044,0.006)
	paint(STEEL,0.32,0.87,4)
	plate(Vector3.BACK*0.020,PackedVector2Array([Vector2(-0.327,0.569),Vector2(-0.278,0.617),Vector2(-0.21,0.653),
		Vector2(-0.120,0.685),Vector2(-0.088,0.693),Vector2(-0.131,0.667),Vector2(-0.206,0.637),Vector2(-0.265,0.605)]),0.006,0.0016)
	path([Vector3(0.162,0.648,0),Vector3(0.220,0.623,0),Vector3(0.262,0.598,0)],
		[0.023,0.030,0.042],14,Vector3.BACK,0.60,3,0.48)
	paint(EDGE,0.30,0.68,4)
	rod(Vector3(0.253,0.603,0),Vector3(0.280,0.582,0),0.041,0.046,0.003,14,0.32,Vector3.BACK)
	paint(ONYX,0.43,0.63,4)
	box(Vector3(0,0.672,0),Vector3(0.107,0.115,0.073),0.012)
	paint(Color("#ff8c35"),0.47,0.26,4)
	box(Vector3(0,0.677,0.033),Vector3(0.078,0.086,0.012),0.006)
	bolt(Vector3(0,0.696,0.040),0.011)
	bolt(Vector3(0,0.657,0.040),0.011)
