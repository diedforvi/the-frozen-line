extends "res://hands/hand_tools.gd"
## Сменное оснащение крепится к рукоятке или манжете. Все варианты строятся
## в координатах исходной детали. Размеры в метрах.
const SHARP=0
const BRACE=1
const SIGHT=2
const HEATER=3
const CLAMP=4
const SCANNER=16
const GLOW_WIRE=17
const LOAD_LED=18
const SILVER=Color("#b7c8ce")
const COPPER=Color("#b97246")
const RUBBER=Color("#22272c")
const SEA=Color("#0e8391")
const GRASS=Color("#66ffac")
const CERAMIC=Color("#eee9db")
const ORANGE=Color("#eb581d")
const BLUE=Color("#0c3d55")
const CARGO=[0.,0.,0.,0.,0.,-.124,-.121,-.106,-.115,-.145]

static func count(slot:int,id:int) -> int:
	match slot:
		SHARP:return 3 if id in [0,1,3] else 0
		BRACE:return 3
		SIGHT:return 1
		HEATER:return 2 if id in [1,2] else 0
		CLAMP:return 3 if id<=5 else 0
	return 0

static func key(slot:int,id:int,level:int) -> String:
	if level<1 or level>count(slot,id): return ""
	if slot==BRACE: id=0
	if slot==CLAMP and id==4: id=2
	return "kit_%d_%d_%d"%[slot,id,level]

func construct(slot:int,id:int,level:int) -> ArrayMesh:
	if key(slot,id,level).is_empty(): return null
	match slot:
		SHARP:_edge(id,level)
		BRACE:_brace(level)
		SIGHT:_sight(id)
		HEATER:_heating(id,level)
		CLAMP:_clamp(id,level)
	return mesh()

func _metal(hue:Color,rough:=.35,metal:=.71) -> void:
	paint(hue,rough,metal,SURFACE_ENAMEL)

func _brace(level:int) -> void:
	# Низкий механический фиксатор поверх кожаного ремня. Поворот застёжки
	# привязан к рукаву, поэтому она не врезается в кисть при верхнем замахе.
	_group=64
	var frame:=Basis(Vector3.UP,-.13)*Basis(Vector3.RIGHT,.15)
	var p:=frame.z*.059+Vector3.UP*.033
	paint(RUBBER,.79,.0,2)
	box(p,Vector3(.059,.034,.010),.004,frame)
	_metal(ONYX,.53,.26)
	box(p+frame.z*.0037,Vector3(.053,.030,.011),.004,frame)
	_metal(ORANGE,.39,.27)
	box(p+frame.z*.008,Vector3(.050,.027,.006),.0023,frame)
	var dial:=p+frame.z*.011-frame.x*.007
	_metal(SILVER,.31,.76)
	rod(dial-frame.z*.001,dial+frame.z*.003,.0125,.0118,.0008,22)
	_metal(COAL,.38,.28)
	rod(dial+frame.z*.002,dial+frame.z*.0035,.0108,-1.,.0004,20)
	for j in 9:
		var angle:float=(.19+.078*j)*PI
		var ray:=frame.x*cos(angle)+frame.y*sin(angle)
		paint(CERAMIC if j>1 else ORANGE,.48,.07)
		rod(dial+ray*.0069+frame.z*.0037,dial+ray*.0095+frame.z*.0037,.00046,-1.,0.,5)
	for j in level:
		var a:=.67+j*.93
		var ray:=frame.x*cos(a)+frame.y*sin(a)
		paint(GRASS,.25,.07,LOAD_LED,.74)
		rod(dial-ray*.0047+frame.z*.00375,dial-ray*.0088+frame.z*.00375,.00106,-1.,.00016,7)
	var pin:=.71*PI-level*.44
	var hand:=frame.x*cos(pin)+frame.y*sin(pin)
	paint(GOLD,.3,.04)
	rod(dial+frame.z*.0046,dial+frame.z*.0046+hand*.0081,.00096,.0004,.0002,7)
	_metal(SILVER)
	rod(dial+frame.z*.0035,dial+frame.z*.0051,.0018,-1.,.0004,12)
	var side:=p+frame.x*.014+frame.z*.011
	_metal(RUBBER,.52,.11)
	box(side,Vector3(.013,.022,.0034),.0014,frame)
	for j in 3:
		paint(CERAMIC if j<level else ONYX,.39,.16)
		box(side+frame.y*(.006*(j-1))+frame.z*.0017,Vector3(.008,.003,.0014),.00057,frame,2)
	if level<2: return
	# Второй и третий уровни добавляют наружные тяги фиксатора.
	for j in range(level-1):
		var a:=float(2*j-1)
		var fulcrum:=p+frame.x*(.024*a)+frame.z*.0095
		_metal(SILVER)
		rod(fulcrum-frame.y*.014,fulcrum+frame.y*.014,.0021,-1.,.0004,10)
		for s in [-1,1]:
			var q:Vector3=fulcrum+frame.y*(s*.012)
			_metal(BLUE,.48,.37)
			rod(q-frame.y*.003,q+frame.y*.003,.0034,-1.,.0004,10)

