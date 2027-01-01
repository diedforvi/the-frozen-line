extends "res://station/stops/yard.gd"
## Зеркальная. На повороте от поезда первым виден восьмигранный пост
## смотрителя. С настила открываются три створа, южнее стоят катер и кнехты.
const Ship=preload("res://station/stops/ship.gd")
const Halts=preload("res://core/halts.gd")
const POST:=Vector3(22.598,0.,-5.45)
const LENS_AT:=Vector3(22.594,0.,1.31)
const SIGNAL_AT:=Vector3(35.764,4.,LENS_AT.z)
const SIGNAL_GAP:=5.127
const REELS:=Vector3(31.37,.0,3.54)
const CUTTER:=Vector3(18.68,.0,10.64)
const YAW:=.402
const COAL:=Color("#1c3333")
const SEA:=Color("#2b665f")
const VERMILION:=Color("#b2432a")
const BUTTER:=Color("#ffd693")
const WHITE:=Color("#f3efdb")
const OAR:=Color("#c8854a")
const HEMP:=Color("#93735a")
const HALF:=.41421356
var frame:Node3D
var fish:Node3D
var pennant:Node3D
var signals:=[]
var optics:=[]
var reels:=[]
var dock_lights:Node3D
var indicated:=Vector3i(-1,-1,-1)

func build()->void:
	_post()
	_lantern()
	_desk()
	_instruments()
	_boards()
	_scope()
	_shore()
	_cables()
	_boat()
	_net()
	_crew()

func _crew()->void:
	var desk:=[Vector3(22.916,.112,-4.47),-1.11,"read",6.13]
	var pier:=[Vector3(18.085,.108,-3.067),1.987,"watch",10.61]
	var warm:=[Vector3(18.371,.108,-5.43),1.51,"warm",3.41]
	var hello:=[Vector3(20.475,.112,-5.39),1.65,"wave",3.16]
	crew("arkady",[pier,warm,hello,desk,[Vector3(20.475,.112,-5.39),1.41,"idle",2.32],warm],
		[desk,hello,warm,pier,warm,hello])
	crew("helper",[[Vector3(19.421,.0,4.32),-2.217,"warm",7.9],
		[Vector3(19.968,.0,3.917),-1.493,"watch",5.86]])
	crew("boatman",[[Vector3(21.026,.0,6.499),.657,"wave",4.58],
		[Vector3(21.892,.0,8.697),1.401,"work",7.46]])
	crew("dock1",[[Vector3(25.111,.108,6.516),.361,"pull",6.67],
		[Vector3(25.111,.108,6.516),-.48,"watch",2.81]])
	crew("dock2",[[Vector3(28.55,.108,5.331),1.344,"pull",4.64],
		[Vector3(27.834,.108,5.828),1.115,"work",3.94]])

