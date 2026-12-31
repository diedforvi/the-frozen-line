extends "res://hands/hand_tools.gd"
## Электромеханические инструменты. Неподвижная часть и ротор собираются
## независимо. Цветная шкала и индикаторы получают заряд в шейдере.

const COPPER := Color("#da723f")
const SKY := Color("#2fd4e0")
const ICE := Color("#90ffff")
const MINT := Color("#56ffbf")
const NIGHT := Color("#1a2442")
const MATTE := Color("#4c6372")
const TOP := Basis(Vector3.RIGHT,Vector3.DOWN,Vector3.FORWARD)

func machine(id: int, left: Vector3, pivot: Vector3) -> ArrayMesh:
	match id:
		5: hammer(left,pivot.x)
		6: auger(left,pivot.x)
		7: lance(left,pivot.x)
		8: resonator(left,pivot.x)
		9: mill(left,pivot.x)
	rear(id,pivot.x)
	return mesh()

func motion(id: int) -> ArrayMesh:
	_group=96
	match id:
		5: chisel()
		6: screw()
		7: plume()
		8: pulse()
		9: drum()
	return mesh()

func axle(x: float, y0: float, y1: float, r: float, end := -1.0, chamfer := 0.002, n := 28) -> void:
	rod(Vector3(x,y0,0),Vector3(x,y1,0),r,end,chamfer,n)

# Правая силовая скоба и передняя направляющая имеют разный наклон.
# Положения используются одновременно построителем железа и позой кистей.
# Система координат корпуса и точка удара от перестановки опор не меняются.
const HANDLE_STATIONS:=[
	[Vector3(.021,-.011,.010),1.25,Vector3(-.017,.014,.006),.92],
	[Vector3(.024,-.009,.013),1.06,Vector3(-.017,.0,.009),.33],
	[Vector3(.020,-.020,.012),1.33,Vector3(-.017,.0,.009),.12],
	[Vector3(.020,-.011,.016),1.19,Vector3(-.020,.0,.009),.39],
	[Vector3(.024,-.009,.015),.97,Vector3(-.020,.0,.011),.61],
]

static func handle(id:int,left:Vector3,side:int) -> Transform3D:
	var seat:Array=HANDLE_STATIONS[id-5]
	var offset:Vector3=seat[side*2]
	if side==1:offset+=left
	return Transform3D(Basis(Vector3.RIGHT,seat[side*2+1]),offset)

func grip(id:int,left:Vector3,center:float,color:Color,steel:=false) -> void:
	for hand in 2:
		var frame:=handle(id,left,hand)
		var inner:=Vector3.RIGHT if hand==1 else Vector3.LEFT
		var axis:=frame.basis.y
		var face:=frame.basis.z
		var root:=frame.origin
		paint(COAL,.76,.0,2)
		rod(root-axis*.069,root+axis*.069,.0186,-1.,.003,24)
		for j in 9:
			paint(ONYX,.71,.0,2)
			torus(root+axis*(j-4)*.014,axis,.0183,.0014,20,7)
		for side in [-1,1]:
			var bearing:Vector3=axis*side
			var collar:=root+bearing*.061
			var bend:=root+bearing*.089+inner*.025
			var lug:=root+bearing*.087+inner*.054
			var socket:=Vector3(center-inner.x*.025,root.y+bearing.y*.058,root.z+bearing.z*.023)
			# Цельная дуга, в том числе под перчаткой. Рукав выходит
			# с внешней стороны и не проходит сквозь заднюю перемычку.
			paint(color,.44,.42 if steel else .10,SURFACE_ENAMEL)
			path([collar,root+bearing*.079+inner*.004,bend,lug,socket],
				[.014,.016,.0164,.0154,.019],16,face,1.05,4,.78)
			paint(ONYX,.55,.13,2)
			rod(collar-bearing*.0068,collar+bearing*.007,.0219,-1.,.0019,22)
			paint(BOLT,.51,.65,4)
			rod(collar+bearing*.004,collar+bearing*.008,.0226,-1.,.0012,22)
			# У стыков хорошо видны поворотные втулки и шестигранники.
			var tangent:=(socket-lug).normalized()
			paint(ONYX,.6,.18,4)
			rod(lug-tangent*.004,lug+tangent*.006,.0195,-1.,.0016,18)
			paint(BOLT,.37,.77,4)
			rod(bend+face*.012,bend+face*.017,.0086,-1.,.0012,16)
			paint(ONYX,.48,.30)
			rod(bend+face*.016,bend+face*.0176,.0048,-1.,.0004,6)
		# Утопленный красный фиксатор и головка винта на каждой скобе.
		var stop:=root+axis*.081+inner*.007
		paint(ONYX,.59,.22,4)
		rod(stop+face*.012,stop+face*.018,.011,-1.,.0013,20)
		paint(RED,.36,.0,SURFACE_ENAMEL)
		rod(stop+face*.016,stop+face*.021,.0085,-1.,.0016,18)

