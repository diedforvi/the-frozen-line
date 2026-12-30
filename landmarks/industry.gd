extends "res://landmarks/model.gd"

func pithead(restored := false) -> void:
	# Копёр над бывшей шахтой. Вдоль рамы ещё тянется трос подъёмника.
	for sx: int in [-1,1]:
		for sz: int in [-1,1]:
			var foot := Vector3(1.81*sx,.04,1.708*sz)
			g.box(foot,Vector3(.746,.896,.746),STEEL)
			g.rod(foot,Vector3(.786*sx,11.631,.744*sz),.382,BEAM)
		g.rod(Vector3(sx*1.531,0,4.677),Vector3(sx*.875,10.48,.61),.393,PINE)
		for j in 3:
			var p := Vector3(sx*(1.71-j*.31),.69+j*3.48,0)
			var q := p+Vector3(-sx*.31,3.48,0)
			var half := 1.53-j*.305
			g.box(p,Vector3(.233,.276,half*2.39),PINE)
			if not restored or sx>0:
				g.rod(p+Vector3.BACK*half,q-Vector3.BACK*(half-.34),.145,RUST)
				g.rod(p-Vector3.BACK*half,q+Vector3.BACK*(half-.34),.15,STEEL)
		g.box(Vector3(sx*.78,11.147,0),Vector3(.381,.369,3.92),RED)
		if not restored:
			wheel(Vector3(sx*.733,12.269,0),true,1.167,RUST,8)
		g.rod(Vector3(sx*.733,.47,-1.161),Vector3(sx*.733,12.27,-1.161),.052,IRON)
		g.rod(Vector3(sx*.733,12.855,.976),Vector3(sx*.733,2.1,5.385),.051,IRON)
		for y: float in [4.23,7.61,10.86]:
			var d := 1.89-y*.09
			g.box(Vector3(0,y,d*sx),Vector3(2.*d+.22,.199,.244),STEEL)
			g.box(Vector3(0,y+.141,d*sx),Vector3(2.*d+.26,.103,.288),SNOW)
	g.box(Vector3(0,10.834,0),Vector3(3.42,.211,4.),BEAM)
	g.box(Vector3(0,10.981,0),Vector3(3.446,.13,4.026),SNOW)
	g.tube(Vector3(-1.24,12.27,0),Vector3(1.24,12.27,0),.142,.142,STEEL,8)
	for s: int in [-1,1]:
		g.box(Vector3(s*1.07,11.66,0),Vector3(.22,1.35,.248),IRON)
		g.rod(Vector3(s*1.07,12.27,0),Vector3(s*1.07,11.13,-1.31),.152,IRON)
	g.box(Vector3(0,1.39,.157),Vector3(2.812,2.799,2.648),IRON)
	for i in 12:
		g.box(Vector3(-1.44,.946+.032*(i%3),-1.071+.214*i),Vector3(.155,2.16+.213*(i%4),.207),PINE.darkened(.064*(i%4)))
	g.rod(Vector3(-1.577,.34,-1.13),Vector3(-1.577,2.3,1.36),.197,CEDAR)
	g.box(Vector3(.088,1.47,3.66),Vector3(3.916,3.11,3.481),Color("63433b"))
	for j in 15:
		var z := 2.05+j*.231
		var h := 2.777 + .12*(j%3)
		g.box(Vector3(-1.907,h*.5,z),Vector3(.13,h,.223),BEAM.lightened(.045*(j%3)))
	pitched_roof(Vector3(.088,3.,3.66),2.22,2.05,1.02,STEEL)
	g.box(Vector3(-1.984,1.98,3.636),Vector3(.045,1.22,1.93),IRON)
	if not restored:
		for j in 3:
			g.rod(Vector3(-2.039,1.476+j*.322,2.621),Vector3(-2.039,1.768+j*.39,4.638),.097,CEDAR,.22)
	for j in 4:
		ballast(Vector3(-1.+j*.819,.02,5.557),Vector3(.647,.45+.174*(j%2),.82),BEAM)