func _post()->void:
	# Форма настила точно повторяет восьмиугольник. Три обращённых к
	# путям и настилу сектора свободны. Изнутри есть выход и на причал.
	for i in 4:
		var rot:=Basis(Vector3.UP,-i*PI*.25)
		solid(POST+Vector3.UP*.021,Vector3(7.167,.182,7.167*HALF),rot)
	for dz in range(-3,4):
		var half_width:=minf(3.632,5.115-absf(dz)-.414)
		shelter(POST+Vector3(0.,1.566,dz),Vector3(half_width*2.,3.372,1.08))
	wood.drum(POST+Vector3.UP*.025,3.535,.064,BEAM,16)
	for i in range(-14,15):
		var z:=i*.244
		var span:=minf(3.585,5.071-absf(z))
		wood.box(POST+Vector3(.0,.04,z),Vector3(span*2.,.144,.238),WALL.lerp(OAR,rng.randf_range(.15,.55)))
	for i in 8:
		var rot:=Basis(Vector3.UP,-i*PI*.25)
		var front:=POST+rot.x*3.16
		var a:=front+rot.z*(3.16*HALF)
		wood.box(a+Vector3.UP*1.564,Vector3(.197,3.114,.197),WHITE,rot)
		g.box(a+Vector3.UP*.321,Vector3(.243,.428,.243),COAL,rot)
		g.box(a+Vector3.UP*.637,Vector3(.211,.125,.211),VERMILION,rot)
		solid(a+Vector3.UP*1.564,Vector3(.193,3.114,.193),rot)
		for y in [2.763,2.911]:
			wood.box(a+Vector3.UP*y,Vector3(.278,.093,.278),OAR,rot)
		for side:int in [-1,1]:
			var p:=front+rot.z*side*(3.16*HALF)
			wood.rod(p+Vector3.UP*2.293,p+Vector3.UP*2.972-rot.z*side*.702,.099,SEA)
		wood.box(front+Vector3.UP*3.016,Vector3(.254,.249,2.696),WHITE,rot)
		if i not in [3,4,5]:
			wood.box(front+Vector3.UP*.511,Vector3(.133,.94,2.612),COAL,rot)
			for j in 15:
				var p:=front+Vector3.UP*.481+rot.z*(j-7)*.164
				wood.box(p,Vector3(.162,.834,.149),SEA.darkened(.063*(j%3)),rot)
			wood.box(front+Vector3.UP*.932,Vector3(.286,.101,2.587),OAR,rot)
			solid(front+Vector3.UP*1.562,Vector3(.169,3.124,2.579),rot)
			for j in range(-1,2):
				wood.box(front+Vector3.UP*1.918+rot.z*j*.612,Vector3(.125,1.951,.057),TRIM,rot)
			wood.box(front+Vector3.UP*2.276,Vector3(.131,.071,2.553),TRIM,rot)
			glass.box(front+Vector3.UP*1.942,Vector3(.042,1.994,2.551),WHITE,rot)
		# Восьмигранная крыша с жестяными фальцами и тяжёлым
		# снегом по краю. В просвете над нею — ходовой огонь.
		var eave:=POST+rot.x*3.91+Vector3.UP*3.047
		var crown:=POST+rot.x*.84+Vector3.UP*4.68
		var p0:=eave-rot.z*3.91*HALF
		var p1:=eave+rot.z*3.91*HALF
		var q0:=crown-rot.z*.84*HALF
		var q1:=crown+rot.z*.84*HALF
		wood.quad(p0,q0,q1,p1,BEAM)
		g.quad(p0+Vector3.UP*.095,q0+Vector3.UP*.095,q1+Vector3.UP*.095,p1+Vector3.UP*.095,SEA)
		g.quad(p0+Vector3.UP*.326,q0+Vector3.UP*.189,q1+Vector3.UP*.189,p1+Vector3.UP*.326,SNOW)
		g.rod(p0+Vector3.UP*.319,q0+Vector3.UP*.183,.066,SNOW)
		g.box(eave+Vector3.UP*.218,Vector3(.071,.207,3.246),SNOW,rot)
		wood.box(eave+Vector3.UP*.029,Vector3(.132,.216,3.286),SEA,rot)
		wood.box(eave-Vector3.UP*.082,Vector3(.118,.054,3.281),TRIM,rot)
		wood.rod(p0,q0,.159,WALL)
		wood.rod(front+Vector3.UP*2.477,eave,.107,WHITE)
		var slope:=Basis(rot.z,-.488)*rot
		solid((eave+crown)*.5+Vector3.UP*.118,Vector3(3.503,.265,1.867),slope)
	# Эмалевая вывеска на цепочках.
	var sign_at:=POST+Vector3(-4.046,2.836,.0)
	for s:int in [-1,1]:
		var bar:=sign_at+Vector3(.41,.211,1.766*s)
		g.rod(bar-Vector3.RIGHT*.371,bar+Vector3.RIGHT*.413,.044,BRASS)
		g.rod(bar+Vector3.RIGHT*.414,bar+Vector3(.0,-.343,.0),.047,BRASS)
	wood.box(sign_at,Vector3(.161,.733,4.61),TRIM)
	wood.box(sign_at+Vector3.LEFT*.082,Vector3(.045,.617,4.453),SEA)
	caption("ЗЕРКАЛЬНАЯ",sign_at+Vector3.LEFT*.112,.374,-PI*.5,WHITE,66.,true)
	for s:int in [-1,1]:
		var p:=sign_at+Vector3(-.138,.0,2.065*s)
		_rim(light,p,.109,.019,BUTTER)
		light.rod(p-Vector3.UP*.064,p+Vector3.UP*.073,.018,BUTTER)
		light.rod(p-Vector3.BACK*.064,p+Vector3.BACK*.064,.019,BUTTER)
	fixture(POST+Vector3(-1.247,2.567,.0),1.869,.32)
	fixture(POST+Vector3(1.397,2.581,.0),1.793,.217)

func _lantern()->void:
	var p:=POST+Vector3.UP*4.71
	g.drum(p,.958,.22,COAL,8)
	light.drum(p+Vector3.UP*.414,.703,.674,BUTTER,12)
	for i in 8:
		var foot:=p+Vector3(.734*cos(i*PI*.25),.444,.734*sin(i*PI*.25))
		g.box(foot,Vector3(.084,.723,.083),SEA)
	g.drum(p+Vector3.UP*.769,.928,.121,SEA,8)
	g.drum(p+Vector3.UP*.989,.92,.376,SNOW,8,.139)
	g.drum(p+Vector3.UP*1.356,.052,.751,BRASS,8)
	# Флюгер-рыбка следует порывам. На паузе фаза остаётся прежней.
	var vane:=G.new()
	vane.ellipsoid(Vector3.ZERO,Vector3(.061,.177,.44),VERMILION,12,5)
	for side:int in [-1,1]:
		vane.tri(Vector3(.0,.0,-.276),Vector3(.0,.199*side,-.638),Vector3(.0,.0,-.536),VERMILION)
		vane.ellipsoid(Vector3(.043*side,.036,.276),Vector3(.016,.029,.029),GOLD,6,3)
	vane.tri(Vector3(.0,.072,-.194),Vector3(.0,.254,-.162),Vector3(.0,.114,.137),VERMILION)
	fish=vane.node(shell,surface("iron"))
	fish.position=p+Vector3.UP*1.711
	fish.name="Флюгер"

