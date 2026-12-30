extends "res://works/form.gd"
## Детали контура. Все размеры в метрах до подгонки к ширине кузова.
## Задняя стенка и приборная доска обращены в +Z, рабочее сопло в −Z.
const PARTS=["jacket","scale","pivot","valve","socket"]
const AMBER=Color("#efad52")
const IRON=Color("#4f696d")
const VERMILION=Color("#ec472a")

func construct(part:String) -> ArrayMesh:
	match part:
		"jacket":_jacket()
		"scale":_scale()
		"pivot":_pivot()
		"valve":_valve()
		"socket":_socket()
	return mesh()

func _loop(points:Array,thick:float,hue:Color,metal:=.55) -> void:
	paint(hue,.38,metal,4)
	path(points,thick,8,Vector3.RIGHT,1.,2)

func _rod(p:Vector3,axis:Vector3,length:float,r:float,hue:Color,vertices:=12,rim:=.002) -> void:
	pipe(p-axis*.5*length,p+axis*.5*length,r,hue,rim,.57,vertices)

func _connector(x:float,value:int) -> void:
	var start:=_d.size()
	var p:=Vector3(x,.012,.057)
	var color:Color=SEAGREEN if x<0. else ENAMEL
	_rod(p,Vector3.BACK,.08,.063,GRAPHITE,12,.003)
	_rod(p+Vector3.BACK*.045,Vector3.BACK,.053,.058,color,12,.005)
	_rod(p+Vector3.BACK*.072,Vector3.BACK,.029,.052,ALLOY,8,.002)
	_rod(p+Vector3.BACK*.077,Vector3.BACK,.031,.042,GASKET)
	_rod(p+Vector3.BACK*.079,Vector3.BACK,.031,.025,color)
	paint(BRASS,.43,.65)
	torus(p+Vector3.BACK*.066,Vector3.BACK,.056,.005,16,5)
	for side:float in [-1,1]:
		block(p+Vector3(side*.061,0,.062),Vector3(.013,.031,.042),BRASS,.002)
	mark(start,value)
	start=_d.size()
	for y:float in [-.054,.051]:
		_rod(p+Vector3(0,y,-.021),Vector3.RIGHT,.106,.011,ALLOY,8,.0006)
		_rod(p+Vector3(0,y,-.018),Vector3.RIGHT,.044,.014,color,8,.0006)
	mark(start,value+1)

func _radiator() -> void:
	# Коллектор имеет три секции с собственными пакетами тонких рёбер.
	for i in 3:
		var j:=_d.size()
		var p:=Vector3((i-1)*.172,-.127,.059)
		block(p,Vector3(.163,.051,.056),GASKET,.005)
		for n in 7:
			var q:=p+Vector3((n-3)*.022,0.,.004)
			block(q,Vector3(.009,.058,.068),ALLOY if n%2==0 else IRON,.0025)
		_rod(p+Vector3(0,0,.036),Vector3.RIGHT,.169,.005,COPPER,7,.0004)
		mark(j,60+i)

func _cells() -> void:
	for i in 3:
		var j:=_d.size()
		var p:=Vector3((i-1)*.196,.147,.079)
		for x:float in [-.061,.061]:
			block(p+Vector3(x,-.047,0.),Vector3(.018,.064,.041),GRAPHITE,.004)
		_rod(p,Vector3.RIGHT,.183,.053,IRON,14,.005)
		_rod(p,Vector3.RIGHT,.153,.056,COPPER,14,.004)
		_rod(p,Vector3.RIGHT,.124,.057,BURNT,14,.003)
		for x:float in [-.067,.067]:
			_rod(p+Vector3.RIGHT*x,Vector3.RIGHT,.015,.059,BRASS,14,.001)
		_rod(p+Vector3.UP*.057,Vector3.UP,.022,.022,GRAPHITE,6)
		_rod(p+Vector3.UP*.075,Vector3.UP,.019,.016,ALLOY,6)
		_rod(p+Vector3.UP*.083,Vector3.UP,.009,.029,VERMILION,10)
		block(p+Vector3(0,0,.052),Vector3(.109,.041,.013),GRAPHITE,.004)
		block(p+Vector3(0,0,.059),Vector3(.093,.019,.005),CYAN,.001)
		mark(j,63+i)

func _salt() -> void:
	var start:=_d.size()
	var p:=Vector3(-.334,.11,.08)
	_rod(p,Vector3.UP,.155,.031,PETROL,10)
	for side:float in [-1,1]:
		_rod(p+Vector3.UP*.083*side,Vector3.UP,.028,.041,BRASS,10,.003)
		_rod(p+Vector3.UP*.095*side,Vector3.UP,.012,.032,COVER,8)
		_rod(p+Vector3.RIGHT*.032*side,Vector3.UP,.161,.004,ALLOY,6,.0004)
	_rod(p+Vector3.UP*.108,Vector3.UP,.022,.017,ALLOY,6)
	mark(start,71)
	start=_d.size()
	_rod(p+Vector3.BACK*.002,Vector3.UP,.138,.032,Color("#819fa9"),14)
	mark(start,72)

