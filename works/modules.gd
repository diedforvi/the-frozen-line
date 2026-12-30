extends "res://works/form.gd"
## Навесные детали. Каждый уровень собирается в одну общую для всех машин
## сетку. При переключении переиспользуется материал корпуса со всеми датчиками.
const DECK=2.708
const PITCH=.57
const SILL=1.332

static func key(kind:int,slot:int,level:int) -> String:
	return "module_%d_%d_%d"%[kind,slot,level]

static func limit(kind:int,slot:int) -> int:
	if slot==1: return 3 if kind>=3 else 0
	return 3 if kind==1 else 2

static func vessel(level:int,j:int) -> Vector3:
	return Vector3(.198+(.342*(2*j-1) if level==2 else 0.),DECK,.401)

static func height(kind:int,levels:Vector2i) -> float:
	var a:=maxi(0,levels.x)
	var b:=maxi(0,levels.y)
	match kind:
		0: return 3.717 if a else .0
		1: return SILL+PITCH*a+.065
		3: return maxf(1.165+_mast(a),.975+b*.153+.055)
		4: return 1.367+_mast(a)
		5: return .878+_mast(a)
	return .0

static func _mast(level:int) -> float:
	return [.0,.355,.49][level]

func construct(kind:int,slot:int,level:int) -> ArrayMesh:
	if level<1 or level>limit(kind,slot): return null
	match kind:
		0: _furnace(level)
		1: _racks(level)
		3,4,5:
			if slot==0:
				_antenna(kind,level)
			elif kind==3:
				_extended_hopper(level)
			else:
				_pods(kind,level)
	return mesh()

func _rib(a:Vector3,b:Vector3,r:float,hue:Color) -> void:
	pipe(a,b,r,hue,.0,.56,7)

func _furnace(level:int) -> void:
	# За вывеской проходит разгрузочная рама. Котлы стоят на ней, не
	# перекрывая табличку, основную трубу и открытый приёмный бункер.
	for s in [-1,1]:
		var x:float=.202+.918*s
		var bottom:=Vector3(.202+.786*s,1.927,.644)
		pipe(bottom,Vector3(x,2.069,.644),.042,GRAPHITE)
		pipe(Vector3(x,2.063,.644),Vector3(x,DECK,.644),.042,GRAPHITE)
		_rib(Vector3(x,2.426,.641),Vector3(.202+.786*s,DECK,.280),.029,ZINC)
		sleeve_connector(Vector3(x,2.505,.644),Vector3.UP,.044)
	block(Vector3(.198,DECK-.023,.477),Vector3(1.713,.092,.535),GRAPHITE,.026)
	block(Vector3(.198,DECK+.01,.477),Vector3(1.734,.039,.535),ZINC,.011)
	block(Vector3(.198,DECK-.018,.747),Vector3(1.51,.049,.015),LEMON,.006)
	# Общая обратка соединяет верхний коллектор с помпой у основания.
	paint(COPPER,.39,.66,4)
	path([Vector3(.090,1.50,.79),Vector3(.226,1.73,.79),Vector3(.957,1.73,.79),
		Vector3(1.122,1.903,.79),Vector3(1.122,2.645,.79),Vector3(1.004,2.874,.766),
		Vector3(.213,2.874,.766)],.039,12,Vector3.UP,1.,4)
	for y in [2.002,2.531]: sleeve_connector(Vector3(1.122,y,.79),Vector3.UP,.043)
	for j in level:
		var p:=vessel(level,j)
		var jacket:=SEAGREEN if j==0 else ENAMEL
		var lip:=ENAMEL if j==0 else SEAGREEN
		pipe(p+Vector3.UP*.021,p+Vector3.UP*.096,.248,GRAPHITE,.018,.58,24)
		paint(jacket,.45,.28,4)
		loft(p,[[.064,.217,.217],[.094,.268,.268],[.151,.276,.276],
			[.647,.276,.276],[.704,.265,.265],[.758,.224,.224],
			[.792,.166,.166],[.821,.096,.096],[.838,.053,.053]],24)
		for y in [.126,.651]:
			pipe(p+Vector3.UP*(y-.025),p+Vector3.UP*(y+.025),.291,GRAPHITE,.006,.56,24)
			pipe(p+Vector3.UP*(y-.013),p+Vector3.UP*(y+.013),.294,ALLOY,.004,.72,24)
		for y in [.206,.566]:
			pipe(p+Vector3.UP*(y-.023),p+Vector3.UP*(y+.023),.282,lip,.006,.33,24)
		var front:=p+Vector3(0.,.398,-.275)
		block(front,Vector3(.278,.244,.065),GRAPHITE,.030)
		block(front+Vector3.FORWARD*.032,Vector3(.226,.193,.026),PETROL,.015)
		for k in range(j+2):
			block(front+Vector3((k-.5*(j+1))*.054,.019,-.049),Vector3(.021,.095,.012),CREAM,.003)
		paint(LEMON,.28,.14,56,.61)
		box(front+Vector3(0.,-.061,-.049),Vector3(.140,.021,.015),.003)
		for s in [-1,1]:
			screw(front+Vector3(s*.121,.096,-.031),Vector3.FORWARD,.012)
		pipe(p+Vector3.UP*.799,p+Vector3.UP*.912,.061,BRASS,.010,.64,13)
		pipe(p+Vector3.UP*.892,p+Vector3.UP*.918,.084,GRAPHITE,.005,.51,16)
		paint(LEMON,.48,.26,55)
		rod(p+Vector3.UP*.922,p+Vector3.UP*.951,.091,.065,.008,16)
		pipe(p+Vector3(0.,.166,.259),p+Vector3(0.,.166,.335),.053,BRASS,.011)
		pipe(p+Vector3(0.,.166,.335),Vector3(.213,DECK+.166,.766),.046,COPPER,.006)
		dial(p+Vector3(.0,.417,.289),Basis.IDENTITY,.119,.62*j-.45)
		# Боковая мерная трубка, нижний и верхний латунные отводы.
		var side:=1. if j>0 else -1.
		for y in [.243,.545]:
			pipe(p+Vector3(.177*side,y,-.145),p+Vector3(.252*side,y,-.210),.028,BRASS,.003)
		pipe(p+Vector3(.247*side,.233,-.207),p+Vector3(.247*side,.551,-.207),.018,GRAPHITE)
		paint(CYAN,.22,.11,57,.44)
		rod(p+Vector3(.247*side,.254,-.207),p+Vector3(.247*side,.536,-.207),.020,-1.,.002,10)
		if level==1:
			paint(COPPER,.36,.71,4)
			for s in [-1.,1.]:
				path([p+Vector3(.264*s,.479,.054),p+Vector3(.438*s,.470,.083),
					p+Vector3(.515*s,.297,.102),p+Vector3(.565*s,.006,.105)],.031,10,Vector3.BACK,1.,4)