func _desk()->void:
	# Судно стоит у окна. Слева от него остаётся место под снимок.
	var table:=POST+Vector3(2.518,.986,.0)
	wood.box(table,Vector3(1.078,.101,2.27),WALL)
	wood.box(table+Vector3.UP*.055,Vector3(1.105,.056,2.293),OAR)
	wood.box(table+Vector3(-.513,-.126,.0),Vector3(.082,.154,2.199),SEA)
	for side:int in [-1,1]:
		for x in [-.374,.387]:
			wood.box(table+Vector3(x,-.463,.941*side),Vector3(.132,.879,.133),BEAM)
		wood.box(table+Vector3(-.569,-.129,.547*side),Vector3(.026,.124,.977),CHEST)
		g.tube(table+Vector3(-.631,-.126,.547*side),table+Vector3(-.579,-.126,.547*side),.042,.039,BRASS,9)
	solid(table-Vector3.UP*.427,Vector3(1.171,1.017,2.242))
	Ship.model(wood,table+Vector3(-.171,.082,.241),1.617,true)
	caption("АРКАДИЙ",table+Vector3(-.354,.203,-.036),.042,-PI*.5,PAPER,5.,true)
	point("ship","Осмотреть пароходик",table+Vector3(-.19,.347,.236),Vector3(.842,.666,1.461))
	var print_g:=G.new()
	print_g.box(Vector3.ZERO,Vector3(.046,.531,.774),COAL)
	print_g.box(Vector3.LEFT*.026,Vector3(.021,.486,.728),BRASS)
	print_g.box(Vector3.LEFT*.041,Vector3(.014,.434,.679),PAPER)
	print_g.box(Vector3.LEFT*.05,Vector3(.009,.384,.624),Color("#58554b"))
	Ship.drawing(print_g,Vector3(-.059,-.048,.0),.573,true)
	print_g.rod(Vector3(.0,.087,.0),Vector3(.167,-.262,.0),.032,BEAM)
	frame=print_g.node(shell,surface("wood"))
	frame.name="Снимок у окна"
	frame.position=table+Vector3(.281,.354,-.634)
	frame.rotation.y=.173
	frame.visible=false
	for i in 6:
		wood.box(table+Vector3(-.218,.091+.009*i,-.747),Vector3(.341,.011,.467),
			PAPER.lerp(TRIM,.121*i),Basis(Vector3.UP,.071*i))
	for i in 5:
		g.box(table+Vector3(-.16+.041*i,.145,-.758),Vector3(.008,.003,.258),WALL,Basis(Vector3.UP,.356))
	g.tube(table+Vector3(-.41,.156,-.876),table+Vector3(-.131,.156,-.565),.011,.011,VERMILION,6)
	# На планшете за столом висят промерные линейки, угольник и циркуль.
	var board:=POST+Vector3(.0,1.774,-3.01)
	wood.box(board,Vector3(2.46,1.454,.088),BEAM)
	wood.box(board+Vector3.BACK*.046,Vector3(2.362,1.349,.024),COAL)
	for i in 4:
		wood.box(board+Vector3(-.923+i*.214,-.068,.09),Vector3(.086,.95-.079*i,.064),TRIM,Basis(Vector3.BACK,-.044*i))
		for j in 6:
			wood.box(board+Vector3(-.922+i*.214+.044*j*.1*i,.31-.1*j,.122),Vector3(.039,.012,.008),IRON)
	for s:int in [-1,1]:
		g.rod(board+Vector3(.528,.31,.095),board+Vector3(.528+.348*s,-.477,.095),.032,GOLD)
	g.tube(board+Vector3(.528,.31,.079),board+Vector3(.528,.31,.134),.078,.076,BRASS,10)
	caption("ПРОМЕРЫ",board+Vector3(.418,.514,.064),.114,0.,TRIM,9.)

func _rim(geo:G,p:Vector3,r:float,h:float,col:Color,segments:int=16)->void:
	var last:=p+Vector3.BACK*r
	for i in range(1,segments+1):
		var angle:=TAU*i/segments
		var b:=p+Vector3(.0,sin(angle)*r,cos(angle)*r)
		geo.rod(last,b,h,col)
		last=b

func _symbol(geo:G,p:Vector3,id:int,r:float,w:float,col:Color)->void:
	# Форма дублирует обозначение на маховике даже в темноте.
	if id==0:
		_rim(geo,p,r,w,col,18)
	elif id==1:
		for s:int in [-1,1]:
			geo.rod(p+Vector3.UP*r,p+Vector3(.0,-r*.87,r*s),w,col)
		geo.rod(p+Vector3(.0,-r*.87,-r),p+Vector3(.0,-r*.87,r),w,col)
	else:
		for s:int in [-1,1]:
			geo.box(p+Vector3.UP*r*s,Vector3(w,w,2.*r+w),col)
			geo.box(p+Vector3.BACK*r*s,Vector3(w,2.*r,w),col)