func _flywheel() -> void:
	var start:=_d.size()
	var p:=Vector3(.332,.108,.073)
	_rod(p,Vector3.BACK,.046,.069,GRAPHITE,16,.003)
	paint(BRASS,.46,.65)
	torus(p+Vector3.BACK*.025,Vector3.BACK,.061,.009,18,6)
	_rod(p+Vector3.BACK*.055,Vector3.BACK,.025,.014,ALLOY,6,.001)
	mark(start,73)
	start=_d.size()
	for i in 6:
		var u:=Basis(Vector3.BACK,i*PI/3.)
		block(p+u*Vector3(0.,.031,.034),Vector3(.015,.043,.017),COPPER if i%2 else ENAMEL,.002,u*Basis(Vector3.BACK,-.24))
	_rod(p+Vector3.BACK*.041,Vector3.BACK,.019,.021,BRASS,12,.001)
	mark(start,74)

func _jacket() -> void:
	block(Vector3(0,-.013,.018),Vector3(.718,.183,.063),GRAPHITE,.017)
	block(Vector3(0,.003,.05),Vector3(.645,.146,.069),PETROL,.019)
	for side:float in [-1,1]:
		for x:float in [.266,.316]:
			block(Vector3(side*x,-.022,.032),Vector3(.033,.196,.098),ZINC,.006)
		for y:float in [-.068,.056]:
			screw(Vector3(side*.266,y,.085),Vector3.BACK,.010)
		# Дуги крепления к борту кузова.
		_loop([Vector3(side*.306,-.088,-.024),Vector3(side*.306,-.127,.052),
			Vector3(side*.369,-.127,.059),Vector3(side*.412,-.067,.048),
			Vector3(side*.412,.013,.024),Vector3(side*.312,.013,.03)],.022,COPPER)
		_rod(Vector3(side*.385,-.107,.058),Vector3(side*.58,.814,0.),.042,.028,GRAPHITE,8,.002)
	block(Vector3(0.,.005,.09),Vector3(.474,.12,.021),ZINC,.009)
	block(Vector3(0.,.006,.101),Vector3(.46,.101,.012),COVER,.005)
	words("ГЕЙЗЕР",Vector3(-.034,.009,.109),.311,CREAM,Basis.IDENTITY,.25)
	for side:float in [-1,1]:
		screw(Vector3(.21*side,.008,.113),Vector3.BACK,.007)
	_rod(Vector3(0,.077,.081),Vector3.RIGHT,.516,.013,BRASS)
	_rod(Vector3(0,-.077,.081),Vector3.RIGHT,.52,.014,COPPER)
	for x:float in [-.16,.16]:
		_rod(Vector3(x,.077,.081),Vector3.RIGHT,.028,.016,GASKET)
		_rod(Vector3(x,-.077,.081),Vector3.RIGHT,.028,.016,GASKET)
	lamp(Vector3(.161,.008,.111),Basis.IDENTITY,.024,AMBER,75,1.2)
	_radiator()
	_cells()
	_connector(-.413,66)
	_connector(.413,68)
	var j:=_d.size()
	_rod(Vector3(.261,.004,.094),Vector3.BACK,.038,.033,GASKET)
	_rod(Vector3(.261,.004,.115),Vector3.BACK,.013,.029,BRASS)
	_rod(Vector3(.261,.004,.124),Vector3.BACK,.012,.023,AMBER)
	mark(j,70)
	_salt()
	_flywheel()

func _scale() -> void:
	# Нижняя кромка защёлкивается за верхний кант штатного спидометра.
	block(Vector3(0.,0.,-.015),Vector3(.312,.067,.067),GRAPHITE,.009)
	block(Vector3(0.,0.,.017),Vector3(.301,.054,.013),COPPER,.005)
	block(Vector3(0.,0.,.021),Vector3(.295,.047,.012),GASKET,.004)
	words("ПАР",Vector3(-.102,0.,.028),.057,AMBER,Basis.IDENTITY,.8)
	for i in 10:
		var start:=_d.size()
		block(Vector3(-.057+.0187*i,.0,.028),Vector3(.015,.023,.004),AMBER,.001)
		mark(start,100+i)
	for x:float in [-.137,.137]:
		screw(Vector3(x,.0,.027),Vector3.BACK,.0038)
	for i in 3:
		var p:=Vector3(-.057+.08415*i,.016,.028)
		block(p,Vector3(.005,.003,.002),CREAM,.0005)
		block(p-Vector3.UP*.032,Vector3(.005,.003,.002),CREAM,.0005)

