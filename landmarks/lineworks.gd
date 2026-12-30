extends "res://landmarks/industry.gd"
## Надземные узлы и проходка. Передвижные кабины, колёса, проверочная
## тележка и вентилятор собираются отдельно от неподвижных конструкций.

const SPAN := 22.363
const JOURNEY := 17.98
const TROLLEY := Vector3(0.,11.636,1.455)
const HOIST := Vector3(0.,12.269,0.)
const FAN := Vector3(-.624,0.,0.)
const LAMP := Vector3(0.,12.448,0.)

func cableway() -> void:
	gondola(false)
	for s: int in [-1,1]:
		var station := Vector3(21.532*s,14.183,0.)
		g.box(station,Vector3(3.886,.52,5.23),SEA)
		g.box(station+Vector3.UP*.306,Vector3(3.98,.139,5.326),SNOW)
		g.box(station+Vector3(s*.61,2.398,0.),Vector3(2.423,4.072,4.412),CORAL)
		for t: int in [-1,1]:
			var face := station+Vector3(s*.5,1.995,t*2.232)
			g.box(face,Vector3(2.161,1.43,.081),CERAMIC)
			lit.box(face+Vector3.BACK*(t*.053),Vector3(1.949,1.214,.062),GLOW)
			g.box(face+Vector3.BACK*(t*.096),Vector3(.107,1.33,.092),STEEL)
			g.rod(station+Vector3(s*.832,-2.671,t*1.038),station+Vector3(-s*1.689,-.19,t*2.14),.21,STEEL)
			g.box(station+Vector3(-s*1.877,.932,t*1.819),Vector3(.131,1.383,.129),RED)
			g.rod(station+Vector3(-s*1.877,1.488,t*1.819),station+Vector3(.0,1.488,t*2.411),.072,GOLD)
			g.box(station+Vector3(-s*1.241,3.577,t*1.745),Vector3(.185,2.162,.183),STEEL)
			lit.box(station+Vector3(-s*1.241,2.524,t*1.754),Vector3(.23,.193,.288),LENS)
		pitched_roof(station+Vector3(s*.069,4.527,.0),2.186,2.771,.787,TEAL)
		for h in range(2,15,3):
			g.box(Vector3(s*SPAN,h,.0),Vector3(.437,.382,3.24-h*.111),CORAL)
		lit.drum(station+Vector3(0,5.694,0),.146,.409,Color("ff6846"),8)

func coach() -> void:
	# Начало координат кабины лежит на оси роликов.
	g.box(Vector3(0.,-2.67,0.),Vector3(2.879,.926,2.083),CORAL)
	g.box(Vector3(0.,-3.142,0.),Vector3(2.953,.146,2.084),IRON)
	g.box(Vector3(0.,-2.217,0.),Vector3(2.935,.139,2.129),CERAMIC)
	g.box(Vector3(0.,-1.583,0.),Vector3(2.761,1.167,1.966),SEA)
	g.box(Vector3(0.,-.993,0.),Vector3(3.09,.224,2.267),RED)
	g.box(Vector3(0.,-.843,0.),Vector3(3.113,.116,2.283),SNOW)
	for side: int in [-1,1]:
		lit.box(Vector3(0.,-1.647,side*.995),Vector3(2.543,.892,.047),GLOW)
		lit.box(Vector3(side*1.395,-1.647,0.),Vector3(.047,.897,1.699),GLOW)
		for q: int in [-1,1]:
			g.box(Vector3(.654*q,-1.592,side*1.033),Vector3(.093,1.16,.057),SEA)
			g.box(Vector3(1.376*q,-1.592,side*.994),Vector3(.136,1.169,.144),RED)
			g.rod(Vector3(q*.881,-.789,side*.54),Vector3(0.,-.109,side*.54),.108,STEEL)
		g.box(Vector3(side*1.422,-1.647,0.),Vector3(.082,1.17,.071),TEAL)
		lit.drum(Vector3(side*1.18,-3.228,0.),.112,.124,GLOW,8)
	sparkle(Vector3(0.,-2.673,1.092),.693,false)
	sparkle(Vector3(-1.466,-2.676,0.),.623)

func carrier() -> void:
	for side: int in [-1,1]:
		for q: int in [-1,1]:
			var p := Vector3(q*.432,.0,side*.54)
			g.tube(p-Vector3.BACK*.105,p+Vector3.BACK*.105,.126,.126,STEEL,12)
			g.tube(p-Vector3.BACK*.119,p+Vector3.BACK*.119,.07,.07,GOLD,8)
		g.box(Vector3(0.,.042,side*.72),Vector3(1.179,.197,.139),IRON)
		g.box(Vector3(0.,-.053,side*.627),Vector3(.196,.294,.314),STEEL)