func _instruments()->void:
	var p:=POST+Vector3(-3.433,1.552,-1.339)
	_rim(g,p,.363,.128,VERMILION)
	for side:int in [-1,1]:
		g.box(p+Vector3.UP*.358*side,Vector3(.139,.134,.136),WHITE)
		g.box(p+Vector3.BACK*.358*side,Vector3(.139,.134,.136),WHITE)
	g.rod(p+Vector3(0.,.422,.0),p+Vector3(.319,.477,.0),.044,BRASS)
	_rim(g,p,.467,.026,HEMP)
	# Судовой колокол и подвеска с плетёным концом.
	var bell:=POST+Vector3(-3.418,1.941,1.318)
	g.rod(bell+Vector3.UP*.381,bell+Vector3(.334,.381,.0),.061,IRON)
	g.drum(bell+Vector3.UP*.239,.042,.28,BRASS,8)
	g.drum(bell+Vector3.UP*.103,.157,.21,BRASS,14,.118)
	g.drum(bell-Vector3.UP*.091,.248,.199,BRASS,14,.157)
	g.drum(bell-Vector3.UP*.181,.264,.039,GOLD,14)
	g.drum(bell-Vector3.UP*.325,.022,.261,HEMP,7)
	g.ellipsoid(bell-Vector3.UP*.499,Vector3(.047,.071,.047),TRIM,7,4)
	var shelf:=POST+Vector3(.0,.797,2.724)
	solid(shelf-Vector3.UP*.299,Vector3(2.342,.784,.708))
	wood.box(shelf-Vector3.UP*.298,Vector3(2.36,.782,.728),WALL)
	wood.box(shelf+Vector3.UP*.079,Vector3(2.484,.117,.776),OAR)
	for i in 12:
		var h:=rng.randf_range(.234,.396)
		var c:Color=[FASCIA,TEAL,WALL,COAL,GREY][i%5]
		var book:=shelf+Vector3(.192+i*.075,.133+h*.5,.0)
		wood.box(book,Vector3(.071,h,.245),c)
		for s:int in [-1,1]:g.box(book+Vector3(.0,h*.264*s,-.124),Vector3(.069,.018,.009),GOLD)
	var lamp:=shelf+Vector3(-.72,.151,.0)
	g.drum(lamp,.137,.03,BRASS,9)
	g.drum(lamp+Vector3.UP*.103,.091,.195,TEAL,9)
	light.drum(lamp+Vector3.UP*.311,.069,.221,BUTTER,9)
	g.drum(lamp+Vector3.UP*.436,.167,.064,SEA,10,.083)
	g.drum(lamp+Vector3.UP*.489,.037,.048,BRASS,9)
	# Наклонный держатель карты на боковом фасаде.
	var rot:=Basis(Vector3.UP,-PI*.25)
	var p2:=POST+rot.x*2.983+Vector3.UP*1.761
	wood.box(p2,Vector3(.088,1.273,1.476),BEAM,rot)
	wood.box(p2-rot.x*.051,Vector3(.021,1.199,1.393),PAPER,rot)
	g.place(p2)
	g.basis=rot
	for j in 3:_symbol(g,Vector3(-.073,.0,(j-1)*.39),j,.105,.023,SEA)
	g.place()

func _deck(a:Vector2,b:Vector2)->void:
	var span:=b-a
	var center:=(b+a)*.5
	var cnt:=ceili(span.x/.293)
	for i in cnt:
		var width:=span.x/cnt
		var p:=Vector3(a.x+(i+.5)*width,.042,center.y)
		wood.box(p,Vector3(width-.012,.132,span.y),WALL.lerp(GREY,rng.randf_range(.04,.77)))
		if i%2==0:
			for s:int in [-1,1]:
				g.drum(p+Vector3(.0,.066,.452*s*span.y),.016,.009,IRON,5)
	solid(Vector3(center.x,.037,center.y),Vector3(span.x,.142,span.y))
	for z in [a.y,b.y]:wood.box(Vector3(center.x,.028,z),Vector3(span.x,.157,.068),BEAM)

func _boards()->void:
	_deck(Vector2(12.,-.89),Vector2(33.436,2.85))
	# Обход оптической тумбы со стороны поста, не спускаясь на лёд.
	_deck(Vector2(19.467,-1.757),Vector2(26.091,-.892))
	# Боковой трап врезан по косой кромке пола восьмигранника.
	for j in 7:
		var span:=1.921-.264*j
		wood.box(Vector3(19.599+j*.264,.037,-1.759-span*.5),Vector3(.253,.133,span),WALL.lerp(OAR,.046*j))
	solid(Vector3(20.391,.027,-2.712),Vector3(1.848,.154,1.91))
	_deck(Vector2(23.116,2.851),Vector2(33.436,7.838))
	_deck(Vector2(13.294,-6.461),Vector2(15.542,-.892))
	_deck(Vector2(15.543,-6.461),Vector2(19.034,-2.496))
	# Разрыв цепей напротив катера позволяет подойти к рабочим с двух сторон.
	for z in [-.89,7.838]:
		var start:=12.444 if z<.0 else 23.464
		var xs:=[start,16.35,19.262] if z<.0 else [start,26.24,29.52,32.99]
		for i in xs.size():
			var post:=Vector3(xs[i],.0,z)
			_bollard(post)
			if i>1 or (i>0 and z>.0):
				_rope(Vector3(xs[i-1],.771,z),post+Vector3.UP*.771,.184,.042,HEMP)
				solid(Vector3((xs[i]+xs[i-1])*.5,.394,z),Vector3(xs[i]-xs[i-1],.816,.072))
	for x in [13.774,22.932]:_bollard(Vector3(x,.0,2.796))
	_bollard(Vector3(33.022,.0,-.7))
	for side:int in [-1,1]:
		var p:=Vector3(12.162 if side<0 else 30.27,.0,2.747 if side<0 else -.862)
		g.drum(p+Vector3.UP*1.72,.092,3.519,COAL,9)
		g.drum(p+Vector3.UP*.396,.139,.758,SEA,9)
		g.drum(p+Vector3.UP*1.352,.109,.346,VERMILION,9)
		g.rod(p+Vector3.UP*3.431,p+Vector3(.0,3.431,side*.777),.086,SEA)
		g.rod(p+Vector3.UP*2.856,p+Vector3(.0,3.431,side*.48),.063,BRASS)
		fixture(p+Vector3(.0,2.925,side*.676),.476,.309)
		solid(p+Vector3.UP*1.746,Vector3(.241,3.469,.241))

