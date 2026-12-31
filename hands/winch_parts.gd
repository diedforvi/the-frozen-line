extends "res://works/form.gd"
## Станина на плечевой лямке, сменные губки и наконечник каната.
## Детали рассчитаны в метрах. Узлы предназначены для офлайн-сборки.
const DARK=Color("#16242b")
const LEAD=Color("#547179")
const ORANGE=Color("#f05c1c")
const TWINE=Color("#ed922c")
const DUCK=Color("#367780")
const SOCK=Vector3(0.,.047,-.045)

func construct(key:String) -> ArrayMesh:
	# Этот набор разделяет материал с руками. Диапазон 64..95 не получает
	# отпечаток пальцев и налипание на рабочую кромку инструмента.
	_group=64
	match key:
		"frame":_frame()
		"drum":_drum()
		"claw":_claw()
		"shoe":_shoe()
		"chisel":_chisel()
		"pawl":_lock()
		"fairlead":_fairlead()
	return mesh()

func _frame() -> void:
	# Обе кромки, вставка, стежки и пряжка лежат в одной плоскости.
	# При широком поле зрения лента уходит вниз и за левый край экрана.
	var strap:=Basis(Vector3.BACK,-.39)*Basis(Vector3.RIGHT,-.31)
	var anchor:=Vector3(.0,-.076,.016)
	var base:=anchor-strap.y*.186
	paint(Color("#24343c"),.84,.0,SURFACE_TWILL)
	box(base,Vector3(.108,.408,.028),.009,strap)
	paint(DUCK,.79,.0,SURFACE_TWILL)
	box(base+strap.z*.014,Vector3(.076,.398,.006),.0025,strap)
	for edge in [-1,1]:
		paint(LEMON,.67,.0,SURFACE_TWILL)
		box(base+strap.x*.034*edge+strap.z*.017,Vector3(.002,.387,.0013),.0004,strap)
		paint(CREAM,.83,.0,SURFACE_TWILL)
		for j in 35:
			var stitch:=anchor+strap*Vector3(.0295*edge,-.008-.007*j,.0175)
			rod(stitch,stitch+strap.y*.0035,.00055,-1.,.0,5)
	var clasp:=anchor+strap*Vector3(.0,-.072,.020)
	block(clasp,Vector3(.092,.038,.010),DARK,.003,strap)
	block(clasp+strap.z*.005,Vector3(.087,.033,.007),ZINC,.002,strap,.63)
	block(clasp+strap.z*.01,Vector3(.071,.024,.004),DARK,.001,strap)
	block(clasp+strap.z*.013,Vector3(.056,.023,.004),ORANGE,.001,strap)
	for j in range(-2,3):
		block(clasp+strap*Vector3(j*.008,.0,.015),Vector3(.002,.016,.001),BURNT,.0004,strap)
	block(Vector3(.0,-.076,.018),Vector3(.119,.031,.053),DARK,.005)
	block(Vector3(.0,-.084,.044),Vector3(.107,.003,.003),ZINC,.0012)
	for x in [-.043,.043]:
		screw(Vector3(x,-.074,.044),Vector3.BACK,.0048)
	# Между боковыми щеками остаётся открытое окно барабана.
	block(Vector3(.0,-.013,-.035),Vector3(.098,.073,.023),GRAPHITE,.009)
	block(Vector3(.0,-.047,.001),Vector3(.128,.057,.086),DARK,.011)
	block(Vector3(.0,-.046,.009),Vector3(.130,.046,.078),ORANGE,.008)
	for sign_x in [-1.,1.]:
		var axis:Vector3=Vector3.RIGHT*sign_x
		block(axis*.051+Vector3(.0,-.006,-.013),Vector3(.022,.096,.091),BURNT,.009)
		pipe(axis*.041,axis*.066,.048,ORANGE,.0038,.31,28)
		pipe(axis*.064,axis*.069,.039,COVER,.002,.54,24)
		pipe(axis*.066,axis*.070,.031,GRAPHITE,.003,.48,18)
		pipe(axis*.069,axis*.073,.018,ALLOY,.0016,.76,10)
		pipe(axis*.071,axis*.075,.011,LEAD,.001,.79,6)
		var side:=RIGHT if sign_x>0. else LEFT
		stud_ring(axis*.069,side,.033,6,.003)
		paint(LEMON,.32,.28,4)
		torus(axis*.069,axis,.0235,.0015,28,5)
		# Накладки бортиков и канал возврата.
		var edge:=axis*.047
		pipe(edge+Vector3(.0,.002,.041),edge+Vector3(.0,.035,.017),.0064,DARK,.001)
		pipe(edge+Vector3(.0,.035,.017),edge+Vector3(.0,.053,-.034),.0064,ALLOY,.002)
		block(edge+Vector3(.0,.044,-.040),Vector3(.018,.035,.027),ORANGE,.004)
		screw(edge+Vector3(.0,.048,-.025),Vector3.BACK,.0048)
		screw(edge+Vector3(.0,-.058,.047),Vector3.BACK,.0047)
		pipe(edge+Vector3(.0,-.005,.046),edge+Vector3(.0,-.046,.046),.0046,DARK,.001)
	pipe(Vector3(-.051,.0,-.014)+SOCK,Vector3(.051,.0,-.014)+SOCK,.0088,ZINC,.002)
	pipe(Vector3(-.044,-.006,.009)+SOCK,Vector3(.044,-.006,.009)+SOCK,.0051,GRAPHITE,.001)
	# Гравировка на стальном щитке под катушкой.
	block(Vector3(.0,-.035,.045),Vector3(.106,.037,.014),DARK,.004)
	block(Vector3(.0,-.035,.052),Vector3(.098,.026,.004),PETROL,.0018)
	words("ЯКОРЬ",Vector3(.0,-.035,.0545),.067,CREAM,Basis.IDENTITY,.19)
	for x in [-.042,.042]:screw(Vector3(x,-.035,.0545),Vector3.BACK,.0029)
	hazard(Vector3(0.,-.058,.049),Vector2(.069,.008),Basis.IDENTITY,.0014,7)
	# Резиновая гарда разделяет катушку и панель.
	pipe(Vector3(-.046,-.016,.039),Vector3(.046,-.016,.039),.004,LEAD,.0015)
	for x in [-.039,.039]:
		pipe(Vector3(x-.004,-.016,.039),Vector3(x+.004,-.016,.039),.0065,ALLOY,.001)
	lamp(Vector3(-.052,.012,.046),Basis.IDENTITY,.0048,CYAN,4,1.18)