func ore_cart() -> void:
	for s: int in [-1,1]:
		g.box(Vector3(s*.414,.053,0),Vector3(.087,.115,4.17),IRON)
		g.box(Vector3(0,.29,s*.534),Vector3(1.22,.14,.204),IRON)
		for end: int in [-1,1]:
			wheel(Vector3(s*.476,.303,.568*end),true,.218,RUST,4)
	for k in 6:
		g.box(Vector3(0,.014,-1.913+.739*k),Vector3(1.44,.098,.173),BEAM)
	g.box(Vector3(0,.483,0),Vector3(1.031,.163,1.53),STEEL)
	for s: int in [-1,1]:
		g.box(Vector3(.563*s,.931,0),Vector3(.085,.927,1.836),RUST,Basis(Vector3.BACK,-.224*s))
		g.box(Vector3(0,.921,.844*s),Vector3(1.17,.927,.083),RED,Basis(Vector3.RIGHT,.29*s))
		g.box(Vector3(.638*s,1.373,0),Vector3(.112,.097,2.048),IRON)
		for j in range(-1,2):
			g.box(Vector3(.607*s,.94,j*.692),Vector3(.074,.92,.069),STEEL,Basis(Vector3.BACK,-.224*s))
		g.box(Vector3(.638*s,1.441,.072),Vector3(.142,.079,1.9),SNOW)
		g.box(Vector3(0,1.372,.981*s),Vector3(1.374,.11,.104),IRON)
	g.ellipsoid(Vector3(0,1.392,0),Vector3(.647,.263,.911),SNOW,10,5)
	for k in 7:
		var p := Vector3(sin(k*1.29)*.39,1.38,cos(k*2.78)*.598)
		gloss.tube(p,p+Vector3(-.129,.25+.114*(k%3),.062),.176,.062,GLACIER if k%2 else LENS,5)

func gondola(with_cabin := true) -> void:
	# Подвесная дорога пересекает путь высоко над крышей состава.
	for side: int in [-1,1]:
		var x := 22.363*side
		for z: int in [-1,1]:
			g.rod(Vector3(x,0,z*2.156),Vector3(x,18.64,z*.63),.347,STEEL)
			for j in 4:
				var p := Vector3(x,1.+j*4.22,z*(2.08-.36*j))
				var q := Vector3(x,5.22+j*4.22,-z*(1.72-.36*j))
				g.rod(p,q,.128,STEEL)
		g.box(Vector3(x,18.49,0),Vector3(.64,.453,3.374),CORAL)
		g.box(Vector3(x,18.753,0),Vector3(.67,.185,3.494),SNOW)
		for j in 21:
			var a := lerpf(-22.36,22.36,float(j)/21.0)
			var b := lerpf(-22.36,22.36,float(j+1)/21.0)
			g.rod(Vector3(a,16.23+.0049*a*a,side*.54),Vector3(b,16.23+.0049*b*b,side*.54),.056,IRON)
	if not with_cabin:
		return
	var cabin := Vector3(5.4,13.191,0)
	g.place(cabin)
	g.box(Vector3(0,.451,0),Vector3(2.77,.951,1.95),CORAL)
	g.box(Vector3(0,.917,0),Vector3(2.844,.142,2.03),CERAMIC)
	g.box(Vector3(0,1.48,0),Vector3(2.69,1.082,1.858),SEA)
	g.box(Vector3(0,2.023,0),Vector3(2.901,.204,2.116),BEAM)
	g.box(Vector3(0,2.185,0),Vector3(2.93,.208,2.172),SNOW)
	for side: int in [-1,1]:
		g.rod(Vector3(side*1.366,.89,.904),Vector3(side*1.366,2.06,.904),.103,RED)
		g.rod(Vector3(side*1.366,.89,-.904),Vector3(side*1.366,2.06,-.904),.103,RED)
		g.rod(Vector3(0,.89,side*.965),Vector3(0,2.06,side*.965),.074,RED)
		g.rod(Vector3(0,2.187,side*.54),Vector3(0,3.167,side*.54),.122,IRON)
		g.box(Vector3(0,3.169,side*.54),Vector3(1.121,.261,.225),STEEL)
		g.box(Vector3(0,3.297,side*.54),Vector3(1.17,.063,.239),SNOW)
	sparkle(Vector3(0,.463,.995),.651,false)
	g.place()