func _bollard(p:Vector3)->void:
	wood.drum(p+Vector3.UP*.506,.156,1.032,BEAM,9)
	g.drum(p+Vector3.UP*.636,.171,.187,TRIM,9)
	g.drum(p+Vector3.UP*.929,.189,.163,TEAL,9)
	g.drum(p+Vector3.UP*1.055,.186,.104,SNOW,9,.129)
	solid(p+Vector3.UP*.536,Vector3(.319,1.072,.319))

func _rope(a:Vector3,b:Vector3,sag:float,r:float,col:Color,steps:int=8)->void:
	var prev:=a
	for k in range(1,steps+1):
		var t:=float(k)/steps
		var p:=a.lerp(b,t)-Vector3.UP*(4.*sag*t*(1.-t))
		g.rod(prev,p,r,col)
		prev=p

func _scope()->void:
	# Привод у края настила. Три объектива на общем столе смотрят на
	# реальные стойки, поворачиваются по шкале и сохраняют положение.
	var p:=LENS_AT
	g.box(p+Vector3.UP*.659,Vector3(.593,1.163,2.423),SEA)
	g.box(p+Vector3.UP*1.218,Vector3(.816,.143,2.618),COAL)
	g.box(p+Vector3.UP*.216,Vector3(.766,.226,2.581),COAL)
	g.box(p+Vector3(-.312,.741,.0),Vector3(.045,.769,2.281),WALL)
	g.box(p+Vector3(-.329,1.031,.0),Vector3(.071,.225,2.313),TEAL)
	caption("СТВОРЫ",p+Vector3(-.373,1.029,.0),.143,-PI*.5,WHITE,18.,true)
	solid(p+Vector3.UP*.756,Vector3(.751,1.441,2.611))
	point("lens","Настроить створные огни",p+Vector3(-.092,1.227,.0),Vector3(.998,1.369,2.553))
	for i in 3:
		var q:=p+Vector3(.0,1.287,(i-1)*.758)
		var grip:=q+Vector3(-.432,-.583,.0)
		_rim(g,grip,.198,.033,GOLD)
		for side:int in [-1,1]:
			g.rod(grip+Vector3.BACK*(.197*side),grip+Vector3.BACK*(.086*side),.024,BRASS)
			g.rod(grip+Vector3.UP*(.197*side),grip+Vector3.UP*(.086*side),.024,BRASS)
		g.tube(grip+Vector3.RIGHT*.123,grip,.106,.106,COAL,12)
		_symbol(light,grip+Vector3.LEFT*.009,i,.053,.013,WHITE)
		g.drum(q+Vector3.UP*.026,.266,.073,BRASS,12)
		g.drum(q+Vector3.UP*.117,.085,.179,IRON,9)
		var lens_g:=G.new()
		lens_g.tube(Vector3.LEFT*.373,Vector3.RIGHT*.372,.164,.211,TEAL,16)
		lens_g.tube(Vector3.LEFT*.444,Vector3.LEFT*.31,.104,.164,BRASS,16)
		lens_g.tube(Vector3.LEFT*.457,Vector3.LEFT*.444,.082,.082,COAL,16)
		lens_g.tube(Vector3.LEFT*.461,Vector3.LEFT*.458,.053,.053,SEA,16)
		for j in 5:
			var x:=.169-.088*j
			lens_g.tube(Vector3(x,.0,.0),Vector3(x+.038,.0,.0),.209-.006*j,.209-.006*j,BRASS,16)
		lens_g.tube(Vector3.RIGHT*.362,Vector3.RIGHT*.49,.254,.251,BRASS,16)
		lens_g.tube(Vector3.RIGHT*.494,Vector3.RIGHT*.51,.211,.211,WHITE,16)
		var scope:=lens_g.node(shell,surface("iron"))
		scope.position=q+Vector3.UP*.363
		optics.append(scope)

func _shore()->void:
	# Высокие различимые силуэты над снегом. Выверенный по своей риске
	# створ зажигается ещё до общей проверки. Маяк управляется отдельно.
	dock_lights=Node3D.new()
	dock_lights.name="Огни на сходнях"
	shell.add_child(dock_lights)
	var lights:=G.new()
	for i in 3:
		var emblem:=SIGNAL_AT+Vector3.BACK*(i-1)*SIGNAL_GAP
		var b:=Vector3(emblem.x,.0,emblem.z)
		var h:=emblem.y-.895
		for s:int in [-1,1]:
			var foot:=b+Vector3(.0,.0,.483*s)
			wood.drum(foot+Vector3.UP*(h*.5-.023),.128,h,BEAM,9)
			wood.rod(foot+Vector3.UP*.243,b+Vector3(.0,h-.425,-.483*s),.112,SEA)
			g.drum(foot+Vector3.UP*(h-.459),.147,.366,VERMILION,9)
			g.rod(b+Vector3(.0,h-.531,.462*s),b+Vector3(.0,h+.978,.462*s),.084,IRON)
		wood.box(b+Vector3.UP*h,Vector3(.573,.183,1.527),SEA)
		solid(b+Vector3.UP*2.33,Vector3(.531,4.632,1.291))
		g.tube(emblem+Vector3.RIGHT*.133,emblem-Vector3.RIGHT*.13,.735,.711,COAL,18)
		_rim(g,emblem+Vector3.LEFT*.143,.63,.064,BRASS,24)
		_symbol(light,emblem+Vector3.LEFT*.161,i,.347,.078,WHITE)
		var top:=emblem+Vector3.UP*1.102
		g.drum(top-Vector3.UP*.367,.361,.173,TEAL,12)
		g.drum(top,.241,.598,IRON,12)
		g.drum(top+Vector3.UP*.338,.386,.168,VERMILION,12,.199)
		g.drum(top+Vector3.UP*.476,.313,.167,SNOW,12,.041)
		var glow:=G.new()
		glow.drum(top,.267,.592,BUTTER,12)
		var lit:=glow.node(shell,G.material(true),false)
		_rim(lights,emblem+Vector3.LEFT*.148,.631,.074,BUTTER,24)
		signals.append(lit)
	for x in [23.49,26.24,29.52,32.99]:
		lights.drum(Vector3(x,.941,7.838),.197,.088,BUTTER,10)
	for x in [14.111,16.372,18.447,20.545]:
		g.box(Vector3(x,.147,2.758),Vector3(.413,.087,.154),COAL)
		lights.box(Vector3(x,.198,2.758),Vector3(.321,.028,.088),WHITE)
	lights.node(dock_lights,G.material(true),false)