func _clamp(id:int,level:int) -> void:
	# Соответствующее гнездо удлинённого хвата на древке или на рычаге.
	var p:Vector3=[Vector3(0.,.079,.0),Vector3(.0,.082,.0),Vector3(.0,.106,.0),
		Vector3(.011,.131,.0),Vector3(.0,.106,.0),Vector3(.0,-.071,.0)][id]
	var base_r:=.023 if id!=5 else .024
	var frame:=Basis(Vector3.BACK,-.146) if id==3 else Basis.IDENTITY
	var stem:=frame.y
	paint(RUBBER,.66,.05,2)
	rod(p-stem*.011,p+stem*.015,base_r,-1.,.0016,26)
	_metal(ONYX,.44,.49)
	rod(p-stem*.008,p+stem*.011,base_r+.001,-1.,.0010,26)
	for j in level:
		var center:=p+stem*((j-.5*(level-1))*.006)
		_metal(SILVER if j%2==0 else ORANGE,.32,.61)
		rod(center-stem*.00194,center+stem*.00194,base_r+.002,-1.,.00043,20)
	var box_pos:=p+frame.z*(base_r+.001)
	_metal(ORANGE,.38,.28)
	box(box_pos,Vector3(.022,.021,.008),.0023,frame)
	bolt(box_pos+frame.z*.004,.0046)

func _sight(id:int) -> void:
	# Компактный оптический модуль. Верхняя направляющая на механизированных
	# инструментах, боковой хомут на ручных.
	var powered:=id>=5
	var frame:=Basis.IDENTITY
	var p:=Vector3.ZERO
	if powered:
		var offset:Vector3=[Vector3(.054,.084,.085),Vector3(.067,.080,.092),
			Vector3(-.059,.121,.073),Vector3(.057,.065,.076),Vector3(.078,.147,.086)][id-5]
		p=Vector3.RIGHT*CARGO[id]+offset
		_metal(BOLT)
		box(p+Vector3.FORWARD*.023,Vector3(.029,.092,.047),.0042)
	else:
		var base:Vector3=[Vector3(0.,.119,.0),Vector3(0.,.122,.0),Vector3(0.,.414,.0),
			Vector3(.021,.182,.0),Vector3(0.,.447,.0)][id]
		if id==3: frame=Basis(Vector3.BACK,-.145)
		p=base+frame*Vector3(-.031,0.,.017)
		_metal(COAL,.48,.42)
		rod(base-frame.y*.011,base+frame.y*.011,.0215,-1.,.002,22)
		_metal(SEA,.39,.36)
		box((p+base)*.5,Vector3(.039,.023,.020),.004,frame)
		bolt(base+frame.z*.021,.0035)
	var r:=.017 if powered else .0128
	var length:=.099 if powered else .073
	var axis:=frame.y
	var rear:=p-axis*length*.5
	var front:=p+axis*length*.5
	paint(RUBBER,.67,.0,2)
	rod(rear,front,r,-1.,.0018,20)
	_metal(BLUE,.4,.43)
	rod(rear+axis*.009,front-axis*.016,r*1.04,-1.,.0018,14)
	_metal(SILVER)
	for q in [rear+axis*.013,front-axis*.017]:
		rod(q-axis*.0016,q+axis*.0016,r*1.079,-1.,.0006,18)
	_metal(ORANGE,.4,.31)
	rod(front-axis*.013,front-axis*.005,r*1.105,-1.,.0009,20)
	paint(GRASS,.19,.09,SCANNER,1.3)
	rod(front-axis*.001,front+axis*.0012,r*.60,-1.,.00068,18)
	torus(rear+axis*.0003,axis,r*.68,.00176,22,6)
	var gauge:=p+frame.z*(r*1.02)
	_metal(COAL,.35,.17)
	box(gauge,Vector3(.014,.028,.004),.0018,frame)
	paint(GRASS,.21,.03,SCANNER,1.5)
	box(gauge+frame.z*.0022,Vector3(.0043,.018,.0009),.00042,frame)
	_metal(BOLT,.47,.69)
	for i in 7:
		var theta:=i*TAU/7.
		var v:=frame.x*cos(theta)+frame.z*sin(theta)
		rod(rear+v*r,rear+axis*.008+v*r,.00138,-1.,.0003,8)