func radiator(x: float, y: float, r: float, n: int, width := 0.015) -> void:
	paint(COAL,0.57,0.42,4)
	axle(x,y-0.007,y+n*width+0.003,r*0.86)
	paint(BOLT,0.36,0.76,4)
	for j in n:
		axle(x,y+j*width,y+j*width+width*0.44,r,-1,0.0015,24)

func gauge(pos: Vector3, r: float, tilt := -0.5) -> void:
	# Шкала обращена к глазам игрока. Мелкие деления выполнены геометрией.
	var f := Basis(Vector3.RIGHT,tilt)*TOP
	paint(COAL,0.52,0.55)
	rod(pos-f.y*r*0.45,pos+f.y*r*0.05,r,-1,0.0025,26)
	paint(EDGE,0.53,0.07,0,0.42)
	rod(pos+f.y*r*0.05,pos+f.y*r*0.08,r*0.87,-1,0.0004,26)
	paint(STEEL,0.28,0.85,4)
	torus(pos+f.y*r*0.056,f.y,r*0.93,r*0.087,30,8)
	for i in 15:
		var theta := (i/14.0-0.5)*4.12
		var axis := f*Vector3(sin(theta),0,-cos(theta))
		paint(RED if i>=11 else COAL,0.4)
		rod(pos+axis*r*(0.50 if i%2==0 else 0.62)+f.y*r*0.088,pos+axis*r*0.76+f.y*r*0.088,r*0.029,-1,0,6)
	paint(RED,0.34,.0,POINTER)
	rod(pos+f.y*r*0.108,pos+f.y*r*0.108+f*Vector3(0.32,0,-0.54)*r,r*0.065,r*0.033,0,8)
	paint(ONYX,0.39,0.55)
	rod(pos+f.y*r*0.094,pos+f.y*r*0.19,r*0.15,-1,0.0006,16)

func warning(pos: Vector3, n: int, hue := GOLD) -> void:
	paint(COAL,0.56,0.11)
	box(pos,Vector3(0.013*n+0.012,0.026,0.0035),0.0025)
	paint(hue,0.47,0.08)
	for i in n:
		box(pos+Vector3((i-(n-1)*0.5)*0.013,0,0.002),Vector3(0.0068,0.023,0.0015),0.00062,Basis(Vector3.BACK,-0.44))

func status(pos: Vector3, color: Color, count := 5) -> void:
	paint(COAL,0.57,0.14)
	box(pos,Vector3(count*0.011+0.012,0.027,0.008),0.0044)
	for j in count:
		paint(color if j<count-1 else RED,0.32,0.15,INDICATOR,.91*float(j)/float(count-1))
		box(pos+Vector3(0.011*(j-(count-1)*0.5),0.0,0.004),Vector3(0.007,0.017,0.0035),0.0014)