func _racks(level:int) -> void:
	# Открытые ярусы. Горизонтальные обвязки занимают место над прежним
	# бортиком. Через раскосы видна реальная высота очередного слоя льда.
	for x in [-.761,.761]:
		for z in [-.582,.582]:
			var p:=Vector3(x,SILL,z)
			block(p+Vector3.UP*(PITCH*level*.5-.015),Vector3(.108,PITCH*level+.072,.103),GRAPHITE,.012)
			block(p+Vector3.UP*(PITCH*level+.009),Vector3(.149,.061,.145),ENAMEL,.009)
			block(p+Vector3.UP*(PITCH*level+.047),Vector3(.143,.019,.137),SNOW,.008,Basis.IDENTITY,0.,.86)
	for j in level:
		var y:=SILL+j*PITCH
		var accent:=SEAGREEN if j%2==0 else PETROL
		block(Vector3(.0,y,.0),Vector3(1.638,.072,1.253),ZINC,.019)
		block(Vector3(.0,y+.024,.0),Vector3(1.592,.052,1.216),GRAPHITE,.012)
		for s in [-1.,1.]:
			var wall:=Vector3(s*.768,y,.0)
			_rib(wall+Vector3(.0,.041,-.51),wall+Vector3(.0,.49,.51),.019,ALLOY)
			_rib(wall+Vector3(.0,.041,.51),wall+Vector3(.0,.49,-.51),.019,ALLOY)
			block(wall+Vector3.UP*.263,Vector3(.051,.092,1.015),accent,.011)
			block(wall+Vector3.UP*.480,Vector3(.092,.127,1.109),SEAGREEN,.016)
			block(wall+Vector3.UP*.515,Vector3(.095,.023,.928),LEMON,.006)
			screw(wall+Vector3(.027*s,.263,.0),Vector3.RIGHT*s,.025)
		for f in [FRONT,Basis.IDENTITY]:
			var face:Vector3=Vector3.UP*y+f.z*.585
			block(face+Vector3.UP*.477,Vector3(1.531,.142,.077),accent,.017)
			block(face+Vector3.UP*.518+f.z*.041,Vector3(1.499,.024,.021),ZINC,.006)
			block(face+Vector3.UP*.155,Vector3(1.526,.111,.063),accent,.012)
			for x in [-.604,-.349,.349,.604]:
				var p:=face+Vector3(x,.281,.0)
				block(p+f.z*.009,Vector3(.044,.481,.064),COVER,.007,f)
				block(p+Vector3.UP*.147+f.z*.041,Vector3(.085,.108,.042),ENAMEL,.011,f)
				screw(p+Vector3.UP*.144+f.z*.068,f.z,.014)
			for x in [-.475,.475]:
				hazard(face+Vector3(x,.131,.0)+f.z*.038,Vector2(.188,.052),f,.009,3)
			var panel:Vector3=face+Vector3.UP*.458+f.z*.040
			block(panel,Vector3(.445,.123,.039),GRAPHITE,.019,f)
			for k in j+2:
				paint(CYAN,.35,.13,64+j,.68)
				box(panel+f.x*((k-.5*(j+1))*.081)+f.z*.024,Vector3(.054,.048,.015),.005,f,1)
		var begin:=_v.size()
		packed_ice(Vector3.UP*(y+.045),Vector3(1.309,.329,.861),592+j)
		mark(begin,60+j)
	var top:=SILL+PITCH*level
	for z in [-.586,.586]:
		block(Vector3(.0,top-.026,z),Vector3(1.48,.074,.115),PETROL,.017)
		block(Vector3(.0,top+.011,z),Vector3(1.385,.018,.104),SNOW,.008,Basis.IDENTITY,.0,.84)