func portal() -> void:
	# Свод с каменными замками. Внутренний радиус оставляет свободным весь коридор.
	var count := 26
	var inner := 14.173
	var outer := 17.65
	for j in count:
		var a := PI * float(j)/count
		var b := PI * float(j+1)/count
		var left := Vector3(cos(a),sin(a),0)
		var right := Vector3(cos(b),sin(b),0)
		var face := Vector3.BACK * (.688+.042*(j%3))
		var tail := Vector3.FORWARD * 1.947
		var tone := STEEL.lightened(.043*(j%4))
		g.quad(left*inner+face,left*outer+face,right*outer+face,right*inner+face,tone)
		g.quad(left*inner+face,right*inner+face,right*inner+tail,left*inner+tail,IRON)
		g.quad(left*outer+tail,right*outer+tail,right*outer+face,left*outer+face,tone)
		g.rod(left*inner+face,right*inner+face,.383,IRON)
		g.rod(left*(inner+.633)+face,right*(inner+.633)+face,.136,CEDAR)
		g.rod(left*outer+face,right*outer+face,.416,STEEL)
		g.rod(left*(inner+.743)+face,left*(outer-.18)+face,.097,IRON)
		if j > 1 and j < count-2:
			g.rod(left*(outer+.25)+face*.12,right*(outer+.25)+face*.12,.441,SNOW,2.173)
		if j > 5 and j < count - 5 and j%2==0:
			for k in 4:
				var p := (left*inner).lerp(right*inner,.117+k*.218)+face
				gloss.tube(p, p+Vector3(0,-.487-.247*((k+j)%4),.072),.124,0.,LENS,6)
	for s: int in [-1,1]:
		for j in 4:
			var w := 17.85+j*2.9
			var h := 9.81-j*2.25
			g.box(Vector3(s*w,h*.5,-.563),Vector3(3.389,h,4.39),STEEL.lightened(.041*(j%2)))
			g.box(Vector3(s*w,h+.141,-.563),Vector3(3.471,.286,4.579),SNOW)
		g.box(Vector3(s*14.75,2.324,.98),Vector3(.88,4.89,.529),IRON)
		for j in 6:
			g.box(Vector3(s*14.75,.39+j*.68,1.278),Vector3(.81,.228,.094),GOLD,Basis(Vector3.BACK,-s*.426))
		lit.box(Vector3(s*14.75,4.196,1.276),Vector3(.621,.744,.142),GLOW)
	g.box(Vector3(0,15.92,.938),Vector3(3.816,2.701,.516),IRON)
	g.box(Vector3(0,15.92,1.211),Vector3(3.459,2.314,.112),SEA)
	g.box(Vector3(0,17.332,.912),Vector3(4.055,.248,.746),SNOW)
	g.box(Vector3(0,16.679,1.294),Vector3(1.407,.312,.11),CERAMIC)
	g.rod(Vector3(.594,16.58,1.307),Vector3(-.382,14.987,1.307),.307,CERAMIC)

func vent() -> void:
	g.box(Vector3(.516,0,0),Vector3(1.51,3.748,4.728),IRON)
	g.tube(Vector3(-.245,0,0),Vector3(-.45,0,0),1.867,1.831,STEEL,16)
	g.tube(Vector3(-.451,0,0),Vector3(-.468,0,0),1.63,1.639,Color("0c1e2b"),16)
	g.tube(Vector3(-.481,0,0),Vector3(-.738,0,0),.293,.266,STEEL,10)
	for j in 8:
		var angle := TAU*j/8.0
		var a := Vector3(0,cos(angle),sin(angle))
		var b := Vector3(0,-a.z,a.y)
		var p := Vector3(-.545,0,0)
		g.quad(p+a*.223-b*.073,p+a*1.381-b*.14,p+a*1.512+b*.31,p+a*.256+b*.086,STEEL)
		g.box(p+a*1.732,Vector3(.17,.088,.088),EDGE)
	for j in range(-4,5):
		var length := sqrt(1.562*1.562-.112*j*j)
		g.box(Vector3(-.762,0,.335*j),Vector3(.063,length*2,.052),EDGE)
	for s: int in [-1,1]:
		g.box(Vector3(-.318,0,2.133*s),Vector3(.216,3.899,.197),RUST)
		for j in range(-3,4):
			g.box(Vector3(-.42,j*.561,2.13*s),Vector3(.181,.143,.152),STEEL)
	g.box(Vector3(-.329,1.774,0),Vector3(.361,.296,2.028),IRON)
	lit.box(Vector3(-.521,1.779,0),Vector3(.094,.162,1.819),LENS)