func hammer(left: Vector3, x: float) -> void:
	# Корпус вибромолота, центр массы у обеих рукояток.
	grip(5,left,x,GOLD)
	paint(COAL,0.62,0.16,4)
	box(Vector3(x,0.047,-0.006),Vector3(0.119,0.292,0.118),0.020)
	paint(GOLD,0.40,0.09,4)
	box(Vector3(x,0.063,0.0),Vector3(0.122,0.243,0.133),0.019)
	paint(ONYX,0.56,0.26,4)
	box(Vector3(x,-0.056,-0.001),Vector3(0.130,0.033,0.122),0.012)
	paint(COAL,0.43,0.31)
	box(Vector3(x,-0.019,0.062),Vector3(0.085,0.063,0.022),0.007)
	status(Vector3(x,-0.018,0.073),MINT)
	paint(ONYX,0.57,0.07)
	for j in 5:
		box(Vector3(x,0.040+0.013*j,0.0665),Vector3(0.072,0.0068,0.0024),0.0029)
	warning(Vector3(x,0.139,0.067),6)
	for side in [-1,1]:
		bolt(Vector3(x+0.044*side,0.116,0.0663))
		bolt(Vector3(x+0.044*side,0.027,0.0663))
		paint(STEEL,0.27,0.78,4)
		axle(x+side*0.040,0.146,0.289,0.009)
	paint(ONYX,0.49,0.66,4)
	axle(x,0.168,0.256,0.059,0.048,0.005,12)
	paint(GOLD,0.36,0.22,4)
	axle(x,0.196,0.210,0.060,-1,0.0025,16)
	radiator(x,0.231,0.051,6)
	paint(ONYX,0.51,0.58,4)
	axle(x,0.318,0.369,0.043,0.033,0.005,16)
	paint(GOLD,0.45,0.17)
	axle(x,0.342,0.366,0.042,0.039,0.003,18)
	paint(COAL,0.82,0,2)
	axle(x,0.360,0.444,0.026)
	for j in 6:
		torus(Vector3(x,0.368+0.012*j,0),Vector3.UP,0.028,0.0055,24,7)
	paint(BOLT,0.36,0.88,4)
	axle(x,0.436,0.468,0.035,0.031,0.003,16)
	paint(ONYX,0.68,0.10)
	path([Vector3(x-0.040,-0.090,-0.015),Vector3(x-0.054,-0.119,-0.036),Vector3(x-0.088,-0.103,-0.091),
		Vector3(x-0.092,0.037,-0.094),Vector3(x-0.044,0.157,-0.030)],0.009,10,Vector3.RIGHT,1,5)

func chisel() -> void:
	paint(STEEL,0.30,0.79,4)
	axle(0,-0.097,0.180,0.0167,0.014,0.001,10)
	paint(BOLT,0.39,0.79,4)
	axle(0,0.047,0.076,0.021,-1,0.003,10)
	paint(EDGE,0.24,0.83,4)
	loft(Vector3.ZERO,[[0.149,0.015,0.014],[0.173,0.016,0.014],[0.222,0.025,0.007],
		[0.247,0.028,0.004],[0.253,0.028,0.0012]],12,0.48)
	# Двухстворчатый башмак. В режиме трамбовки обе пластины ложатся
	# в плоскость резца. В обычном режиме прижимаются к шейке.
	for j in 2:
		var side:=float(j*2-1)
		var hinge:=Vector3(0.,.237,.013*side)
		paint(ONYX,.46,.74,4)
		rod(hinge-Vector3.RIGHT*.041,hinge+Vector3.RIGHT*.041,.010,-1.,.0016,14)
		paint(GOLD,.44,.28,4)
		for k in [-1,1]:
			var q:Vector3=hinge+Vector3.RIGHT*(.037*k)
			rod(q-Vector3.RIGHT*.004,q+Vector3.RIGHT*.004,.0118,-1.,.001,12)
		var tag:=19+j
		var center:=hinge+Vector3.BACK*(.039*side)
		paint(MATTE,.37,.71,tag)
		box(center,Vector3(.099,.017,.081),.004)
		paint(STEEL,.27,.76,tag)
		for k in range(-2,3):
			box(center+Vector3(.019*k,.011,.0),Vector3(.011,.008,.072),.002)
		paint(GOLD,.40,.23,tag)
		box(center+Vector3(0.,-.008,.034*side),Vector3(.095,.013,.012),.0022)
		paint(COAL,.51,.51,tag)
		for k in range(-1,2):
			box(center+Vector3(.032*k,-.011,.0),Vector3(.010,.009,.061),.0027)