func _cables()->void:
	# На каждой паре блоков непрерывный трос. На крышке рядом именно
	# эта разводка нарисована в том же порядке, что и на маховиках.
	var panel:=REELS+Vector3.UP*1.293
	wood.box(panel,Vector3(.197,1.607,2.412),SEA)
	wood.box(panel+Vector3.LEFT*.093,Vector3(.051,1.487,2.297),WALL)
	wood.box(panel+Vector3.UP*.82,Vector3(.507,.123,2.583),COAL)
	g.box(panel+Vector3.UP*.922,Vector3(.531,.091,2.611),SNOW)
	for s:int in [-1,1]:
		wood.box(panel+Vector3(.0,-.196,s*1.259),Vector3(.166,2.103,.167),BEAM)
		g.box(panel+Vector3(.0,-.864,s*1.259),Vector3(.197,.546,.197),TEAL)
	caption("СХЕМА ТРОСОВ",panel+Vector3(-.131,.537,.0),.142,-PI*.5,WHITE,19.,true)
	for i in 3:
		var p:=panel+Vector3(-.187,.247-.357*i,.0)
		for j in 2:
			var q:=p+Vector3(.0,.0,-.631+1.262*j)
			g.tube(q-Vector3.RIGHT*.073,q+Vector3.RIGHT*.081,.153,.153,BRASS,15)
			g.tube(q-Vector3.RIGHT*.091,q-Vector3.RIGHT*.072,.118,.118,COAL,15)
			_symbol(light,q+Vector3.LEFT*.093,(i+j)%3,.062,.015,TRIM)
		for s:int in [-1,1]:
			g.box(p+Vector3(.0,.112*s,.0),Vector3(.024,.027,1.266),HEMP)
		for j in 16:g.rod(p+Vector3(.0,.087,-.451+.057*j),p+Vector3(.0,.137,-.424+.057*j),.014,OAR)
		var hub:=G.new()
		hub.box(Vector3.ZERO,Vector3(.021,.164,.021),GOLD)
		hub.box(Vector3.ZERO,Vector3(.021,.021,.164),GOLD)
		var moving:=hub.node(shell,surface("iron"))
		moving.position=p+Vector3(.0,.0,.894)
		g.tube(moving.position+Vector3.RIGHT*.025,moving.position+Vector3.RIGHT*.101,.104,.104,IRON,9)
		reels.append(moving)
	point("buoys","Сверить схему тросов",panel+Vector3.LEFT*.17,Vector3(.431,1.644,2.48))
	solid(panel-Vector3.UP*.189,Vector3(.321,2.173,2.674))
	# Сходни с кнехтами и подпущенной петлёй. Рабочие стоят с
	# разных сторон каната, между ними можно пройти.
	var line:=[CUTTER+Basis(Vector3.UP,YAW)*Vector3(1.283,1.172,-.46),Vector3(23.46,.762,7.838),
		Vector3(24.938,1.037,6.108),Vector3(28.021,.975,5.245),Vector3(30.966,.601,6.72)]
	for j in range(1,line.size()):_rope(line[j-1],line[j],.194,.058,HEMP)
	wood.drum(Vector3(30.966,.431,6.72),.188,.631,BEAM,10)
	g.drum(Vector3(30.966,.748,6.72),.237,.084,BRASS,10)
	solid(Vector3(30.966,.438,6.72),Vector3(.485,.706,.485))
	for i in 4:
		var base:=Vector3(30.928,.166+i*.057,6.72+i*.036)
		var last:=base+Vector3(.633,.0,.0)
		for j in range(1,17):
			var a:=j*TAU/16.
			var tip:=base+Vector3(.633*cos(a),.019*sin(2.*a),.512*sin(a))
			g.rod(last,tip,.057,HEMP)
			last=tip

func animate(t:float,s:Dictionary)->void:
	frame.visible=s.get("framed",false)
	fish.rotation.y=.371+.093*sin(t*.532)+.128*sin(t*1.742)
	pennant.rotation.y=.227+.296*sin(t*2.318)+.099*cos(t*4.973)
	pennant.rotation.x=.021+.097*cos(t*3.161)
	dock_lights.visible=s.get("done",false)
	var marks:Array=s.get("beams",[])
	for i in 3:
		var setting:int=marks[i] if i<marks.size() else 0
		signals[i].visible=dock_lights.visible or setting==Halts.MARKS[i]
		if indicated[i]==setting:continue
		indicated[i]=setting
		var offset:float=.84*(setting-Halts.MARKS[i])
		var aim:Vector3=SIGNAL_AT+Vector3.BACK*((i-1)*SIGNAL_GAP+offset)-optics[i].position
		optics[i].rotation=Vector3(.0,-atan2(aim.z,aim.x),atan2(aim.y,Vector2(aim.x,aim.z).length()))
		reels[i].rotation.x=TAU*setting/5.