func relay() -> void:
	g.box(Vector3(0,1.269,0),Vector3(.493,2.487,1.35),IRON)
	g.box(Vector3(-.273,1.449,0),Vector3(.132,1.981,1.214),TEAL)
	g.box(Vector3(-.345,1.752,0),Vector3(.077,.79,.933),STEEL)
	for j in 6:
		g.box(Vector3(-.397,1.466+j*.104,0),Vector3(.082,.043,.764),IRON)
	for j in 3:
		lit.box(Vector3(-.383,1.182,.243*j-.234),Vector3(.075,.106,.157),GLOW if j==0 else LENS)
	g.tube(Vector3(0,2.37,0),Vector3(0,3.511,0),.083,.083,EDGE,8)
	g.box(Vector3(0,3.571,0),Vector3(.437,.267,1.7),IRON)
	lit.box(Vector3(-.222,3.508,0),Vector3(.123,.14,1.554),GLOW)

func wind_cone() -> void:
	g.drum(Vector3.UP*2.02,.079,4.112,STEEL,8,.053)
	g.drum(Vector3.UP*.316,.176,.637,IRON,8,.109)
	g.drum(Vector3.UP*4.112,.127,.122,RED,8,.042)
	var start := Vector3(0,3.815,.418)
	for side: int in [-1,1]:
		g.rod(Vector3(0,3.99,0),start+Vector3.UP*.301*side,.025,IRON)
	for j in 6:
		var a := float(j)/6.
		var b := float(j+1)/6.
		var u := start+Vector3(.27*a,-.67*a*a,2.453*a)
		var v := start+Vector3(.27*b,-.67*b*b,2.453*b)
		g.tube(u,v,.323-.21*a,.323-.21*b,CORAL if j%2==0 else SNOW,9,false)
	g.tube(start,start+Vector3(0,0,.063),.329,.324,RED,9,false)

func chevron() -> void:
	g.box(Vector3(0,1.04,0),Vector3(.788,1.224,.229),IRON)
	for i in 3:
		g.box(Vector3(0,.659+i*.375,0),Vector3(.741,.181,.259),GOLD,Basis(Vector3.BACK,-.41))
	g.box(Vector3(0,1.694,0),Vector3(.87,.147,.297),SNOW)
	lit.box(Vector3(0,1.414,0),Vector3(.231,.094,.291),GLOW)

func joint() -> void:
	# Накладка в месте пересечения раскосов моста.
	g.box(Vector3.ZERO,Vector3(.094,.673,.581),STEEL)
	g.box(Vector3(-.011,.353,0),Vector3(.119,.067,.609),SNOW)
	g.box(Vector3(-.049,.016,0),Vector3(.031,.084,.638),RUST)
	for z: int in [-1,1]:
		for y: int in [-1,1]:
			g.box(Vector3(-.069,.207*y,.143*z),Vector3(.058,.093,.091),EDGE,Basis(Vector3.RIGHT,.32))

func gauge() -> void:
	g.box(Vector3(0,1.45,0),Vector3(.124,3.0,.151),BEAM)
	for j in 7:
		g.box(Vector3(0,.666+j*.311,0),Vector3(.141,.312,.174),CORAL if j%2==0 else SNOW)
	g.box(Vector3(0,2.811,0),Vector3(.195,.218,.193),IRON)
	lit.box(Vector3(0,2.8,0),Vector3(.207,.111,.204),GLOW)
	g.ellipsoid(Vector3(0,2.921,0),Vector3(.126,.095,.134),SNOW,6,3)