func auger(left: Vector3, x: float) -> void:
	# Мотор с закрытым стартером, тягой заслонки и петлёй предохранителя.
	grip(6,left,x,MARINE)
	paint(ONYX,0.53,0.30,4)
	box(Vector3(x,0.059,-0.017),Vector3(0.114,0.286,0.110),0.023)
	paint(MARINE,0.38,0.16,4)
	box(Vector3(x,0.090,0.002),Vector3(0.144,0.195,0.158),0.027)
	paint(Color("#deeded"),0.49,0.19)
	box(Vector3(x,0.208,0),Vector3(0.126,0.072,0.123),0.022)
	paint(COAL,0.66,0.12)
	box(Vector3(x,0.010,0.037),Vector3(0.133,0.079,0.080),0.023)
	var top := Vector3(x,0.113,0.084)
	paint(ONYX,0.57,0.16,4)
	rod(top-Vector3.BACK*0.007,top+Vector3.BACK*0.004,0.058,-1,0.003,30)
	paint(BOLT,0.39,0.70,4)
	torus(top+Vector3.BACK*0.004,Vector3.BACK,0.051,0.002,32)
	paint(COAL,0.66,0.17,FAN)
	for j in 12:
		var a := j*TAU/12
		box(top+Vector3(cos(a)*0.032,sin(a)*0.032,0.005),Vector3(0.028,0.008,0.003),0.0026,Basis(Vector3.BACK,a+0.29))
	paint(RED,0.40,0.08)
	coin(top+Vector3.BACK*0.012,0.017,1.0,18,0.009)
	paint(Color("#fee7bc"),0.48,.0,FAN)
	box(top+Vector3.BACK*0.012,Vector3(0.026,0.005,0.002),0.002,Basis(Vector3.BACK,0.55))
	status(Vector3(x,0.008,0.077),SKY,4)
	paint(STEEL,0.31,0.78,4)
	path([Vector3(x+0.038,-0.076,0),Vector3(x+0.088,-0.010,0.039),Vector3(x+0.088,0.112,0.064),Vector3(x+0.040,0.235,0.016)],0.0057,10,Vector3.RIGHT,1,5)
	paint(MARINE,0.47,0.36,4)
	axle(x,0.212,0.300,0.054,0.035,0.004,16)
	radiator(x,0.243,0.055,4)
	paint(RED,0.42,0.27,4)
	axle(x,0.298,0.326,0.039,0.032,0.003,16)
	paint(COAL,0.45,0.51,4)
	axle(x,0.324,0.344,0.026)

func screw() -> void:
	# Два винтовых витка с разной окраской лицевой и обратной стороны.
	paint(STEEL,0.35,0.74,4)
	axle(0,-0.010,0.444,0.018,0.014)
	var upper := []
	var lower := []
	var edge := []
	for j in 148:
		var t := float(j)/147
		var angle := t*TAU*3.71
		var n := Vector3(cos(angle),0,sin(angle))
		var y := 0.017+t*0.408
		var r := 0.078*(1.0-0.26*t)*minf(1,0.37+t*15)*minf(1,0.30+(1.0-t)*8)
		var row := PackedVector3Array()
		var second := PackedVector3Array()
		for q in 7:
			var u := q/6.0
			var p := n*lerpf(0.014,r,u)+Vector3.UP*(y-0.004*u*u)
			row.append(p)
			second.append(p-Vector3.UP*0.0046)
		upper.append(row)
		lower.append(second)
		edge.append(row[-1]-Vector3.UP*0.0022)
	paint(Color("#2cbfd5"),0.32,0.39,4)
	skin(upper,1.0,false)
	paint(Color("#157c95"),0.38,0.35,4)
	skin(lower,-1.0,false)
	paint(EDGE,0.25,0.84,4)
	path(edge,0.0030,8,Vector3.UP)
	paint(BOLT,0.41,0.76,4)
	axle(0,0.412,0.449,0.023,0.026,0.0018,9)
	paint(EDGE,0.25,0.72,4)
	axle(0,0.443,0.490,0.024,0.002,0.001,7)
	# Раскрывающиеся подрезные ножи для широкой воронки.
	for j in 2:
		var side:=float(j*2-1)
		var hinge:=Vector3(.022*side,.433,.0)
		paint(ONYX,.45,.68,4)
		rod(hinge-Vector3.BACK*.015,hinge+Vector3.BACK*.015,.014,-1.,.0014,12)
		for s in [-1.,1.]:
			paint(TANGERINE,.39,.39,4)
			var p:Vector3=hinge+Vector3.BACK*.016*s
			rod(p-Vector3.BACK*.004,p+Vector3.BACK*.004,.008,-1.,.0012,8)
		var tag:=21+j
		paint(MARINE,.41,.42,tag)
		box(hinge+Vector3.RIGHT*(.045*side),Vector3(.094,.021,.015),.0032)
		paint(EDGE,.28,.81,tag)
		box(hinge+Vector3(.059*side,.012,.0),Vector3(.067,.009,.021),.0022,Basis(Vector3.RIGHT,.29))
		paint(RED,.46,.23,tag)
		box(hinge+Vector3(.075*side,-.004,.0),Vector3(.013,.023,.019),.0014)