func _drum() -> void:
	pipe(Vector3(-.049,0.,0.),Vector3(.049,0.,0.),.0267,GRAPHITE,.0017,.44,24)
	for sign_x in [-1.,1.]:
		var axis:Vector3=Vector3.RIGHT*sign_x
		pipe(axis*.033,axis*.041,.0372,ALLOY,.0018,.77,24)
		paint(LEAD,.34,.65)
		torus(axis*.038,axis,.0347,.003,29,6)
		for n in 14:
			var frame:=Basis(Vector3.RIGHT,TAU*n/14)
			block(axis*.037+frame*Vector3(.0,.0,.037),Vector3(.008,.006,.003),
				LEMON if n%7==.0 else DARK,.0009,frame,.51)
	# Навивка в одиннадцать ручьёв. Марка из контрастной пряжи
	# заходит в канавку по винтовой линии, поэтому заметно вращение.
	var points:=[]
	var stripe:=[]
	for i in 11*19+1:
		var theta:=TAU*i/19.
		var axis:=Vector3(.0,sin(theta),cos(theta))
		var pos:=axis*.029+Vector3(-.032+.064*i/(11.*19.),.0,.0)
		points.append(pos)
		stripe.append(pos+axis*.00245+Vector3.RIGHT*.001)
	paint(TWINE,.66,.09,6)
	path(points,.0035,7,Vector3.RIGHT)
	paint(DARK,.63,.03,6)
	path(stripe,.00085,5,Vector3.RIGHT)
	for j in 4:
		var a:=TAU*j/4.
		var r:=Vector3(.0,sin(a),cos(a))*.0318
		paint(CREAM if j==0 else COVER,.58,.02,6)
		rod(r-Vector3.RIGHT*.027,r+Vector3.RIGHT*.027,.0015,-1,.0004,6)

func _lock() -> void:
	# Собачка страховочного тормоза на правой щеке барабана.
	block(Vector3(.053,.020,.045),Vector3(.023,.036,.016),DARK,.004)
	block(Vector3(.051,.022,.054),Vector3(.015,.028,.007),SEAGREEN,.002)
	var p:=Vector3(.051,.004,.046)
	pipe(p+Vector3.LEFT*.013,p+Vector3.RIGHT*.015,.006,ALLOY,.001,.81)
	screw(Vector3(.051,.013,.058),Vector3.BACK,.003)
	for j in 3:
		block(Vector3(.051,.021+.004*j,.058),Vector3(.010,.0019,.0015),CREAM,.0005)
	lamp(Vector3(.052,-.005,.047),Basis.IDENTITY,.0044,CYAN,4,1.1)