func _antenna(kind:int,level:int) -> void:
	var p:Vector3={3:Vector3(.191,1.158,-.145),4:Vector3(.116,1.344,.097),5:Vector3(-.171,.877,-.154)}[kind]
	var height_m:=_mast(level)
	var mount:=p+Vector3.UP*.052
	var tip:=p+Vector3.UP*height_m
	pipe(p-Vector3.UP*.016,mount,.045,GRAPHITE,.004,.39,11)
	pipe(p+Vector3.UP*.012,p+Vector3.UP*.027,.049,ENAMEL,.003,.34,12)
	pipe(mount,tip-Vector3.UP*.022,.010,ALLOY,.001,.79,9)
	pipe(mount,mount+Vector3.UP*.109,.017,PETROL,.003,.42,9)
	for t in [.071,.112,.156]:
		pipe(p+Vector3.UP*t,p+Vector3.UP*(t+.012),.019,LEMON,.002,.29,10)
	paint(CYAN,.31,.12,54,.68)
	bulb(tip-Vector3.UP*.013,Vector3(.017,.017,.017),Basis.IDENTITY,9,6)
	if level==1: return
	var hub:=tip-Vector3.UP*.121
	var tilt:=Basis(Vector3.RIGHT,-.31)
	block(hub,Vector3(.131,.102,.056),ENAMEL,.015,tilt,.25)
	block(hub+tilt.z*.018,Vector3(.114,.077,.037),GRAPHITE,.011,tilt,.49)
	var face:=hub-tilt.z*.059
	pipe(hub,face,.026,ALLOY,.003,.66,9)
	var start:=_v.size()
	# Небольшая тарельчатая антенна с приёмной головкой на трёх опорах.
	var dish:=Basis(tilt.x,-tilt.z,tilt.y)
	paint(ALLOY,.43,.61,4)
	loft(face,[[-.032,.023,.023],[-.015,.083,.083],[.012,.115,.115],[.022,.120,.120],
		[.026,.111,.111],[.012,.096,.096],[.004,.075,.075],[-.007,.036,.036],[-.008,.001,.001]],18,1.,dish,false)
	paint(SEAGREEN,.44,.28,4)
	torus(face+dish.y*.020,dish.y,.117,.006,20,6)
	for i in 3:
		var theta:=TAU*i/3.+PI*.5
		var fork:=dish*Vector3(cos(theta)*.095,.019,sin(theta)*.095)
		_rib(face+fork,face+dish.y*.091,.0043,GRAPHITE)
	pipe(face+dish.y*.067,face+dish.y*.105,.019,LEMON,.002,.45,10)
	mark(start,53)

func _extended_hopper(level:int) -> void:
	var p:=Vector3(0.,.967,.351)
	var h:=.153*level
	for sx in [-1,1]:
		for sz in [-1,1]:
			var foot:=p+Vector3(sx*.354,.0,sz*.213)
			block(foot+Vector3.UP*(.46*h),Vector3(.051,h+.087,.052),GRAPHITE,.009)
			block(foot+Vector3.UP*h,Vector3(.068,.063,.071),LEMON,.009)
	for j in level:
		var center:=p+Vector3.UP*(.153*j)
		for s in [-1,1]:
			block(center+Vector3(.0,.109,s*.225),Vector3(.745,.067,.041),ENAMEL,.011)
			block(center+Vector3(.364*s,.109,.0),Vector3(.048,.067,.449),PETROL,.011)
			_rib(center+Vector3(.367*s,.0,-.165),center+Vector3(.367*s,.137,.165),.010,ALLOY)
			_rib(center+Vector3(.312*s,.0,.227),center+Vector3(.071*s,.117,.227),.009,ALLOY)
		hazard(center+Vector3(.0,.104,.253),Vector2(.186,.037),Basis.IDENTITY,.004,4)
	_bulk(p+Vector3.UP*.009,Vector3(.65,h-.057,.37),300+level)