func _socket() -> void:
	# Фланец и байонет у подножия печи. Ось соединения — вдоль +Z.
	_rod(Vector3(0.,0.,.009),Vector3.BACK,.065,.116,GRAPHITE,16,.008)
	_rod(Vector3(0.,0.,.043),Vector3.BACK,.031,.111,BRASS,16,.004)
	for i in 6:
		var a:=TAU*i/6.
		screw(Vector3(cos(a)*.091,sin(a)*.091,.058),Vector3.BACK,.009)
	_rod(Vector3(0.,0.,.083),Vector3.BACK,.082,.071,ENAMEL,14,.004)
	_rod(Vector3(0.,0.,.123),Vector3.BACK,.031,.075,ALLOY,8,.003)
	_rod(Vector3(0.,0.,.15),Vector3.BACK,.034,.057,GRAPHITE,12,.003)
	var j:=_d.size()
	_rod(Vector3(0.,0.,.089),Vector3.BACK,.018,.074,AMBER,14,.003)
	mark(j,75)

func _pivot() -> void:
	# Низкая поворотная колонка на носовом обтекателе снегохода.
	_rod(Vector3(.0,-.167,0),Vector3.UP,.218,.024,GRAPHITE,12)
	_rod(Vector3(.0,-.132,0),Vector3.UP,.125,.027,ZINC,12)
	for side:float in [-1.,1.]:
		_rod(Vector3(0.,-.124+side*.057,0.),Vector3.UP,.012,.032,BRASS)
		block(Vector3(.053*side,-.027,0.),Vector3(.016,.095,.073),COVER,.008)
		_rod(Vector3(.062*side,.0,.0),Vector3.RIGHT,.015,.027,ALLOY,10)
		_rod(Vector3(.073*side,.0,.0),Vector3.RIGHT,.011,.016,BRASS,6)
	_rod(Vector3(0.,-.069,0.),Vector3.UP,.034,.079,GRAPHITE,16)
	_rod(Vector3(0.,-.076,0.),Vector3.UP,.012,.081,ENAMEL,16)
	_loop([Vector3(.118,-.274,.025),Vector3(.027,-.274,.025),
		Vector3(0.,-.237,0.),Vector3(.0,-.185,0.)],.026,COVER)
	_loop([Vector3(.107,-.263,.043),Vector3(.016,-.257,.047),
		Vector3(-.045,-.191,.046),Vector3(-.045,-.095,.035),
		Vector3(-.021,-.078,.017)],.013,COPPER)

func _valve() -> void:
	_rod(Vector3(.0,.0,.028),Vector3.FORWARD,.103,.043,GRAPHITE)
	_rod(Vector3(.0,.0,.078),Vector3.FORWARD,.029,.035,ALLOY,12)
	_rod(Vector3(.0,.0,.092),Vector3.FORWARD,.024,.021,BRASS,6)
	_rod(Vector3(.0,.0,-.092),Vector3.FORWARD,.155,.042,ENAMEL,14,.006)
	for i in 6:
		_rod(Vector3(.0,.0,-.026-.018*i),Vector3.FORWARD,.006,.046,IRON,14,.001)
	_rod(Vector3(.0,.0,-.138),Vector3.FORWARD,.026,.048,BRASS,14)
	_rod(Vector3(.0,.0,-.208),Vector3.FORWARD,.112,.031,GRAPHITE)
	for i in 3:
		_rod(Vector3(0,0,-.167-.033*i),Vector3.FORWARD,.011,.035,COPPER,12,.001)
	paint(ZINC,.36,.78)
	rod(Vector3(0,0,-.25),Vector3(0,0,-.317),.04,.023,.003,14)
	_rod(Vector3(0,0,-.319),Vector3.FORWARD,.018,.028,GRAPHITE)
	_rod(Vector3(0,0,-.327),Vector3.FORWARD,.009,.023,BRASS)
	_rod(Vector3(0,0,-.330),Vector3.FORWARD,.007,.016,GASKET)
	_loop([Vector3(.024,0.,.077),Vector3(.049,.01,.067),Vector3(.052,.026,-.018),
		Vector3(.05,.024,-.102),Vector3(.041,.0,-.149)],.007,ALLOY)
	var j:=_d.size()
	_rod(Vector3(.0,.0,.101),Vector3.FORWARD,.008,.016,AMBER,12,.0006)
	_rod(Vector3(.0,.0,-.250),Vector3.FORWARD,.008,.038,BRASS,14,.001)
	mark(j,76)