func _boat()->void:
	# Высохший на полозьях катер. От транца к форштевню меняются
	# ширина шпангоута и высота фальшборта, палуба следует обводам.
	var rot:=Basis(Vector3.UP,YAW)
	for geo in [g,wood,light,glass]:geo.place(CUTTER,YAW)
	var last:=[]
	for row in [[-4.152,.97,1.417],[-3.673,1.16,1.324],[-2.861,1.276,1.261],
			[-.314,1.294,1.192],[1.588,1.177,1.264],[2.847,.851,1.382],[3.768,.452,1.585],[4.481,.018,1.831]]:
		var z:float=row[0]
		var r:float=row[1]
		var h:float=row[2]
		var beam:=[]
		for side:int in [-1,1]:
			var x:=side*r
			var ribs:=[Vector3(x,h,z),Vector3(x*.994,h-.152,z),
				Vector3(x*.964,h-.27,z),Vector3(x*.88,.571,z*.95),
				Vector3(x*.72,.327,z*.91),Vector3(.0,.034,z*.861)]
			if not last.is_empty():
				var prev:Array=last[0 if side==-1 else 1]
				for j in 5:
					var hue:Color=[SEA,VERMILION,WHITE,COAL,TEAL][j]
					if side==-1:wood.quad(prev[j],prev[j+1],ribs[j+1],ribs[j],hue)
					else:wood.quad(prev[j],ribs[j],ribs[j+1],prev[j+1],hue)
				wood.rod(prev[0],ribs[0],.073,OAR)
				wood.rod(prev[2],ribs[2],.058,COAL)
			beam.append(ribs)
		if last.is_empty():
			for j in 5:
				wood.quad(beam[0][j],beam[1][j],beam[1][j+1],beam[0][j+1],SEA)
		else:
			wood.quad(last[0][0],beam[0][0],beam[1][0],last[1][0],CHEST)
		last=beam
	# С настила видна корма с именной доской и двумя швартовными утками.
	wood.box(Vector3(.0,1.121,-4.147),Vector3(1.287,.378,.15),OAR)
	wood.box(Vector3(.0,1.121,-4.228),Vector3(1.214,.302,.034),COAL)
	caption("ЛАДЬЯ",CUTTER+rot*Vector3(.0,1.121,-4.253),.193,YAW+PI,TRIM,19.)
	wood.box(Vector3(.0,1.401,-4.146),Vector3(1.962,.085,.081),OAR)
	for s:int in [-1,1]:
		g.drum(Vector3(s*.775,1.47,-4.052),.042,.151,BRASS,8)
		g.box(Vector3(s*.775,1.539,-4.052),Vector3(.267,.043,.073),BRASS)
		g.tube(Vector3(.539*s,1.12,-4.264),Vector3(.539*s,1.12,-4.241),.027,.026,BRASS,7)
	# Отдельные брусья у кормы, рубки и носа оставляют узкий конец открытым.
	for spec in [[-3.226,2.035,1.762,1.311],[-.387,2.524,4.114,3.126],[2.405,1.736,1.447,1.46],[3.653,.678,1.023,1.609]]:
		var p:=CUTTER+rot*Vector3(.0,spec[3]*.5,spec[0])
		solid(p,Vector3(spec[1],spec[3],spec[2]),rot)
	for s:int in [-1,1]:
		wood.box(Vector3(s*.621,.129,.0),Vector3(.187,.252,7.58),WALL)
		wood.rod(Vector3(s*.621,.135,3.777),Vector3(s*.621,.678,4.198),.179,WALL)
		for z in [-2.841,.97]:
			var p:=Vector3(s*1.253,.856,z)
			_rim(g,p,.281,.111,RUBBER)
			g.rod(p+Vector3.UP*.319,p+Vector3(.0,.457,.183),.042,HEMP)
		for z in [-.84,-.09,.66]:
			g.tube(Vector3(1.227*s,.743,z),Vector3(1.297*s,.743,z),.148,.141,BRASS,11)
			g.tube(Vector3(1.297*s,.743,z),Vector3(1.311*s,.743,z),.112,.111,COAL,11)
	wood.box(Vector3(.0,1.591,-.692),Vector3(2.033,.842,3.211),WHITE)
	wood.box(Vector3(.0,1.988,-.692),Vector3(2.116,.114,3.302),VERMILION)
	wood.box(Vector3(.0,2.944,-.692),Vector3(2.378,.189,3.618),SEA)
	g.box(Vector3(.0,3.124,-.692),Vector3(2.411,.208,3.641),SNOW)
	for side:int in [-1,1]:
		for z in [-2.23,-1.207,-.183,.843]:
			wood.box(Vector3(.977*side,2.456,z),Vector3(.12,.956,.131),WHITE)
		wood.box(Vector3(.0,2.477,-.692+1.549*side),Vector3(.123,.89,.12),WHITE)
		glass.box(Vector3(.0,2.477,-.692+1.549*side),Vector3(1.951,.86,.036),WHITE)
		glass.box(Vector3(.977*side,2.441,-.692),Vector3(.037,.82,3.088),WHITE)
	g.drum(Vector3(.0,3.481,-1.839),.191,.842,IRON,9)
	g.drum(Vector3(.0,3.91,-1.839),.268,.091,VERMILION,9)
	g.box(Vector3(.0,2.13,-1.281),Vector3(1.013,.09,.392),OAR)
	g.drum(Vector3(.0,2.412,-1.27),.027,.503,HEMP,7)
	light.drum(Vector3(.0,2.676,-1.27),.152,.077,BUTTER,12)
	var helm:=Vector3(-.442,2.334,.452)
	wood.rod(helm-Vector3.UP*.341,helm,.077,BEAM)
	wood.tube(helm,helm+Vector3.BACK*.284,.07,.07,BEAM,9)
	var last_pin:=helm+Vector3.RIGHT*.236
	for i in range(1,9):
		var ray:=Vector3(cos(i*PI*.25),sin(i*PI*.25),.0)
		wood.rod(last_pin,helm+ray*.236,.036,BEAM)
		wood.rod(helm,helm+ray*.314,.027,OAR)
		last_pin=helm+ray*.236
	# Освещённая мачта с тросом и пеньковыми кранцами.
	var mast:=Vector3(.0,5.013,1.823)
	wood.tube(Vector3(.0,1.282,1.823),mast,.073,.047,OAR,10)
	for side:int in [-1,1]:
		g.rod(mast,Vector3(.564*side,1.478,3.448),.033,HEMP)
		g.rod(mast,Vector3(1.058*side,3.149,-2.299),.031,HEMP)
		g.rod(mast-Vector3.UP*.898,mast+Vector3(.952*side,-.898,.0),.059,SEA)
		light.drum(mast+Vector3(.875*side,-.977,.0),.063,.138,BUTTER,8)
	wood.drum(mast+Vector3.UP*.046,.103,.071,BRASS,8)
	var tail:=G.new()
	tail.tri(Vector3.ZERO,Vector3.DOWN*.486,Vector3(.013,-.27,-.955),VERMILION)
	tail.tri(Vector3(.008,-.137,.0),Vector3(.008,-.334,.0),Vector3(.023,-.259,-.681),WHITE)
	pennant=tail.node(shell,surface("cloth"))
	pennant.position=CUTTER+rot*(mast-Vector3.UP*.118)
	var label:=CUTTER+rot*Vector3(-1.039,1.708,-.724)
	caption("ЛАДЬЯ",label,.194,-PI*.5+YAW,SEA,19.)
	for geo in [g,wood,light,glass]:geo.place()
	bulb(CUTTER+rot*Vector3(.0,2.572,-1.191),2.73,5.36,Color("#ffc984"))