func lance(left: Vector3, x: float) -> void:
	# Латунный теплообменник с медным контуром и стрелочным манометром.
	grip(7,left,x,COPPER,true)
	paint(ONYX,0.42,0.56,4)
	axle(x,-0.096,0.360,0.053,0.046,0.008)
	paint(COPPER,0.31,0.72,4)
	axle(x,-0.075,0.045,0.055,0.057,0.005)
	paint(Color("#fab450"),0.31,0.71,4)
	for h in [-0.070,0.029,0.105,0.225,0.322]:
		axle(x,h,h+0.013,0.061,-1,0.002,18)
	paint(MATTE,0.53,0.49,4)
	box(Vector3(x,0.006,0.043),Vector3(0.081,0.089,0.048),0.015)
	gauge(Vector3(x,-0.024,0.070),0.039,-0.88)
	paint(Color("#763227"),0.49,0.55,4)
	axle(x,0.068,0.349,0.051)
	paint(Color("#f48a3d"),0.34,0.69,4,0.21)
	var coil := []
	for i in 145:
		var theta := TAU*7.0*i/144.0
		coil.append(Vector3(x+cos(theta)*0.051,0.070+0.251*i/144.0,sin(theta)*0.051))
	path(coil,0.0075,10,Vector3.UP)
	paint(COAL,0.62,0.28)
	for side in [-1,1]:
		path([Vector3(x+side*0.024,-0.049,0.017),Vector3(x+side*0.055,0.037,0.039),
			Vector3(x+side*0.057,0.234,0.039),Vector3(x+side*0.029,0.403,0.012)],0.0092,12,Vector3.RIGHT,1,5)
	paint(GOLD,0.34,0.65,4)
	rod(Vector3(x,0.134,0.042),Vector3(x,0.134,0.078),0.012,-1,0.0015,16)
	paint(RED,0.44,0.09)
	torus(Vector3(x,0.134,0.079),Vector3.BACK,0.033,0.0058,26)
	for i in 3:
		var theta := TAU*i/3
		rod(Vector3(x,0.134,0.079),Vector3(x+0.033*cos(theta),0.134+0.033*sin(theta),0.079),0.0045,-1,0.001,8)
	bolt(Vector3(x,0.134,0.082),0.006)
	radiator(x,0.340,0.052,5)
	paint(COPPER,0.26,0.73,4)
	axle(x,0.412,0.503,0.038,0.026,0.004,18)
	paint(COAL,0.48,0.48,4)
	axle(x,0.500,0.601,0.031,0.038,0.003,18)
	paint(Color("#ffad43"),0.27,0.28,4,0.72)
	for h in [0.529,0.550,0.571]:
		axle(x,h,h+0.012,0.0385,-1,0.0015,18)
	paint(BOLT,0.35,0.74,4)
	axle(x,0.581,0.627,0.044,0.048,0.004,16)
	paint(COAL,0.52,0.48,4)
	axle(x,0.612,0.643,0.049,0.038,0.003,16)
	paint(Color("#ff922c"),0.21,0.15,0,1.3)
	axle(x,0.640,0.654,0.036,0.034,0.002,22)

func plume() -> void:
	# Узкая термоструя. Прицел остаётся видимым.
	paint(Color("#ff7729"),0.28,0.0,0,1.4)
	loft(Vector3.ZERO,[[0,0.028,0.028],[0.06,0.023,0.023],[0.12,0.015,0.016],
		[0.24,0.018,0.018],[0.40,0.012,0.012],[0.59,0.013,0.013],[0.74,0.011,0.011],[0.98,0.002,0.002]],16)
	paint(Color("#ffe789"),0.29,0.03,1,1.0)
	for j in 3:
		var points := []
		var radius := []
		for i in 24:
			var t := float(i)/23
			var a := t*TAU*1.6+j*TAU/3
			points.append(Vector3(sin(a)*(0.025-0.017*t),t,cos(a)*(0.025-0.017*t)))
			radius.append(0.004-0.0029*t)
		path(points,radius,6,Vector3.RIGHT)
	paint(Color("#d7eef6"),.93,.0,2,.56)
	loft(Vector3.ZERO,[[.731,.016,.018],[.858,.058,.062],[.914,.097,.083],
		[.963,.082,.067],[1.022,.113,.089],[1.071,.054,.062]],18,1.,Basis.IDENTITY,false)