func bridge_lights() -> void:
	# Каркас опирается на верхние пояса обоих бортов моста. Даже при
	# максимальном ходе люльки весь нижний габарит свободен для поезда.
	for s: int in [-1,1]:
		var x := 11.93*s
		for t: int in [-1,1]:
			var base := Vector3(x,6.196,t*1.163)
			g.box(base+Vector3.UP*3.449,Vector3(.499,6.909,.513),SEA)
			g.rod(base+Vector3.UP*1.749,Vector3(s*7.367,12.42,1.163*t),.313,TEAL)
			g.rod(base,base+Vector3(0.,6.732,-2.326*t),.164,STEEL)
			for i in 4:
				g.box(base+Vector3.UP*(.581+i*.391),Vector3(.532,.238,.562),GOLD)
			if s<0:
				continue
			for i in range(-5,5):
				var z := 2.337*i
				var p := Vector3(z,12.567,t*1.163)
				g.rod(p,p+Vector3(1.167,1.387,0.),.121,CORAL)
				g.rod(p+Vector3(1.167,1.387,0.),p+Vector3(2.337,0.,0.),.121,CORAL)
				g.box(p+Vector3(0.,.674,0.),Vector3(.132,1.442,.131),IRON)
				lit.drum(p+Vector3(1.167,-.313,0.),.162,.24,GLOW,7)
		for j in range(-4,5):
			var z := 6.34*j
			var low := Vector3(x,6.22,z)
			g.drum(low+Vector3.UP*.734,.087,1.57,IRON,7)
			g.drum(low+Vector3.UP*1.69,.211,.551,CORAL,8)
			lit.drum(low+Vector3.UP*1.69,.226,.399,GLOW if j%2==0 else LENS,8)
			g.drum(low+Vector3.UP*2.031,.295,.185,STEEL,8,.183)
			g.drum(low+Vector3.UP*2.142,.268,.127,SNOW,8,.057)
			if j==4:
				continue
			for i in 6:
				var a := i/6.
				var b := (i+1.)/6.
				var p := low+Vector3(0.,1.43-.69*sin(PI*a),6.34*a)
				var q := low+Vector3(0.,1.43-.69*sin(PI*b),6.34*b)
				g.rod(p,q,.039,IRON)
				if i>0:
					lit.ellipsoid(p-Vector3.UP*.058,Vector3(.079,.111,.079),GLOW,5,3)
		g.box(Vector3(0.,12.513,1.163*s),Vector3(24.61,.393,.451),SEA)
		g.box(Vector3(0.,13.946,1.163*s),Vector3(24.67,.268,.47),STEEL)
		g.box(Vector3(0.,14.119,1.163*s),Vector3(24.74,.116,.514),SNOW)
		g.box(Vector3(0.,12.201,1.42*s),Vector3(22.541,.139,.227),GOLD)
		g.box(Vector3(0.,13.095,1.537*s),Vector3(4.713,1.709,.147),IRON)
		g.box(Vector3(0.,13.101,1.633*s),Vector3(4.51,1.511,.079),TEAL)
		for j: int in [-1,1]:
			# Белые указатели по краям эмблемы.
			var p := Vector3(1.547*j,13.07,1.69*s)
			lit.rod(p,p+Vector3(.396*j,.421,0.),.125,GLOW)
			lit.rod(p,p+Vector3(.396*j,-.421,0.),.125,GLOW)
	sparkle(Vector3(0.,13.101,1.698),1.263,false)

func basket() -> void:
	g.box(Vector3.ZERO,Vector3(2.741,.473,.974),GOLD)
	g.box(Vector3(0.,-1.846,.0),Vector3(2.776,.476,1.297),CORAL)
	for s: int in [-1,1]:
		g.box(Vector3(0.,-.698,s*.571),Vector3(2.647,.088,.097),GOLD)
		g.box(Vector3(0.,-1.177,s*.571),Vector3(2.647,.054,.086),STEEL)
		for t: int in [-1,1]:
			var u := Vector3(1.219*s,-.929,t*.556)
			g.box(u,Vector3(.106,1.931,.112),STEEL)
			g.box(u+Vector3(.0,1.346,.0),Vector3(.457,.581,.178),IRON)
			lit.box(Vector3(.944*s,-2.079,.391*t),Vector3(.31,.123,.233),LENS)
	crate(Vector3(.416,-1.24,.0),Vector3(1.016,.677,.743),TEAL,false)
	g.drum(Vector3(-.764,-1.166,.0),.328,.932,STEEL,10)
	g.drum(Vector3(-.764,-1.017,.0),.339,.156,CERAMIC,10)