func _net()->void:
	# Полога у рыбацкого ящика, сани и сушащаяся сеть на стойках.
	var b:=Vector3(29.714,.0,-10.51)
	for side:int in [-1,1]:
		wood.drum(b+Vector3(2.721*side,1.608,.0),.121,3.411,BEAM,9)
		g.drum(b+Vector3(2.721*side,3.297,.0),.158,.213,SEA,9)
		g.drum(b+Vector3(2.721*side,3.426,.0),.173,.096,SNOW,9)
	_rope(b+Vector3(-2.72,2.988,.0),b+Vector3(2.72,2.988,.0),.436,.058,HEMP,12)
	for i in 12:
		var x:=-2.626+.438*i
		var p:=b+Vector3(x,2.552+x*x*.059,.0)
		var q:=b+Vector3(x+.438,2.552+(x+.438)*(x+.438)*.059,.0)
		g.ellipsoid(p,Vector3(.103,.133,.096),VERMILION if i%2 else TRIM,7,3)
		for j in 5:
			var layer:=Vector3.DOWN*j*.421
			g.rod(p+layer,q+layer-Vector3.UP*.421,.021,TEAL)
			g.rod(q+layer,p+layer-Vector3.UP*.421,.021,TEAL)
	_rope(b+Vector3(-2.629,.854,.0),b+Vector3(2.629,.854,.0),.399,.047,HEMP,12)
	solid(b+Vector3.UP*1.653,Vector3(5.662,3.333,.222))
	var sled:=Vector3(22.773,.0,13.775)
	for side:int in [-1,1]:
		var y:=sled+Vector3(.0,.116,side*.525)
		wood.box(y,Vector3(3.14,.167,.162),WALL)
		wood.rod(y-Vector3.RIGHT*1.521,y+Vector3(-2.103,.454,.0),.166,WALL)
	for i in 12:wood.box(sled+Vector3(i*.22-1.228,.277,.0),Vector3(.205,.159,1.432),OAR)
	solid(sled+Vector3.UP*.536,Vector3(3.32,1.062,1.374))
	for j in 2:
		var p:=sled+Vector3(-.585+1.23*j,.398,.0)
		wood.box(p+Vector3.UP*.276,Vector3(1.093,.611,1.071),BEAM)
		for k in 4:
			wood.box(p+Vector3.UP*(.023+.162*k),Vector3(1.138,.136,1.132),SEA if j==0 else OAR)
		g.box(p+Vector3.UP*.642,Vector3(1.193,.091,1.163),SNOW)
		for s:int in [-1,1]:
			g.box(p+Vector3(.366*s,.273,.0),Vector3(.068,.614,1.148),IRON)
	for i in 15:
		var x:=rng.randf_range(14.855,36.926)
		var p:=Vector3(x,-.116,16.911+rng.randf_range(-.411,2.869))
		g.ellipsoid(p,Vector3(rng.randf_range(.37,1.11),rng.randf_range(.204,.397),rng.randf_range(.38,.93)),SNOW,7,4)