func _pods(kind:int,level:int) -> void:
	# Высота посадки «Курьера» сохраняется даже у сдвоенных подвесов.
	# У «Паука» дистанцию до ножек обеспечивает задняя точка крепления.
	var drone:=kind==4
	var width:float=(.105+.052*level) if drone else (.087+.039*level)
	var height_m:float=(.192+.072*level) if drone else (.119+.046*level)
	var length:float=(.396+.048*level) if drone else (.208+.023*level)
	var anchor:=.359 if drone else .253
	var low:=.485 if drone else .703
	var tail:=.0 if drone else .242
	for sign_x in [-1.,1.]:
		var f:=RIGHT if sign_x>0. else LEFT
		var p:=Vector3(sign_x*(anchor+.5*width),low,tail)
		block(p,Vector3(width+.019,.057,length+.033),GRAPHITE,.009)
		block(p+Vector3.UP*.038,Vector3(width+.012,.071,length+.021),PETROL,.011)
		var upper:=p+Vector3.UP*height_m
		for z in [-1.,1.]:
			var wall:=p+Vector3(.0,.0,z*length*.5)
			block(wall+Vector3.UP*(height_m-.020),Vector3(width+.011,.042,.034),ENAMEL,.008)
			block(wall+Vector3.UP*(height_m*.51),Vector3(width,.042,.024),SEAGREEN,.006)
			var lock:=wall+Vector3(.0,height_m*.51,z*.016)
			block(lock,Vector3(.056,.076,.02),GRAPHITE,.005)
			screw(lock+Vector3(.0,.0,z*.015),Vector3.BACK*z,.010)
			for sx in [-1.,1.]:
				var foot:=wall+Vector3(sx*width*.47,.0,.0)
				block(foot+Vector3.UP*(height_m*.5),Vector3(.025,height_m,.026),ZINC,.004)
				block(foot+Vector3.UP*height_m,Vector3(.041,.032,.041),LEMON,.006)
			var cable:=upper+Vector3(sign_x*width*.413,.0,z*length*.404)
			var base:=Vector3(.24*sign_x,.984,z*.143) if drone else Vector3(.22*sign_x,.817,.170+z*.087)
			_rib(cable,base,.011,GRAPHITE)
			pipe(cable,cable.lerp(base,.21),.014,LEMON,.002,.43,7)
		var edge:=p+Vector3(sign_x*width*.5,.0,.0)
		for s in [-1.,1.]:
			_rib(edge+Vector3(.0,.051,.44*length*s),edge+Vector3(.0,height_m-.017,-.44*length*s),.009,ALLOY)
		block(edge+Vector3.UP*(height_m-.017),Vector3(.033,.039,length+.015),ENAMEL,.006)
		block(edge+Vector3.UP*(height_m*.54),Vector3(.035,.087,length*.50),PETROL,.006)
		for j in level:
			paint(CYAN,.32,.11,54,.51)
			box(edge+f.z*.019+f.x*((j-.5*(level-1))*.029)+Vector3.UP*(height_m*.54),Vector3(.017,.045,.009),.003,f,1)
		_bulk(p+Vector3.UP*.037,Vector3(width*.79,height_m-.084,length*.84),402+level)

func _bulk(bottom:Vector3,extent:Vector3,seed_id:int) -> void:
	var g:=RandomNumberGenerator.new()
	g.seed=seed_id
	var start:=_v.size()
	paint(Color("#73b5c7"),.31,.1)
	box(bottom+Vector3.UP*(extent.y*.5),extent,.012,Basis.IDENTITY,1)
	var across:=4 if extent.x>.3 else 2
	var along:=4 if extent.z>.3 else 3
	var dx:=extent.x/across
	var dz:=extent.z/along
	for i in across:
		for j in along:
			var p:=bottom+Vector3((i-.5*(across-1))*dx,extent.y+g.randf_range(-.012,.010),(j-.5*(along-1))*dz)
			paint(Color("#72bbcd").lerp(Color("#c5edf0"),g.randf()),.28,.13)
			box(p,Vector3(dx*.90,minf(dx,dz)*.67,dz*.84),.007,
				Basis.from_euler(Vector3(g.randf_range(-.51,.45),g.randf_range(-.34,.4),g.randf_range(-.37,.38))),1)
	mark(start,63)