func mine() -> void:
	pithead(true)
	for s: int in [-1,1]:
		var z := 1.172*s
		g.box(Vector3(-.719,6.775,z),Vector3(.187,7.779,.157),TEAL)
		g.box(Vector3(-.814,6.751,z),Vector3(.047,7.707,.119),EDGE)
		for h: float in [3.53,7.429,10.36]:
			lit.box(Vector3(-1.623+h*.059,h,z),Vector3(.167,.44,.173),GLOW)
		for j in range(-2,3):
			g.box(Vector3(s*1.527,11.541,.864*j),Vector3(.069,1.118,.083),GOLD)
		g.box(Vector3(s*1.527,12.086,0.),Vector3(.082,.092,3.559),GOLD)
		g.box(Vector3(s*1.527,11.544,0.),Vector3(.064,.056,3.547),STEEL)
	g.box(Vector3(-1.572,1.54,.12),Vector3(.221,2.692,2.943),SEA)
	for i in 9:
		g.box(Vector3(-1.697,.433+i*.291,.118),Vector3(.168,.189,2.761),TEAL)
	for side: int in [-1,1]:
		g.box(Vector3(-1.741,1.544,.11+side*1.489),Vector3(.203,2.864,.214),STEEL)
		for k in 5:
			g.box(Vector3(-1.86,.409+k*.429,.11+side*1.491),Vector3(.078,.158,.231),GOLD,Basis(Vector3.RIGHT,.469))
	g.box(Vector3(-1.93,2.944,.115),Vector3(.619,.297,3.46),CORAL)
	lit.box(Vector3(-2.048,2.771,.11),Vector3(.254,.071,2.35),GLOW)
	cabin_window(Vector3(-2.036,1.987,3.651),1.723,1.015,CERAMIC)
	porch_light(Vector3(-2.363,2.719,2.288))
	g.box(Vector3(-1.791,10.703,0.),Vector3(.179,.857,3.79),SEA)
	g.box(Vector3(-1.831,11.201,0.),Vector3(.263,.171,3.89),SNOW)

func pulley() -> void:
	for s: int in [-1,1]:
		wheel(Vector3(s*.733,0.,0.),true,1.167,GOLD,8)
		g.box(Vector3(s*.733,.993,0.),Vector3(.293,.237,.248),CORAL)

func cage() -> void:
	g.box(Vector3(0.,.12,0.),Vector3(1.433,.275,1.985),CORAL)
	g.box(Vector3(0.,1.881,0.),Vector3(1.469,.257,2.117),GOLD)
	for t: int in [-1,1]:
		for s: int in [-1,1]:
			g.box(Vector3(s*.661,.963,t*.906),Vector3(.104,1.761,.12),IRON)
			g.box(Vector3(s*.752,.612,t*.934),Vector3(.14,.213,.22),EDGE)
			lit.box(Vector3(s*.651,1.669,t*.856),Vector3(.134,.226,.121),LENS)
		g.box(Vector3(t*.653,1.166,.0),Vector3(.085,.089,1.754),GOLD)
		g.rod(Vector3(t*.633,1.882,-.941),Vector3(t*.733,2.023,-1.161),.123,STEEL)
		g.drum(Vector3(t*.733,2.014,-1.161),.084,.241,IRON,7)
	crate(Vector3(-.12,.657,.21),Vector3(.824,.783,.978),CEDAR,false)
	gloss.tube(Vector3(.243,.25,-.586),Vector3(-.249,1.289,-.544),.374,.116,LENS,6)

func ventilation() -> void:
	g.box(Vector3(.413,.0,.0),Vector3(1.34,4.364,5.664),IRON)
	g.tube(Vector3(-.256,0,0),Vector3(-.508,0,0),2.191,2.108,TEAL,24)
	g.tube(Vector3(-.511,0,0),Vector3(-.518,0,0),1.863,1.863,Color("0a1926"),24)
	for j in 24:
		var a := TAU*j/24.
		var b := TAU*(j+1)/24.
		var p := Vector3(0,cos(a),sin(a))
		var q := Vector3(0,cos(b),sin(b))
		var u := Vector3(-.736,.0,.0)
		g.rod(u+p*1.932,u+q*1.932,.117,CORAL)
		g.rod(u+p*2.137,u+q*2.137,.095,EDGE)
		if j%2==0:
			g.box(u+p*2.03,Vector3(.245,.151,.157),GOLD,Basis(Vector3.RIGHT,a))
		if j%3==0:
			g.rod(Vector3(-.901,0.,0.),u+p*1.943,.046,STEEL)
	g.tube(Vector3(-.55,0.,0.),Vector3(-.967,0.,0.),.313,.236,STEEL,12)
	lit.tube(Vector3(-.97,0.,0.),Vector3(-.984,0.,0.),.164,.164,GLOW,12)
	for s: int in [-1,1]:
		g.box(Vector3(-.336,.0,s*2.525),Vector3(.527,4.513,.578),SEA)
		g.box(Vector3(-.586,0.,s*2.527),Vector3(.164,4.614,.223),IRON)
		for j in 6:
			lit.box(Vector3(-.681,-1.63+j*.634,s*2.531),Vector3(.099,.416,.258),LENS)
		for k in 2:
			var p := Vector3(-.452,-1.129+k*.86,s*2.794)
			var q := p+Vector3(.0,-.8,1.94*s)
			g.tube(p,q,.211,.211,STEEL,9)
			g.tube(q,q+Vector3.BACK*s*3.926,.211,.211,STEEL,9)
			for t in 4:
				var v := q+Vector3.BACK*s*1.222*t
				g.tube(v,v+Vector3.BACK*s*.146,.261,.261,GOLD if k else RED,8)
		g.box(Vector3(-.31,-.76,s*6.442),Vector3(.317,1.216,3.331),TEAL)
		for j in 3:
			var p := Vector3(-.507,-.749,s*(5.78+j*.775))
			lit.rod(p,p+Vector3(.0,.41,.327),.151,GLOW)
			lit.rod(p,p+Vector3(.0,-.41,.327),.151,GLOW)
	g.box(Vector3(-.375,2.249,.0),Vector3(.561,.585,2.896),IRON)
	lit.box(Vector3(-.618,2.249,.0),Vector3(.139,.246,2.619),LENS)