func _fairlead() -> void:
	# Заделка троса поворачивается в своей шаровой опоре.
	pipe(Vector3(.0,.0,-.002),Vector3(.0,.0,.023),.012,LEAD,.0017,.67,12)
	pipe(Vector3(.0,.0,.019),Vector3(.0,.0,.033),.0095,GRAPHITE,.0015,.33,10)
	pipe(Vector3(.0,.0,.029),Vector3(.0,.0,.034),.0094,LEMON,.0005,.24,10)
	paint(ALLOY,.28,.81)
	torus(Vector3(.0,.0,.006),Vector3.BACK,.012,.002,16,6)

func _claw() -> void:
	paint(ZINC,.37,.73,4)
	rod(Vector3(.0,.0,-.042),Vector3(.0,.0,.036),.002,.027,.0016,12)
	pipe(Vector3(.0,.0,.011),Vector3(.0,.0,.036),.044,DARK,.003,.58,16)
	pipe(Vector3(.0,.0,.033),Vector3(.0,.0,.069),.039,ORANGE,.004,.25,20)
	pipe(Vector3(.0,.0,.064),Vector3(.0,.0,.076),.033,ALLOY,.002,.8,14)
	pipe(Vector3(.0,.0,.073),Vector3(.0,.0,.089),.022,GRAPHITE,.001,.56,10)
	pipe(Vector3(.0,.0,.086),Vector3(.0,.0,.104),.016,LEAD,.002,.65,6)
	paint(LEMON,.32,.36,4,.09)
	torus(Vector3(.0,.0,.059),Vector3.BACK,.039,.0025,24,7)
	torus(Vector3(.0,.0,.079),Vector3.BACK,.021,.0029,16,5)
	for j in 3:
		var frame:=Basis(Vector3.BACK,TAU*j/3)
		var p:=frame*Vector3(.0,.047,.048)
		pipe(p-frame.x*.014,p+frame.x*.014,.0118,DARK,.002)
		# Кованый раскрытый зуб и короткая каленая вставка.
		var outline:=PackedVector2Array([Vector2(.052,.031),Vector2(.063,.048),
			Vector2(.043,.079),Vector2(-.008,.102),Vector2(-.017,.084),Vector2(.012,.068),Vector2(.018,.034)])
		paint(ALLOY,.34,.79)
		plate(Vector3.ZERO,outline,.022,.0028,frame*LEFT)
		paint(LEAD,.29,.84)
		rod(frame*Vector3(.0,.085,.016),frame*Vector3(.0,.098,-.019),.012,.003,.0014,8)
		block(frame*Vector3(.0,.060,.048),Vector3(.026,.040,.016),ORANGE,.0035,frame*Basis(Vector3.RIGHT,-.55))
		screw(frame*Vector3(.0,.049,.067),frame.z,.0046)
		lamp(frame*Vector3(.0,.025,.073),frame,.0036,LEMON,4,.74)

func _shoe() -> void:
	for j in 3:
		var frame:=Basis(Vector3.BACK,TAU*j/3.+PI/3.)
		var p:=frame*Vector3(.0,.071,.013)
		pipe(frame*Vector3(.0,.018,.024),p,.015,ALLOY,.002,.75,10)
		block(p,Vector3(.055,.042,.026),DARK,.004,frame)
		block(p+Vector3.BACK*.015,Vector3(.049,.035,.014),SEAGREEN,.004,frame)
		for x in [-.018,.018]:
			screw(p+frame*Vector3(x,.0,.022),frame.z,.0035)
		paint(CYAN,.31,.23,4,1.2)
		box(p+Vector3.BACK*.023,Vector3(.019,.007,.003),.001,frame)

func _chisel() -> void:
	paint(DARK,.41,.62)
	torus(Vector3(.0,.0,.057),Vector3.BACK,.041,.0041,20,6)
	pipe(Vector3(.0,.0,.083),Vector3(.0,.0,.095),.027,BRASS,.002,.72,12)
	for j in 3:
		var frame:=Basis(Vector3.BACK,TAU*j/3.+PI/3.)
		var p:=frame*Vector3(.0,.042,.034)
		pipe(p,p+Vector3.BACK*.034,.012,LEAD,.002,.7,10)
		pipe(p+Vector3.BACK*.022,p+Vector3.BACK*.047,.009,BRASS,.0015,.58,10)
		screw(p+Vector3.BACK*.047,frame.z,.0048)