func resonator(left: Vector3, x: float) -> void:
	# Три камертона и открытая резонансная камера.
	grip(8,left,x,NIGHT)
	paint(NIGHT,0.39,0.36,4)
	axle(x,-0.100,0.239,0.062,0.068,0.008,20)
	paint(EDGE,0.39,0.29,4)
	axle(x,-0.079,0.113,0.066,0.073,0.009,22)
	paint(MARINE,0.46,0.37,4)
	for h in [-0.067,0.077,0.182]:
		axle(x,h,h+0.014,0.074,-1,0.002,16)
	paint(ICE,0.28,0.17,0,0.94)
	axle(x,0.114,0.134,0.0665,-1,0.004,24)
	paint(NIGHT,0.45,0.25,4)
	box(Vector3(x,0.016,0.064),Vector3(0.090,0.107,0.022),0.009)
	# Осциллограмма на приборной панели.
	var points := []
	for i in 29:
		var t := float(i)/28
		points.append(Vector3(x+0.071*(t-0.5),0.032+0.020*sin(t*TAU*3.0)*sin(PI*t),0.077))
	paint(MINT,0.32,0,TRACE,0.9)
	path(points,0.00185,6,Vector3.BACK)
	status(Vector3(x,-0.012,0.075),ICE,5)
	paint(BOLT,0.35,0.84,4)
	axle(x,0.204,0.400,0.057,0.033,0.003,16)
	for j in 4:
		var h := 0.235+j*0.038
		paint(EDGE,0.42,0.22,4)
		axle(x,h,h+0.021,0.073-j*0.005,-1,0.004,22)
		paint(SKY,0.30,0.15,0,0.86)
		axle(x,h+0.021,h+0.030,0.061-j*0.005,-1,0.001,22)
	paint(NIGHT,0.38,0.33,4)
	axle(x,0.381,0.443,0.054,0.072,0.006,16)
	for i in 3:
		var a := PI/2.0+TAU*i/3
		var ray := Vector3(cos(a),0,sin(a))
		var pivot := Vector3.RIGHT*x
		paint(EDGE,0.37,0.43,4)
		path([pivot+Vector3.UP*0.394+ray*0.048,pivot+Vector3.UP*0.448+ray*0.084,
			pivot+Vector3.UP*0.601+ray*0.083,pivot+Vector3.UP*0.658+ray*0.064],
			[0.021,0.019,0.016,0.012],14,ray,1.13,3,0.48)
		paint(NIGHT,0.44,0.38,4)
		path([pivot+Vector3.UP*0.439+ray*0.095,pivot+Vector3.UP*0.519+ray*0.102,
			pivot+Vector3.UP*0.611+ray*0.092],0.008,10,ray,1.55,4,0.60)
		paint(SKY,0.30,0.21,0,0.96)
		bulb(pivot+Vector3.UP*0.659+ray*0.064,Vector3(0.015,0.017,0.015),Basis.IDENTITY,14,9)
	paint(MINT,0.36,0.16,0,1.16)
	torus(Vector3(x,0.541,0),Vector3.UP,0.078,0.006,34)
	paint(Color("#2dade3"),0.36,0.13,0,0.7)
	bulb(Vector3(x,0.495,0),Vector3(0.032,0.109,0.032),Basis.IDENTITY,18,14)

func pulse() -> void:
	paint(MINT,0.36,0.03,0,1.15)
	torus(Vector3.ZERO,Vector3.UP,0.098,0.0038,48,8)
	paint(SKY,0.31,0.11,0,0.64)
	torus(Vector3.UP*0.13,Vector3.UP,0.128,0.0018,40,6)
	for i in 8:
		var a := i*TAU/8
		var ray := Vector3(cos(a),0,sin(a))
		rod(ray*0.087+Vector3.UP*0.012,ray*0.052-Vector3.UP*0.085,0.0022,0.0007,0,6)
	var halo:=[]
	for r in [.072,.124]:
		var ring:=PackedVector3Array()
		for i in 48:
			var angle:=TAU*i/48.
			ring.append(Vector3(cos(angle)*r,.0,sin(angle)*r))
		halo.append(ring)
	paint(SKY,.81,.0,3,.52)
	skin(halo)