func impeller() -> void:
	for j in 9:
		var a := TAU*j/9.
		var r := Vector3(0,cos(a),sin(a))
		var q := Vector3(0,-r.z,r.y)
		var u := r*.252-q*.062
		var v := r*1.636-q*.223
		var w := r*1.762+q*.501
		var x := r*.342+q*.164
		g.quad(u,v,w,x,EDGE)
		g.quad(v,w,w+r*.073,v+r*.08,CORAL)
		g.rod(u+Vector3.LEFT*.046,r*1.598+q*.113+Vector3.LEFT*.046,.035,STEEL)
		g.box(r*1.552+q*.21,Vector3(.051,.141,.434),GOLD,Basis(Vector3.RIGHT,a))

func closed_lens() -> void:
	# Неисправная оптика закрыта тёмной металлической шторкой.
	g.drum(LAMP,.936,1.311,IRON,12)
	for j in range(-2,3):
		g.drum(LAMP+Vector3.UP*.241*j,.951,.064,STEEL,12)

func lighthouse() -> void:
	for i in 16:
		var a := TAU*i/16.
		var b := TAU*(i+1)/16.
		var u := Vector3(cos(a),0,sin(a))
		var v := Vector3(cos(b),0,sin(b))
		g.rod(u*1.744+Vector3.UP*11.18,v*1.744+Vector3.UP*11.18,.108,CORAL)
		g.rod(u*1.621+Vector3.UP*12.061,v*1.621+Vector3.UP*12.061,.086,GOLD)
		if i%2==0:
			lit.ellipsoid(Vector3.UP*10.91+u*1.681,Vector3.ONE*.147,LENS,7,3)
		if i%4==0:
			g.rod(u*1.675+Vector3.UP*10.89,u*2.41+Vector3.UP*11.827,.071,IRON)
			lit.drum(u*2.41+Vector3.UP*11.907,.136,.292,GLOW,8)
	for s: int in [-1,1]:
		var p := Vector3(-1.738,2.015,s*1.013)
		g.box(p,Vector3(.318,2.61,.185),CERAMIC)
		g.rod(p+Vector3(0.,1.34,0.),p+Vector3(-1.493,.03,0.),.108,TEAL)
	g.box(Vector3(-2.396,3.327,.0),Vector3(2.262,.193,2.63),SEA)
	g.box(Vector3(-2.396,3.511,.0),Vector3(2.332,.217,2.717),SNOW)
	lit.box(Vector3(-2.56,3.221,.0),Vector3(1.31,.154,1.755),GLOW)
	for i in 5:
		var y := 4.+i*1.334
		var r := 1.563-i*.11
		g.rod(Vector3(-r,y,-.248),Vector3(-r-.201,y+.117,.246),.061,IRON)
		lit.box(Vector3(-r-.205,y+.124,.224),Vector3(.177,.306,.174),LENS)

func optics() -> void:
	for s: int in [-1,1]:
		var offset := Vector3.BACK*s
		g.tube(offset*1.036,offset*1.436,.66,.577,GOLD,18)
		g.tube(offset*1.434,offset*1.523,.614,.614,TEAL,18)
		lit.tube(offset*1.52,offset*1.558,.513,.513,Color("fff6cf"),18)
		for j in 4:
			g.box(Vector3(.0,(-.315+j*.21),1.568*s),Vector3(.861,.026,.057),GOLD)