func _edge(id:int,level:int) -> void:
	# Накладки повторяют профиль режущей кромки, отступая от цели менее
	# чем на толщину режущей пластины. У лопатки остаётся открытой наклейка.
	if id==0:
		var rail:=[]
		for i in 25:
			var u:float=(i-12)/12.
			var lip:=Vector3(.080*u,.363-.016*u*u,.009+.006*pow(absf(u),4.4))
			rail.append(lip)
		_metal(BOLT,.42,.71)
		path(rail,.0053,10,Vector3.UP,.76,1)
		var trim:=[]
		for x in rail: trim.append(x+Vector3(.0,.0025,.0012))
		_metal(SILVER,.27,.87)
		path(trim,.0037,10,Vector3.BACK,.91)
		for side in [-1,1]:
			var start:=Vector3(.055*side,.348,.010)
			_metal(ONYX,.44,.49)
			box(start,Vector3(.017,.020,.006),.0025,Basis(Vector3.BACK,.22*side))
			bolt(start+Vector3.BACK*.003,.0036)
		if level>=2:
			_metal(CERAMIC,.38,.28)
			for j in 9:
				var v:=float(j-4)*.0098
				box(Vector3(v,.359-v*v*2.,.013),Vector3(.006,.009,.002),.00082,Basis(Vector3.BACK,-v*4.))
		if level>=3:
			for side in [-1,1]:
				_metal(COPPER)
				path([Vector3(side*.054,.350,.014),Vector3(side*.073,.337,.014),
					Vector3(side*.081,.314,.014),Vector3(side*.077,.283,.015)],
					[.0029,.0042,.0038,.0018],10,Vector3.BACK,1.,3)
	elif id==1:
		_metal(SILVER,.28,.84)
		box(Vector3(0.,.270,.005),Vector3(.220,.010,.0038),.0014)
		_metal(BOLT,.34,.66)
		box(Vector3(0.,.270,.007),Vector3(.212,.002,.001),.00045)
		for side in [-1,1]:
			var corner:=Vector3(.101*side,.255,.005)
			_metal(ONYX,.39,.66)
			box(corner,Vector3(.016,.038,.007),.0022)
			bolt(corner+Vector3.BACK*.0035,.0039)
			_metal(SILVER,.29,.80)
			for j in level:
				var p:=corner+Vector3(-.011*side*j,.013,.0035)
				box(p,Vector3(.006,.014,.002),.00085,Basis(Vector3.BACK,-.25*side))
		if level>=2:
			_metal(SEA,.37,.31)
			box(Vector3(.0,.241,.0175),Vector3(.151,.010,.002),.0009)
			for j in range(-4,5): bolt(Vector3(j*.016,.241,.0187),.0024)
		if level>=3:
			_metal(CERAMIC,.36,.19)
			for j in 11:
				box(Vector3((j-5)*.011,.272,.0077),Vector3(.008,.006,.002),.00086)
	else:
		_metal(SILVER,.28,.87)
		var top:=[Vector3(-.215,.305,.009),Vector3(-.183,.338,.010),Vector3(-.147,.366,.0105),
			Vector3(-.095,.385,.011),Vector3(-.044,.390,.011)]
		path(top,[.0015,.004,.0047,.0046,.0023],10,Vector3.BACK,.77,4)
		var inset:=PackedVector2Array([Vector2(-.147,.358),Vector2(-.089,.379),Vector2(-.048,.384),
			Vector2(-.045,.367),Vector2(-.095,.366)])
		_metal(SEA,.37,.32)
		plate(Vector3.BACK*.011,inset,.003,.00071)
		bolt(Vector3(-.065,.375,.013),.0035)
		if level>=2:
			_metal(SILVER,.33,.79)
			for j in 6:
				var x:float=-.152+j*.014
				var y:=.364-pow(x+.080,2.)*3.1
				var tooth:=PackedVector2Array([Vector2(-.009,.008),Vector2(.007,.009),Vector2(.006,-.013)])
				plate(Vector3(x,y,.0084),tooth,.0046,.00094)
		if level>=3:
			_metal(COPPER,.35,.62)
			path([Vector3(-.073,.377,.013),Vector3(-.044,.377,.014),Vector3(-.022,.377,.023),
				Vector3(-.012,.334,.025)],.0037,10,Vector3.BACK,1.,4)
			bolt(Vector3(-.013,.337,.024),.0045)
		_mark_level(Vector3(.013,.349,.025),level,.005)