func mill(left: Vector3, x: float) -> void:
	# П-образная рама и редуктор с вынесенной парой боковых приводов.
	grip(9,left,x,RED)
	paint(COAL,0.55,0.29,4)
	box(Vector3(x,0.091,-0.021),Vector3(0.171,0.324,0.142),0.028)
	paint(RED,0.43,0.21,4)
	box(Vector3(x,0.104,0.018),Vector3(0.181,0.229,0.106),0.019)
	paint(ONYX,0.48,0.33,4)
	box(Vector3(x,0.053,0.067),Vector3(0.130,0.132,0.023),0.012)
	status(Vector3(x,0.020,0.079),MINT,7)
	paint(BOLT,0.42,0.70,4)
	for j in 4:
		box(Vector3(x,0.049+0.016*j,0.078),Vector3(0.096,0.007,0.005),0.002)
	warning(Vector3(x,0.166,0.072),9)
	for side in [-1,1]:
		var sign_x := float(side)
		var bar := x+sign_x*0.078
		paint(ONYX,0.59,0.27,4)
		box(Vector3(bar,0.166,0.0),Vector3(0.037,0.417,0.108),0.015)
		paint(STEEL,0.34,0.76,4)
		rod(Vector3(bar,-0.043,0.051),Vector3(bar,0.351,0.049),0.010,-1.0,0.003,16)
		paint(RED,0.45,0.17,4)
		var tip := x+sign_x*0.169
		path([Vector3(bar,0.262,0),Vector3(bar,0.336,0),Vector3(tip,0.411,0),Vector3(tip,0.560,0)],
			[0.034,0.038,0.025,0.022],16,Vector3.BACK,0.76,3,0.43)
		paint(BOLT,0.34,0.71,4)
		rod(Vector3(tip,0.557,0),Vector3(tip+sign_x*0.012,0.557,0),0.037,-1,0.003,14)
		paint(GOLD,0.40,0.25)
		box(Vector3(tip,0.469,0.025),Vector3(0.034,0.057,0.006),0.002)
		bolt(Vector3(tip,0.514,0.022),0.007)
		paint(COAL,0.68,0.09,2)
		path([Vector3(bar,0.167,0.022),Vector3(bar+sign_x*0.038,0.250,0.041),
			Vector3(bar+sign_x*0.052,0.338,0.059),Vector3(tip,0.465,0.013)],0.0069,10,Vector3.RIGHT,1,4)
	paint(ONYX,0.42,0.63,4)
	box(Vector3(x,0.350,-0.021),Vector3(0.296,0.101,0.071),0.017)
	# При снятии верхнего слоя щиток поворачивается над барабаном.
	paint(GOLD,0.48,0.24,23)
	box(Vector3(x,0.387,0.065),Vector3(0.331,0.098,0.024),0.008,Basis(Vector3.RIGHT,0.53))
	paint(COAL,0.45,0.33,23)
	box(Vector3(x,0.422,0.093),Vector3(0.335,0.015,0.008),0.003,Basis(Vector3.RIGHT,0.53))
	var lid:=Basis(Vector3.RIGHT,.53)
	for s in [-1,1]:
		var end:=Vector3(x+.159*s,.348,.040)
		paint(ONYX,.56,.47,4)
		rod(end-Vector3.RIGHT*.012,end+Vector3.RIGHT*.012,.017,-1.,.002,12)
		paint(RED,.52,.31,23)
		box(Vector3(x+.139*s,.387,.065)+lid.z*.012,Vector3(.018,.083,.012),.003,lid)
	for i in range(-4,5):
		var knot:=Vector3(x+.026*i,.387,.065)+lid.z*.0124
		paint(COAL,.56,.32,23)
		box(knot,Vector3(.011,.029,.002),.0008,lid*Basis(Vector3.BACK,.40))

func drum() -> void:
	paint(ONYX,0.39,0.66,4)
	rod(Vector3.LEFT*0.171,Vector3.RIGHT*0.171,0.055,-1,0.004,22)
	for j in 8:
		var x := (j-3.5)*0.038
		paint(RED if j%2==0 else BOLT,0.38,0.48,4)
		rod(Vector3.RIGHT*(x-0.015),Vector3.RIGHT*(x+0.015),0.078,-1,0.004,18)
		for k in 6:
			var a := TAU*k/6+j*0.245
			var b := Basis(Vector3.RIGHT,a)
			var n := b.y
			paint(MATTE,0.38,0.73,4)
			box(Vector3.RIGHT*x+n*0.089,Vector3(0.028,0.037,0.032),0.003,b)
			paint(EDGE,0.27,0.83,4)
			box(Vector3.RIGHT*x+n*0.108+b.z*0.005,Vector3(0.028,0.016,0.024),0.002,b*Basis(Vector3.RIGHT,0.34))