func _mark_level(p:Vector3,level:int,step:float) -> void:
	paint(CERAMIC,.52,.06,SURFACE_VINYL)
	for j in level:
		box(p+Vector3.RIGHT*((j-.5*(level-1))*step),Vector3(.47*step,1.58*step,.0012),
			.00042,Basis(Vector3.BACK,-.33))

func _heating(id:int,level:int) -> void:
	# Керамическая колодка, медные выводы и одна или две нагревательные нити.
	var scraper:=id==1
	var frame:=Vector3(0.,.179,.021) if scraper else Vector3(0.,.587,.027)
	var width:=.050 if scraper else .075
	var height:=.034 if scraper else .070
	_metal(ONYX,.46,.31)
	box(frame-Vector3.BACK*.004,Vector3(width+.008,height+.006,.021),.005)
	_metal(CERAMIC,.41,.13)
	box(frame+Vector3.BACK*.004,Vector3(width,height,.011),.004)
	_metal(COAL,.51,.21)
	box(frame+Vector3.BACK*.009,Vector3(width*.77,height*.61,.006),.0024)
	for j in level:
		paint(Color("#ff7319"),.32,.08,GLOW_WIRE,.98)
		var y:=float(j-.5*(level-1))*.24*height
		box(frame+Vector3(.0,y,.012),Vector3(.51*width,.12*height,.0025),.0011)
	for sign_x in [-1,1]:
		var s:=float(sign_x)
		var origin:=frame+Vector3.RIGHT*(s*.41*width)
		var wire:=[]
		if scraper:
			wire=[origin,Vector3(.038*s,.186,.021),Vector3(.064*s,.191,.018),Vector3(.081*s,.202,.019)]
		else:
			wire=[origin,Vector3(.068*s,.623,.023),Vector3(.104*s,.676,.015),
				Vector3(.143*s,.739,.018),Vector3(.149*s,.776,.016)]
		_metal(COPPER,.38,.62)
		path(wire,.0031 if scraper else .0062,10,Vector3.BACK,1.,4)
		_metal(BOLT,.38,.61)
		rod(origin,origin+Vector3(s*.010,.0,.0),.0054 if scraper else .010,-1.,.0006,10)
		bolt(wire.back()+Vector3.BACK*.0015,.0038 if scraper else .0052)
	for j in level:
		var center:=Vector3(.0,.205-.007*j,.018) if scraper else Vector3(.0,.773-.013*j,.014)
		var extent:=.081 if scraper else .149
		_metal(COPPER,.39,.65)
		rod(center-Vector3.RIGHT*extent,center+Vector3.RIGHT*extent,.0034 if scraper else .0057,-1.,.0009,11)
		var filament:=center+Vector3.BACK*(.003 if scraper else .005)
		paint(Color("#ff8412"),.31,.04,GLOW_WIRE,.91)
		rod(filament-Vector3.RIGHT*extent*.96,filament+Vector3.RIGHT*extent*.96,
			.00154 if scraper else .00331,-1.,.00044,9)