func terminal(center: Vector3, r: float, color: Color) -> void:
	# Фиксатор быстросъёмной батареи на тыльной стороне.
	paint(BOLT,0.36,0.75,4)
	rod(center+Vector3.UP*0.004,center-Vector3.UP*0.006,r,-1,0.0015,16)
	paint(COAL,0.48,0.18)
	rod(center-Vector3.UP*0.006,center-Vector3.UP*0.009,r*0.81,-1,0.0010,14)
	paint(color,0.37,0.16,4,0.35)
	rod(center-Vector3.UP*0.009,center-Vector3.UP*0.012,r*0.53,-1,0.0007,12)

func rear(id: int, x: float) -> void:
	var anchor: Vector3 = [Vector3(x,-0.099,-0.006),Vector3(x,-0.084,-0.017),Vector3(x,-0.096,0),
		Vector3(x,-0.10,0),Vector3(x,-0.071,-0.021)][id-5]
	var plane := Basis(Vector3.RIGHT,PI*0.5)
	match id:
		5:
			paint(GOLD,0.46,0.13,4)
			box(anchor+Vector3(0,0,0.010),Vector3(0.094,0.068,0.009),0.012,plane)
			paint(ONYX,0.62,0.35,4)
			for i in 4:
				box(anchor+Vector3(0,-0.005,0.020-0.009*i),Vector3(0.059,0.005,0.004),0.002,plane)
			for i in [-1,1]:
				terminal(anchor+Vector3(0.034*i,-0.004,0.030),0.0054,COAL)
			paint(MATTE,0.37,0.67)
			rod(anchor+Vector3(-0.041,0.015,-0.018),anchor+Vector3(-0.050,-0.018,-0.025),0.014,-1,0.002,12)
		6:
			paint(Color("#deeded"),0.43,0.25,4)
			box(anchor,Vector3(0.079,0.081,0.010),0.012,plane)
			paint(ONYX,0.61,0.34)
			rod(anchor,anchor-Vector3.UP*0.009,0.031,-1,0.002,16)
			paint(MARINE,0.40,0.25,4)
			torus(anchor-Vector3.UP*0.009,Vector3.UP,0.022,0.003,24,7)
			terminal(anchor-Vector3.UP*0.008,0.012,RED)
			for i in [-1,1]:
				terminal(anchor+Vector3(0.028*i,-0.006,0.030),0.0046,BOLT)
		7:
			paint(COPPER,0.31,0.68,4)
			torus(anchor+Vector3.UP*0.001,Vector3.UP,0.043,0.006,24,8)
			paint(Color("#e89a52"),0.35,0.63)
			rod(anchor,anchor-Vector3.UP*0.010,0.026,-1,0.001,8)
			terminal(anchor-Vector3.UP*0.009,0.021,TANGERINE)
			for i in 6:
				var a := i*TAU/6
				terminal(anchor+Vector3(cos(a)*0.043,-0.004,sin(a)*0.043),0.0036,STEEL)
		8:
			paint(EDGE,0.33,0.22,4)
			rod(anchor+Vector3.UP*0.004,anchor-Vector3.UP*0.006,0.048,-1,0.003,22)
			paint(NIGHT,0.38,0.25,4)
			rod(anchor-Vector3.UP*0.005,anchor-Vector3.UP*0.009,0.042,-1,0.0015,24)
			for h in [0.023,0.033]:
				paint(MINT,0.25,0.11,0,0.83)
				torus(anchor-Vector3.UP*0.009,Vector3.UP,h,0.0019,28,8)
			terminal(anchor-Vector3.UP*0.009,0.015,SKY)
		9:
			paint(RED,0.44,0.21,4)
			box(anchor,Vector3(0.130,0.100,0.013),0.011,plane)
			paint(MATTE,0.44,0.58,4)
			box(anchor-Vector3.UP*0.007,Vector3(0.102,0.070,0.008),0.006,plane)
			paint(COAL,0.58)
			for i in range(-3,4):
				box(anchor+Vector3(i*0.012,-0.012,0.001),Vector3(0.0075,0.051,0.003),0.003,plane)
			for side in [-1,1]:
				terminal(anchor+Vector3(0.053*side,-0.007,0.037),0.0057,BOLT)
				terminal(anchor+Vector3(0.053*side,-0.007,-0.037),0.0057,BOLT)
			paint(GOLD,0.38,0.23)
			box(anchor+Vector3(0,-0.012,0.043),Vector3(0.056,0.019,0.016),0.005,plane)
