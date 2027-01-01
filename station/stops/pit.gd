extends "res://station/stops/yard.gd"
## Заречье. Под копром расходятся рабочие тропы. Верхний провод
## каждой линии и лампа на её щитке имеют общее питание.
const Landmarks=preload("res://landmarks/kit.gd")
const H=preload("res://core/halts.gd")
const SLATE=Color("#354245")
const PLATE=Color("#203f39")
const COAL=Color("#242a2d")
const RUST=Color("#984937")
const GREEN=Color("#447166")
const ZINC=Color("#a3aeaa")
const IVORY=Color("#f4dfb1")
const SAFFRON=Color("#f9b548")
const MINT=Color("#98ded1")
const HEAT=Color("#f6af65")
const BOARD:=Vector3(28.34,.864,6.42)
const SEAT:=.967
const TINS:=Vector3(18.47,1.016,6.57)
const FEED:=Vector3(22.35,1.42,1.47)
const LOFT:=Vector3(13.13,3.13,-4.24)
const WASH:=Vector3(25.46,2.77,-6.18)
const TABLE:=Vector3(28.34,2.75,6.42)
const WIRES:=[Color("#ef957b"),Color("#96d9c6"),Color("#f6cb79")]
var lampsets:=[]
var levers:=[]
var cover:Node3D
var jets:Node3D
var mug:Node3D
var last_mask:=-1

func build()->void:
	rng.seed=1700236
	# К верстаку можно свернуть сразу от ворот. Между щитом и
	# мастерской есть обход к столу, перед копром проход вдоль пути.
	trail([Vector3(11.87,0,1.2),Vector3(19.47,0,1.2),Vector3(21.86,0,1.46)],2.03)
	trail([Vector3(16.74,.005,2.13),Vector3(16.67,.005,4.32)],1.48)
	trail([Vector3(19.34,.006,.56),Vector3(20.24,.006,-2.61),Vector3(24.4,.006,-4.97)],1.62)
	trail([Vector3(21.13,.007,2.34),Vector3(23.,.007,3.55),Vector3(25.96,.007,3.55)],1.48)
	trail([Vector3(25.48,0,-4.6),Vector3(26.69,0,-.54)],1.42)
	_arch()
	_platform()
	_garage()
	_lunch()
	_bath()
	_depot()
	_game()
	_panel()
	_edge()
	_shift()

func animate(t:float,s:Dictionary)->void:
	var lights:=7 if s.get("done",false) else int(s.get("lights",0))
	if lights!=last_mask:
		last_mask=lights
		var up:=H.levers(lights)
		for k in 3:
			for item in lampsets[k]:item.visible=bool(lights & (1<<k))
			levers[k].rotation.z=-.66 if up[k] else .61
		var moved:=bool(lights&4)
		mug.position=BOARD+Vector3(-.633,.0 if moved else .027,.233 if moved else .387)
	cover.rotation.z=-1.98 if s.get("lunch",false) else .0
	jets.scale.y=.98+.02*sin(t*16.3)

# Посты сложены из двутавров. Накладки у основания защищают нижние
# концы и обозначают кромку площадки в сумерках.
func _post(p:Vector3,h:float,shade:Color=SLATE)->void:
	g.box(p+Vector3.UP*h*.5,Vector3(.126,h,.085),shade)
	for k:int in [-1,1]:
		g.box(p+Vector3(0,h*.5,k*.079),Vector3(.197,h,.032),shade)
	g.box(p+Vector3.UP*.15,Vector3(.27,.34,.266),STONE)
	g.box(p+Vector3.UP*.4,Vector3(.213,.163,.216),SAFFRON)
	g.box(p+Vector3.UP*(h-.086),Vector3(.227,.172,.216),IRON)
	solid(p+Vector3.UP*h*.5,Vector3(.215,h,.216))

func _arch()->void:
	# Ферма проходной. Клёпаная эмалированная вывеска.
	for z:float in [-.27,4.55]:_post(Vector3(13.04,0,z),4.53,PLATE)
	for h:float in [4.08,4.55]:
		g.box(Vector3(13.04,h,2.14),Vector3(.254,.127,5.24),GREEN)
	for j in 10:
		var z:=j*.482-.27
		g.rod(Vector3(13.04,4.08,z),Vector3(13.04,4.55,z+.482),.063,PLATE)
		g.rod(Vector3(13.04,4.55,z),Vector3(13.04,4.08,z+.482),.05,BRASS)
	g.box(Vector3(13.04,4.66,2.14),Vector3(.343,.12,5.31),SNOW)
	for k:int in [-1,1]:
		g.rod(Vector3(13.04,3.24,2.14+2.4*k),Vector3(13.04,4.08,2.14+1.53*k),.103,SLATE)
	var sign_p:=Vector3(12.944,3.32,2.14)
	g.box(sign_p,Vector3(.151,1.207,4.415),BRASS)
	g.box(sign_p,Vector3(.163,1.143,4.35),PLATE)
	for k:int in [-1,1]:
		g.box(sign_p+Vector3(-.083,k*.526,0),Vector3(.01,.014,4.233),GOLD)
		for j:int in [-1,1]:
			var pin:=sign_p+Vector3(-.08,k*.434,j*2.081)
			g.tube(pin,pin+Vector3.LEFT*.021,.035,.025,BRASS,8)
		g.rod(sign_p+Vector3(0,.563,1.62*k),sign_p+Vector3(0,.762,1.62*k),.06,COAL)
	caption("ЗАРЕЧЬЕ",sign_p+Vector3(-.092,.106,.461),.435,-PI/2.,IVORY,62.,true)
	caption("Ш А Х Т Н Ы Й   Д В О Р",sign_p+Vector3(-.092,-.286,.461),.148,-PI/2.,GOLD,33.,true)
	var emblem:=sign_p+Vector3(-.112,.0,-1.62)
	g.box(emblem,Vector3(.054,.67,.67),RUST,Basis(Vector3.RIGHT,PI*.25))
	caption("236",emblem+Vector3(-.04,0,0),.19,-PI/2.,IVORY,40.,true)
	fixture(Vector3(13.04,2.586,2.14),.176,.248,true)
	solid(Vector3(13.023,3.624,2.14),Vector3(.31,1.913,4.441))
	# Из проходной не видно кранов за копром. Стрелка указывает
	# на конец мастерской, где от настила отходит вторая ветка.
	var arrow:=Vector3(16.003,1.873,-.401)
	_plaque("УМЫВАЛЬНЯ",arrow,2.181,.0)
	for s:int in [-1,1]:
		g.rod(arrow+Vector3(.837,.108*s,.096),arrow+Vector3(1.,.0,.096),.042,GOLD)
	for j in 3:
		var rail:=arrow+Vector3(-1.419+j*.193,-.464,.013)
		g.rod(rail,rail+Vector3.DOWN*1.377,.054,SLATE)
		g.rod(rail,rail+Vector3.RIGHT*(2.412-j*.218),.054,SLATE)
		g.box(rail+Vector3(.0,-.257,.0),Vector3(.084,.1,.086),BRASS)

func _platform()->void:
	# Торец клети остаётся на свободном от крепи краю.
	_deck(12.14,13.89,-7.41,-1.44,.093)
	for z:float in [-7.16,-3.93]:
		_post(Vector3(13.783,0,z),3.29)
		g.rod(Vector3(13.768,2.65,z),Vector3(12.973,3.235,z),.058,RUST)
		g.box(Vector3(13.237,3.261,z),Vector3(1.34,.13,.106),SLATE)
	g.box(Vector3(13.22,3.36,-5.536),Vector3(1.56,.092,3.843),GREEN)
	g.box(Vector3(13.22,3.46,-5.536),Vector3(1.59,.142,3.897),SNOW)
	shelter(Vector3(13.188,1.51,-5.54),Vector3(1.42,3.17,3.67))
	g.box(Vector3(13.845,1.19,-5.523),Vector3(.065,2.211,3.083),SLATE)
	g.rod(LOFT,LOFT+Vector3.UP*.268,.038,IRON)
	for j in 14:
		g.box(Vector3(13.789,1.197,-6.882+j*.209),Vector3(.033,2.11,.031),ZINC)
	for h:float in [.334,1.47,2.196]:
		g.box(Vector3(13.773,h,-5.531),Vector3(.096,.128,3.092),RUST)
	for j in 9:
		var z:float=-6.827+.325*j
		var q:=Vector3(13.717,1.469,z)
		g.quad(q+Vector3(.0,-.059,-.11),q+Vector3(.0,-.059,.024),q+Vector3(.0,.059,.11),q+Vector3(.0,.059,-.024),SAFFRON)
	solid(Vector3(13.829,1.18,-5.519),Vector3(.13,2.31,3.074))
	_plaque("1   КЛЕТЬ",Vector3(13.744,2.577,-5.53),1.83,-PI*.5)
	var p:=Vector3(13.43,.101,-2.195)
	g.drum(p+Vector3.UP*.154,.144,.303,SLATE,16,.174)
	g.drum(p+Vector3.UP*.306,.18,.029,ZINC,16)
	g.drum(p+Vector3.UP*.324,.166,.012,SAFFRON,16)
	g.box(p+Vector3(.02,.414,0),Vector3(.046,.295,.073),CHEST,Basis(Vector3.RIGHT,.154))
	g.rod(p+Vector3(0,.27,-.17),p+Vector3(0,.52,0),.014,IRON)
	g.rod(p+Vector3(0,.27,.17),p+Vector3(0,.52,0),.014,IRON)
	for i in 12:
		var pt:=p+Vector3(rng.randf_range(-.567,.321),-.006,rng.randf_range(-.61,.3))
		g.drum(pt,rng.randf_range(.005,.028),.004,SAFFRON,7)

func _plaque(text:String,p:Vector3,w:float,yaw:float)->void:
	var b:=Basis(Vector3.UP,yaw)
	wood.box(p,Vector3(w+.056,.391,.111),BEAM,b)
	g.box(p+b.z*.064,Vector3(w,.351,.023),PLATE,b)
	for j:int in [-1,1]:
		g.box(p+b*Vector3(0,j*.15,.079),Vector3(w-.046,.015,.008),BRASS,b)
	caption(text,p+b.z*.089,.156,yaw,IVORY,21.,true)

func _deck(x1:float,x2:float,z1:float,z2:float,h:float=.108)->void:
	var middle:=Vector3((x1+x2)*.5,h*.5,(z1+z2)*.5)
	var slab:=Vector3(x2-x1,h,z2-z1)
	solid(middle,slab)
	g.box(middle-Vector3.UP*.025,slab,COAL)
	var n:=ceili(slab.z/.238)
	for j in n:
		var tint:=WALL.lerp(GREY,rng.randf_range(.13,.96))
		wood.box(Vector3(middle.x,h-.027,z1+(j+.5)*slab.z/n),Vector3(slab.x,.054,slab.z/n-.007),tint)
	for k:int in [-1,1]:
		g.box(middle+Vector3(k*(slab.x*.5-.026),.019,0.),Vector3(.052,h-.017,slab.z),IRON)

# Кабели провисают между узлами. Жёлтые фарфоровые ролики отмечают
# места ввода, не опуская провод под ноги.
func _wire(a:Vector3,b:Vector3,slack:float)->void:
	var last:=a
	for k in range(1,9):
		var u:=k*.125
		var p:=a.lerp(b,u)-Vector3.UP*(4.*u*(1.-u)*slack)
		g.rod(last,p,.03,RUBBER)
		last=p

func _lamp(p:Vector3,slot:Vector3,arm:Vector3,tint:Color)->void:
	var pair:=G.new()
	g.drum(p,.253,.194,GREEN,14,.066)
	g.drum(p-Vector3.UP*.085,.264,.039,BRASS,14)
	g.drum(p-Vector3.UP*.173,.102,.164,IRON,9)
	pair.drum(p-Vector3.UP*.176,.105,.167,GLINT,9)
	for k in 6:
		var q:=p+Vector3(.118,0,0).rotated(Vector3.UP,k*PI/3.)
		g.rod(q-Vector3.UP*.08,q-Vector3.UP*.288,.017,COAL)
	g.drum(p-Vector3.UP*.29,.126,.024,BRASS,10)
	pair.tube(slot,slot+Vector3.LEFT*.051,.053,.049,GLINT,12)
	pair.tube(slot,slot+Vector3.LEFT*.045,.067,.058,SAFFRON,12)
	var disk:=pair.node(shell,G.material(true),false)
	disk.name="Нить "+str(lampsets.size()+1)
	disk.visibility_range_end=63.
	var lamp:=bulb(p-Vector3.UP*.427,4.21,5.86,tint,true)
	lampsets.append([lamp,disk])
	var shape:=G.new()
	shape.box(Vector3(-.079,0,0),Vector3(.164,.033,.031),ZINC)
	shape.ellipsoid(Vector3(-.149,0,0),Vector3(.043,.047,.047),WIRES[levers.size()],10,5)
	var lever:=shape.node(shell,surface("iron"))
	lever.position=arm
	lever.visibility_range_end=20.
	levers.append(lever)

func _trace(way:Array,wire:Color)->void:
	var panel:=FEED+Vector3.LEFT*.292
	for i in range(1,way.size()):
		var a:=panel+Vector3(0,way[i-1].y,way[i-1].x)
		var b:=panel+Vector3(0,way[i].y,way[i].x)
		g.rod(a,b,.016,wire)
		if i==1 or i==way.size()-1:
			var q:=a if i==1 else b
			g.tube(q,q+Vector3.LEFT*.017,.018,.012,BRASS,8)

func _panel()->void:
	_post(FEED+Vector3(.23,-1.42,0),5.31)
	g.box(FEED+Vector3(.21,3.62,0),Vector3(.195,.133,1.811),RUST)
	g.box(FEED+Vector3(.21,3.721,0),Vector3(.2,.07,1.842),SNOW)
	solid(FEED-Vector3.UP*.31,Vector3(.477,2.148,1.691))
	g.box(FEED,Vector3(.43,1.528,1.71),SLATE)
	g.box(FEED+Vector3(-.22,0,0),Vector3(.063,1.454,1.629),GREEN)
	g.box(FEED+Vector3(-.119,.79,0),Vector3(.87,.098,2.026),PLATE,Basis(Vector3.BACK,.096))
	g.box(FEED+Vector3(-.128,.89,0),Vector3(.88,.143,2.04),SNOW,Basis(Vector3.BACK,.096))
	for k:int in [-1,1]:
		g.box(FEED+Vector3(.0,-1.032,k*.72),Vector3(.179,.806,.176),IRON)
		g.box(FEED+Vector3(-.258,k*.644,0),Vector3(.023,.018,1.531),GOLD)
	caption("ОСВЕЩЕНИЕ  ДВОРА",FEED+Vector3(-.286,.551,0),.084,-PI/2.,IVORY,15.,true)
	g.box(FEED+Vector3(-.264,0,0),Vector3(.021,1.198,1.491),PLATE)
	# Разводка видна ещё до открытия щитка. Римские цифры относятся
	# к рукояткам, арабские на подвесах — к лампам.
	_trace([Vector2(-.598,.242),Vector2(-.696,.189),Vector2(-.696,-.408),
		Vector2(-.66,-.452),Vector2(.517,-.452),Vector2(.517,-.394)],WIRES[2])
	for k in 2:
		var pos:float=(k-1)*.517
		_trace([Vector2(pos-.029,-.038),Vector2(pos,.214)],WIRES[k])
		_trace([Vector2(pos+.029,-.038),Vector2(pos+.029,.049),
			Vector2(pos+.461,.142),Vector2(pos+.461,.214)],WIRES[k])
	for k in 3:
		var line:=FEED+Vector3(-.264,0,(k-1)*.517)
		var pin:=line+Vector3(-.038,.308,0)
		var axis:=line+Vector3(-.048,-.214,0)
		g.tube(pin+Vector3.RIGHT*.034,pin,.085,.081,BRASS,14)
		g.tube(pin,pin+Vector3.LEFT*.041,.069,.057,COAL,12)
		g.tube(axis+Vector3.RIGHT*.039,axis,.151,.139,SLATE,16)
		g.box(axis-Vector3.RIGHT*.006,Vector3(.019,.23,.076),COAL)
		for side:int in [-1,1]:
			var stud:=axis+Vector3.BACK*side*.088
			g.tube(stud,stud+Vector3.LEFT*.017,.019,.016,ZINC,6)
		caption(["КЛЕТЬ","УМЫВАЛЬНЯ","ШАШКИ"][k],line+Vector3(-.022,.436,0),.047,-PI/2.,IVORY,9.,true)
		caption(["I","II","III"][k],line+Vector3(-.022,-.528,0),.069,-PI/2.,GOLD,8.,true)
		var anchor:=line+Vector3(.477,3.925,0.)
		g.drum(anchor,.086,.237,IVORY,10)
		g.drum(anchor,.093,.074,BRASS,10)
		var p:Vector3=[LOFT,WASH,TABLE][k]
		var end:Vector3=[Vector3(13.74,4.15,-3.96),Vector3(25.46,3.55,-4.91),Vector3(26.27,3.61,6.42)][k]
		_wire(anchor,end,.594)
		g.drum(end-Vector3.UP*.421,.041,.843,SLATE,9)
		g.drum(end-Vector3.UP*.034,.089,.147,IVORY,10)
		g.drum(end,.092,.057,BRASS,10)
		_lamp(p,pin,axis,[HEAT,Color("#ffe9c3"),Color("#ffd493")][k])
	point("feed","Осмотреть щит освещения",FEED+Vector3(-.387,.0,0),Vector3(.461,1.563,1.763))

func _window(p:Vector3,w:float,yaw:float,n:int)->void:
	var b:=Basis(Vector3.UP,yaw)
	wood.box(p,Vector3(w+.24,1.52,.159),BEAM,b)
	light.box(p+b.z*.082,Vector3(w,1.34,.014),Color("#eba969"),b)
	glass.box(p+b.z*.091,Vector3(w,1.34,.01),IVORY,b)
	for k in n+1:
		wood.box(p+b*Vector3(w*(float(k)/n-.5),0,.136),Vector3(.058,1.435,.078),TRIM,b)
	for h:float in [-.673,.174,.674]:
		wood.box(p+b*Vector3(0,h,.14),Vector3(w+.08,.048,.077),TRIM,b)
	wood.box(p+b*Vector3(0,-.752,.143),Vector3(w+.34,.122,.291),CHEST,b)
	for k in n:
		var q:=p+b*Vector3(w*((k+.5)/n-.5),.44,.107)
		g.box(q,Vector3(w/n-.075,.394,.021),HEAT.darkened(rng.randf_range(.15,.43)),b)

func _garage()->void:
	# Двускатная столярная крыша со сквозным фасадом. Из-под навеса
	# видны и щит, и работница у копра.
	_deck(14.98,23.61,4.259,9.98)
	var wall:=Vector3(19.32,1.801,11.86)
	wood.box(wall,Vector3(8.65,3.682,4.016),WALL)
	solid(wall,Vector3(8.65,3.682,4.016))
	for i in 16:
		var tone:=CHEST.lerp(BEAM,rng.randf_range(.19,.62))
		wood.box(Vector3(19.32,i*.212+.189,9.839),Vector3(8.634,.203,.09),tone)
		wood.box(Vector3(14.976,i*.212+.189,11.854),Vector3(.09,.203,4.011),tone)
	for x:float in [15.16,23.39]:
		for z:float in [4.57,9.55]:_post(Vector3(x,0,z),3.51,GREEN)
		for z:float in [4.57,7.36,9.55,13.43]:
			var end:=Vector3(x,3.541,z)
			wood.rod(end,Vector3(19.274,5.165,z),.14,BEAM)
			if z==4.57 or z==9.55:
				wood.rod(end-Vector3.UP*.909,end+Vector3.RIGHT*signf(19.27-x)*1.043,.161,CHEST)
		wood.box(Vector3(x,3.51,8.979),Vector3(.231,.24,10.096),BEAM)
	for z:float in [4.57,7.36,9.55,13.43]:
		wood.box(Vector3(19.274,3.51,z),Vector3(8.483,.203,.162),CHEST)
		wood.box(Vector3(19.274,4.31,z),Vector3(.15,1.622,.137),BEAM)
		for k:int in [-1,1]:
			wood.rod(Vector3(19.274,4.96,z),Vector3(19.274+k*2.15,3.562,z),.128,CHEST)
	for k:int in [-1,1]:
		var rot:=Basis(Vector3.BACK,-.371*k)
		var cen:=Vector3(19.274+2.344*k,4.384,9.047)
		g.box(cen,Vector3(5.083,.116,10.315),PLATE,rot)
		g.box(cen+Vector3.UP*.134,Vector3(5.106,.198,10.387),SNOW,rot)
		g.box(cen+Vector3.FORWARD*5.18,Vector3(5.136,.247,.143),RUST,rot)
		g.box(cen+Vector3.FORWARD*5.198+Vector3.UP*.147,Vector3(5.127,.072,.191),SNOW,rot)
		solid(cen,Vector3(5.083,.309,10.315),rot)
	g.box(Vector3(19.274,5.447,9.036),Vector3(.44,.139,10.403),SNOW)
	_window(Vector3(17.188,1.815,9.785),2.49,PI,4)
	_window(Vector3(14.95,1.84,11.81),2.236,-PI*.5,4)
	wood.box(Vector3(20.212,1.435,9.763),Vector3(1.626,2.695,.155),BEAM)
	for j in 9:
		wood.box(Vector3(19.566+j*.162,1.37,9.663),Vector3(.151,2.486,.062),GREEN.darkened(.06*(j%3)))
	g.box(Vector3(20.763,1.286,9.574),Vector3(.112,.127,.121),BRASS)
	_plaque("СЛЕСАРНАЯ",Vector3(19.274,3.397,4.443),2.27,PI)
	_plaque("СЛЕСАРНАЯ",Vector3(15.05,3.297,6.968),2.39,-PI*.5)
	fixture(Vector3(18.47,2.725,7.36),.689,.248,true)
	shelter(Vector3(19.304,1.59,6.978),Vector3(8.736,3.322,5.608))
	for j in 3:
		var at:=Vector3(21.54+j*.6,1.126,9.367)
		g.box(at,Vector3(.589,2.,.653),SLATE)
		g.box(at-Vector3.BACK*.352,Vector3(.551,1.946,.042),MOSS if j!=1 else GREEN)
		for k in 5:
			g.box(at+Vector3(.0,.562+.051*k,-.383),Vector3(.306,.019,.016),COAL)
		g.box(at+Vector3(.169,.0,-.397),Vector3(.053,.169,.058),BRASS)
	solid(Vector3(22.14,1.115,9.366),Vector3(1.79,2.04,.79))
	# Сменная одежда сушится у тёплого окна.
	var pole:=Vector3(15.31,2.68,9.34)
	_wire(pole,pole+Vector3.RIGHT*3.804,.16)
	for i in 6:
		var px:=.527+i*.392+rng.randf_range(-.047,.047)
		var peak:=pole+Vector3(px,-.64*(px/3.804)*(1.-px/3.804),0)
		var color:Color=[RUST,RUST,STONE,STONE,PLATE,PLATE][i]
		g.box(peak+Vector3.DOWN*.176,Vector3(.137,.343,.066),color)
		g.ellipsoid(peak+Vector3(-.052,-.323,0),Vector3(.132,.073,.047),color,8,4)
		wood.box(peak,Vector3(.029,.089,.092),GOLD)

func _bench(p:Vector3,w:float,d:float)->void:
	var height:=p.y-.108
	wood.box(p-Vector3.UP*.075,Vector3(w-.04,.103,d-.044),BEAM)
	var n:=ceili(d/.204)
	for k in n:
		wood.box(p+Vector3(0,-.034,((k+.5)/n-.5)*d),Vector3(w,.068,d/n-.004),CHEST.lerp(GREY,rng.randf_range(.11,.53)))
	for side:int in [-1,1]:
		var leg:=p+Vector3(0,-height*.5,(d*.5-.093)*side)
		for j:int in [-1,1]:
			g.box(leg+Vector3.RIGHT*(w*.5-.093)*j,Vector3(.092,height-.02,.088),GREEN)
		g.box(leg+Vector3.DOWN*(height*.5-.186),Vector3(w-.135,.062,.083),SLATE)
		g.box(p+Vector3(side*(w*.5-.084),-.144,0),Vector3(.091,.118,d-.121),GREEN)
	solid(p-Vector3.UP*height*.5,Vector3(w,height,d))

func _lunch()->void:
	_bench(TINS,.982,3.16)
	# Передний край верстака обращён к пути. У обоих судков
	# вмятина по центру. Обед лежит под крышкой правого.
	for k:int in [-1,1]:
		_tin(TINS+Vector3(.031,.002,k*.263),k>0)
	var vice:=TINS+Vector3(-.29,.063,-1.13)
	g.box(vice,Vector3(.491,.126,.408),GREEN)
	g.box(vice+Vector3.UP*.081,Vector3(.399,.138,.18),SLATE)
	for j:int in [-1,1]:
		g.box(vice+Vector3(j*.12,.164,.0),Vector3(.088,.108,.223),ZINC)
	g.tube(vice-Vector3.RIGHT*.221,vice-Vector3.RIGHT*.319,.036,.038,IRON)
	g.rod(vice+Vector3(-.303,-.106,-.101),vice+Vector3(-.303,.105,.101),.02,ZINC)
	var hammer:=TINS+Vector3(.191,.034,-.839)
	wood.rod(hammer,hammer+Vector3(-.082,0,-.386),.038,CHEST)
	g.box(hammer,Vector3(.168,.057,.058),SLATE,Basis(Vector3.UP,.219))
	g.box(hammer+Vector3(-.093,0,.021),Vector3(.043,.061,.061),ZINC,Basis(Vector3.UP,.219))
	for j in 4:
		var nut:=TINS+Vector3(.246+.038*(j%2),.016,-1.351+.097*j)
		g.drum(nut,.028,.023,ZINC,6)
		g.drum(nut+Vector3.UP*.012,.014,.003,IRON,9)
	var flask:=TINS+Vector3(.153,0,1.129)
	g.drum(flask+Vector3.UP*.165,.081,.33,GREEN,14)
	g.drum(flask+Vector3.UP*.356,.082,.057,ZINC,14,.054)
	g.drum(flask+Vector3.UP*.402,.059,.074,RUST,14)
	_cup(flask+Vector3(-.234,0,-.169),IVORY)
	var napkin:=TINS+Vector3(.282,.006,0)
	g.box(napkin,Vector3(.296,.011,.375),TRIM)
	for i in 8:
		g.box(napkin+Vector3(0,.006,.044*(i-3.5)),Vector3(.294,.003,.009),RUST)
		g.box(napkin+Vector3(.033*(i-3.5),.008,0),Vector3(.009,.003,.369),RUST)
	var fork:=napkin+Vector3(.023,.017,-.014)
	g.box(fork,Vector3(.019,.011,.292),ZINC)
	g.box(fork-Vector3.BACK*.14,Vector3(.066,.012,.029),ZINC)
	for i in 4:
		g.box(fork+Vector3(.017*(i-1.5),0,-.179),Vector3(.009,.012,.058),ZINC)
	point("tins","Рассмотреть судки",TINS+Vector3(.014,.131,0),Vector3(.736,.367,1.153))

func _cup(p:Vector3,tint:Color,mesh:G=null)->void:
	var m:G=g if mesh==null else mesh
	m.drum(p+Vector3.UP*.058,.061,.116,tint,10,.065)
	m.drum(p+Vector3.UP*.116,.067,.012,PLATE,10)
	m.drum(p+Vector3.UP*.123,.056,.005,BEAM,10)
	for h:float in [.027,.092]:
		m.box(p+Vector3(.087,h,0),Vector3(.07,.013,.017),tint)
	m.box(p+Vector3(.117,.06,0),Vector3(.012,.068,.017),tint)

func _rim(p:Vector3,x:float,z:float,r:float)->PackedVector3Array:
	var loop:=PackedVector3Array()
	for i in 4:
		var a:=i*PI*.5
		var o:=p+Vector3(x*signf(cos(a+.64)),.0,z*signf(sin(a+.64)))
		for j in 5:
			loop.append(o+Vector3(cos(a+j*PI/8.),0,sin(a+j*PI/8.))*r)
	return loop

func _skin(m:G,a:PackedVector3Array,b:PackedVector3Array,tint:Color)->void:
	for i in a.size():
		var j:=(i+1)%a.size()
		m.quad(a[i],b[i],b[j],a[j],tint)

func _tin(at:Vector3,full:bool)->void:
	var steel:=ZINC if full else Color("#918f81")
	var base:=_rim(at,.086,.128,.045)
	var lip:=_rim(at+Vector3.UP*.149,.086,.128,.053)
	_skin(g,base,lip,steel)
	_skin(g,lip,_rim(at+Vector3.UP*.161,.086,.128,.046),IVORY)
	for k:int in [-1,1]:
		g.box(at+Vector3(.0,.075,k*.181),Vector3(.128,.051,.023),IRON)
		g.box(at+Vector3(.0,.089,k*.193),Vector3(.097,.066,.016),ZINC)
	g.box(at+Vector3(-.138,.118,0),Vector3(.026,.082,.065),GREY)
	g.box(at+Vector3(-.155,.109,0),Vector3(.012,.033,.052),ZINC)
	if full:
		var food:=at+Vector3.UP*.118
		var broth:=_rim(food,.085,.126,.05)
		for i in broth.size():g.tri(broth[i],food,broth[(i+1)%broth.size()],BRASS)
		for i in 16:
			var p:=food+Vector3(rng.randf_range(-.087,.083),.009,rng.randf_range(-.091,.118))
			g.ellipsoid(p,Vector3(.047,.021,.044),[WALL,GOLD,IVORY,RUST][i%4],6,3)
		for j in 9:
			g.box(food+Vector3(rng.randf_range(-.06,.08),.029,rng.randf_range(-.086,.1)),Vector3(.011,.005,.022),MOSS,Basis(Vector3.UP,.52*j))
	var lid:G=G.new() if full else g
	var pivot:=at+Vector3(.134,.162,0)
	var center:=at+Vector3.UP*.178-(pivot if full else Vector3.ZERO)
	var edge:=_rim(center,.086,.128,.058)
	_skin(lid,_rim(center-Vector3.UP*.036,.086,.128,.061),edge,SLATE)
	var flat:=_rim(center+Vector3.UP*.004,.086,.128,.04)
	_skin(lid,edge,flat,IVORY)
	var ring:=_rim(center+Vector3.UP*.007,.017,.019,.047)
	_skin(lid,flat,ring,steel)
	if not full:
		for i in 13:
			var stain:=center+Vector3(.118*(-1 if i%2 else 1),.006,.095*sin(i*1.351))
			lid.drum(stain,rng.randf_range(.002,.007),.002,RUST,6)
	var pit:=_rim(center-Vector3.UP*.016,.005,.0,.029)
	_skin(lid,ring,pit,GREY)
	for i in pit.size():
		lid.tri(pit[i],center-Vector3.UP*.018,pit[(i+1)%pit.size()],SLATE)
	if full:
		cover=lid.node(shell,surface("iron"))
		cover.name="Крышка судка"
		cover.position=pivot
		cover.visibility_range_end=26.

func _bath()->void:
	# За корытом тёплая стена котельной. По торцам свод
	# стягивают стальные дуги.
	var hot:=Vector3(25.46,1.816,-11.686)
	g.box(hot,Vector3(10.301,3.713,6.426),RUST)
	solid(hot,Vector3(10.301,3.713,6.426))
	for i in 29:
		var tint:=RUST.lerp(WALL,rng.randf_range(.04,.44))
		g.box(Vector3(20.497+i*.354,1.749,-8.461),Vector3(.048,3.62,.076),tint)
	for j in 14:
		var a:=PI*j/14.
		var b:=PI*(j+1)/14.
		var p:=hot+Vector3(5.43*cos(a),1.807+2.301*sin(a),.0)
		var q:=hot+Vector3(5.43*cos(b),1.807+2.301*sin(b),.0)
		var d:=Vector3.BACK*3.48
		g.quad(p-d,p+d,q+d,q-d,SNOW if j>1 and j<12 else SLATE)
		g.rod(p+d,q+d,.15,GREEN)
		g.rod(p-d,q-d,.15,GREEN)
		g.tri(p+d,q+d,hot+d+Vector3.UP*1.78,RUST)
		g.tri(hot-d+Vector3.UP*1.78,q-d,p-d,RUST)
		if j%2==0:g.rod(p+d,hot+d+Vector3.UP*1.825,.108,SLATE)
	g.box(Vector3(25.461,3.639,-8.176),Vector3(10.922,.19,.205),SLATE)
	g.box(Vector3(25.461,3.751,-8.14),Vector3(10.922,.077,.224),SNOW)
	_window(Vector3(21.911,1.961,-8.384),1.61,.0,3)
	_window(Vector3(29.129,1.961,-8.384),1.61,.0,3)
	_window(Vector3(20.289,1.96,-11.37),2.72,-PI*.5,4)
	# Вытяжная труба с лестницей.
	var stack:=Vector3(28.159,0,-12.982)
	g.drum(stack+Vector3.UP*5.25,.931,10.5,RUST,18,.64)
	for j in 3:
		g.drum(stack+Vector3.UP*(7.711+j*1.071),.746-.026*j,.38,IVORY,18)
	g.drum(stack+Vector3.UP*10.518,.768,.224,SLATE,16)
	g.drum(stack+Vector3.UP*10.648,.766,.101,SNOW,16)
	light.drum(stack+Vector3.UP*10.792,.091,.231,Color("#ff5c32"),8)
	for s:int in [-1,1]:
		var a:=stack+Vector3(-.84,4.817,.244*s)
		g.rod(a,a+Vector3.UP*6.,.052,SLATE)
	for j in 17:
		g.box(stack+Vector3(-.84,5.291+j*.314,.0),Vector3(.058,.052,.553),SLATE)
	_deck(21.729,29.24,-8.43,-4.731)
	shelter(Vector3(25.46,1.46,-6.57),Vector3(7.46,3.17,3.624))
	var b:=Basis(Vector3.RIGHT,.106)
	var roof:=Vector3(25.46,3.241,-6.559)
	g.box(roof,Vector3(7.704,.143,3.933),PLATE,b)
	g.box(roof+Vector3.UP*.148,Vector3(7.775,.195,3.971),SNOW,b)
	solid(roof,Vector3(7.68,.275,3.933),b)
	for x:float in [21.986,28.94]:
		_post(Vector3(x,0,-5.066),3.044,GREEN)
		g.rod(Vector3(x,2.273,-5.09),Vector3(x,3.036,-6.221),.11,SLATE)
	g.box(Vector3(25.46,2.951,-5.066),Vector3(7.287,.193,.145),GREEN)
	g.rod(WASH,WASH+Vector3.UP*.397,.031,IRON)
	_plaque("2   УМЫВАЛЬНЯ",Vector3(25.46,2.84,-4.948),2.222,.0)
	var basin:=Vector3(25.461,.719,-7.812)
	g.box(basin,Vector3(4.451,.299,.855),ZINC)
	g.box(basin+Vector3.UP*.15,Vector3(4.299,.031,.765),SLATE)
	for x:float in [-2.149,-.684,.684,2.149]:
		g.box(basin+Vector3(x,-.291,.0),Vector3(.118,.68,.641),GREEN)
	for j in 26:
		g.box(basin+Vector3(-2.01+j*.159,.181,.0),Vector3(.046,.032,.771),COAL)
	solid(basin-Vector3.UP*.231,Vector3(4.435,.799,.887))
	var pipe:=Vector3(25.461,1.651,-8.281)
	g.tube(pipe-Vector3.RIGHT*2.39,pipe+Vector3.RIGHT*2.39,.06,.06,BRASS,8)
	var water:=G.new()
	for side:int in [-1,1]:
		var tap:=pipe+Vector3.RIGHT*side*1.079
		g.drum(tap+Vector3.UP*.081,.042,.154,SLATE,8)
		g.rod(tap+Vector3(-.107,.145,0),tap+Vector3(.107,.145,0),.033,LENS)
		g.tube(tap,tap+Vector3.BACK*.531,.048,.048,BRASS,8)
		g.drum(tap+Vector3(0,-.077,.531),.048,.221,ZINC,8)
		water.tube(Vector3(side*1.079,0,0),Vector3(side*1.079,-.597,.0),.018,.011,MINT,6)
		var boot:=tap+Vector3(-.066*side,-.748,.676)
		g.ellipsoid(boot+Vector3.UP*.08,Vector3(.086,.076,.187),COAL,8,4)
		g.drum(boot+Vector3(.0,.181,.089),.078,.29,RUBBER,10,.093)
		g.drum(boot+Vector3(.0,.327,.089),.099,.028,BRASS,10)
		g.drum(boot+Vector3(.0,.345,.089),.081,.018,COAL,10)
		g.drum(pipe+Vector3(2.404*side,-.704,0),.065,1.549,BRASS,10)
	jets=water.node(shell,surface("iron"),false)
	jets.position=pipe+Vector3(.0,-.171,.531)
	jets.visibility_range_end=19.
	jets.name="Вода над решёткой"
	var tower:=Vector3(34.113,0.,-9.479)
	for x:int in [-1,1]:
		for z:int in [-1,1]:
			var foot:=tower+Vector3(x*1.214,0,z*1.214)
			_post(foot,3.36,PLATE)
			g.rod(foot+Vector3.UP*.358,foot+Vector3(-x*2.418,2.982,0),.112,RUST)
		# Раскосы закрывают торцы, под баком можно пройти поперёк.
		solid(tower+Vector3(0,1.674,1.214*x),Vector3(2.42,2.75,.111))
	g.drum(tower+Vector3.UP*3.12,2.12,.238,IRON,14)
	g.drum(tower+Vector3.UP*4.99,1.771,3.58,GREEN,14)
	g.drum(tower+Vector3.UP*7.043,1.949,.621,SLATE,14,.373)
	g.drum(tower+Vector3.UP*7.198,1.994,.68,SNOW,14,.372)
	for y:float in [3.51,4.18,5.82,6.491]:g.drum(tower+Vector3.UP*y,1.84,.119,BRASS,14)
	solid(tower+Vector3.UP*4.723,Vector3(3.564,3.316,3.534))
	g.tube(tower+Vector3.UP*3.687,Vector3(29.864,3.687,-9.479),.18,.18,SLATE,10)

func _depot()->void:
	var chest:=Vector3(33.948,2.139,5.17)
	wood.box(chest,Vector3(5.186,4.382,12.27),GREEN)
	solid(chest,Vector3(5.186,4.382,12.27))
	for i in 20:
		var tint:=GREEN.lerp(PLATE,rng.randf_range(.1,.51)) if i<9 else IVORY.lerp(CHEST,.23)
		wood.box(Vector3(31.311,i*.206+.119,5.176),Vector3(.107,.199,12.275),tint)
	for z:float in [-.89,3.8,11.19]:
		wood.box(Vector3(31.217,2.103,z),Vector3(.165,4.24,.226),PLATE)
	g.box(chest+Vector3.UP*2.176,Vector3(5.971,.27,13.139),RUST)
	g.box(chest+Vector3.UP*2.391,Vector3(6.009,.25,13.178),SNOW)
	for z:float in [1.029,9.233]:
		_window(Vector3(31.244,1.774,z),2.371,-PI*.5,4)
		_plaque("КЛАДОВАЯ" if z<5. else "ЗАЛ СМЕНЫ",Vector3(31.141,2.833,z),2.369,-PI*.5)
	_window(Vector3(33.869,1.774,-.985),2.391,PI,3)
	_deck(25.977,31.29,-.791,10.977)
	shelter(Vector3(28.645,1.493,5.04),Vector3(5.218,3.168,11.531))
	var roof:=Vector3(28.53,3.423,5.054)
	var b:=Basis(Vector3.BACK,.108)
	g.box(roof,Vector3(5.608,.187,11.982),SLATE,b)
	g.box(roof+Vector3.UP*.13,Vector3(5.631,.187,12.028),SNOW,b)
	solid(roof,Vector3(5.608,.301,11.982),b)
	for z:float in [-.53,4.5,10.639]:
		_post(Vector3(26.277,0,z),3.131,PLATE)
		wood.rod(Vector3(26.271,2.294,z),Vector3(27.291,3.066,z),.107,CHEST)
		wood.rod(Vector3(26.147,3.024,z),Vector3(31.327,3.588,z),.152,BEAM)
	wood.box(Vector3(26.27,3.003,5.023),Vector3(.195,.232,11.815),RUST)
	_plaque("3   ШАШКИ",Vector3(26.137,2.917,6.42),1.843,-PI/2.)
	fixture(Vector3(29.938,2.924,1.118),.478,.194,true)
	g.rod(TABLE,TABLE+Vector3.UP*.649,.024,COAL)
	g.box(TABLE+Vector3.UP*.239,Vector3(.042,.218,.204),BRASS)
	g.box(TABLE+Vector3(-.021,.239,0),Vector3(.008,.188,.174),PLATE)
	caption("3",TABLE+Vector3(-.028,.239,0),.131,-PI*.5,IVORY,7.,true)
	# Табельная доска и ряд жестяных номерков.
	var panel:=Vector3(31.192,1.678,5.77)
	wood.box(panel,Vector3(.119,1.619,2.57),BEAM)
	g.box(panel-Vector3.RIGHT*.074,Vector3(.06,1.509,2.45),PLATE)
	caption("СМЕНА   №  4",panel+Vector3(-.111,.61,0),.141,-PI*.5,IVORY,12.,true)
	for i in 24:
		var hook:=panel+Vector3(-.12,.311-(i/8)*.397,(i%8-3.5)*.274)
		g.box(hook,Vector3(.127,.027,.039),ZINC)
		if i not in [1,4,8,11,15,16,19]:
			var p:=hook+Vector3(-.033,-.079,0)
			g.tube(p,p-Vector3.RIGHT*.016,.084,.085,BRASS,8)
			g.box(p+Vector3(-.018,.0,0),Vector3(.023,.031,.087),WALL)
	# Жёлтый ковшик на подоконнике. На стекле ещё осталась пыль.
	g.drum(Vector3(30.997,1.215,1.841),.126,.196,SAFFRON,12,.139)
	g.drum(Vector3(30.997,1.319,1.841),.124,.016,GREY,12)
	for k in 13:
		var stain:=Vector3(31.14,rng.randf_range(1.304,1.694),rng.randf_range(.539,.913))
		g.ellipsoid(stain,Vector3(.011,.026+.012*(k%3),.028),STONE,7,3)

func _game()->void:
	_bench(BOARD,1.423,1.201)
	# А1 находится слева у смотрящего от пути. Центр шашки,
	# буквы и цифры вычисляются от одного шага поля.
	var step:=.116
	var edge:=BOARD+Vector3.UP*.028
	wood.box(edge,Vector3(1.116,.053,1.116),BEAM)
	for k in 8:
		var offset:float=(k-3.5)*step
		for j in 8:
			var p:=edge+Vector3(offset,.03,(j-3.5)*step)
			wood.box(p,Vector3(step-.001,.024,step-.001),IVORY if (k+j)%2 else PLATE)
		var letter:=caption("АБВГДЕЖЗ"[k],edge+Vector3(-.51,.031,offset),.055,-PI/2.,IVORY,4.3,true)
		var digit:=caption(str(k+1),edge+Vector3(offset,.031,-.512),.055,-PI/2.,IVORY,4.3,true)
		for label in [letter,digit]:label.rotation.x=-PI*.5
	# Тёмная дамка на в5 отличается двойной высотой и коронкой.
	for black:bool in [true,false]:
		var pieces:=[Vector2i(3,5),Vector2i(6,8),Vector2i(7,7),Vector2i(8,4)] if black else [Vector2i(3,1),Vector2i(1,3),Vector2i(6,2),Vector2i(5,5)]
		for at:Vector2i in pieces:
			var p:=edge+Vector3((at.y-4.5)*step,.055,(at.x-4.5)*step)
			var color:Color=RUBBER if black else PAPER
			g.drum(p,.045,.026,color,16)
			g.drum(p+Vector3.UP*.014,.032,.006,GREY if black else GOLD,12)
			g.drum(p+Vector3.UP*.017,.028,.005,color,12)
			if at==Vector2i(3,5):
				g.drum(p+Vector3.UP*.019,.046,.013,GOLD,14)
				g.drum(p+Vector3.UP*.04,.047,.03,RUBBER,16)
				g.drum(p+Vector3.UP*.057,.034,.007,SAFFRON,14)
				g.drum(p+Vector3.UP*.061,.028,.004,RUBBER,14)
				for ray in 5:
					var v:=Vector3(.026,.066,0).rotated(Vector3.UP,ray*TAU/5.)
					g.rod(p+v,p+Vector3.UP*.065,.009,SAFFRON)
	# Под кружкой обнаруживается потерянная шашка.
	var cup:=G.new()
	_cup(Vector3.ZERO,RUST,cup)
	mug=cup.node(shell,surface("iron"))
	mug.rotation.y=PI
	mug.name="Кружка крановщика"
	mug.visibility_range_end=22.
	g.drum(BOARD+Vector3(-.633,.0135,.387),.047,.027,IVORY,12)
	for side:int in [-1,1]:
		var sit:=BOARD+Vector3(0,.108-BOARD.y,SEAT*side)
		wood.box(sit+Vector3.UP*.423,Vector3(.562,.074,.535),CHEST)
		for i:int in [-1,1]:
			for j:int in [-1,1]:
				g.box(sit+Vector3(.204*i,.193,.196*j),Vector3(.057,.393,.06),GREEN)
		solid(sit+Vector3.UP*.215,Vector3(.515,.445,.501))
	point("board","Рассмотреть шашечную доску",BOARD+Vector3.UP*.107,Vector3(1.391,.304,1.17))

func _edge()->void:
	# Ветка узкоколейки уходит от клети в тупик.
	for side:int in [-1,1]:
		g.box(Vector3(15.496+side*.414,.063,-8.992),Vector3(.087,.115,1.88),IRON)
		g.box(Vector3(15.496+side*.414,.063,-18.385),Vector3(.087,.115,.226),IRON)
	for j in 3:
		g.box(Vector3(15.496,.024,-8.364-j*.61),Vector3(1.44,.098,.173),BEAM)
	for j in 2:
		var wagon:=Vector3(15.496,.01,-12.018-j*4.169)
		var cart:=G.instance(shell,Landmarks.obtain("ore_cart"),wagon)
		cart.visibility_range_end=73.
		solid(wagon+Vector3.UP*.707,Vector3(1.366,1.439,2.064))
	for x:float in [13.134,17.886]:
		var a:=Vector3(x,.043,-18.484)
		g.rod(a,a+Vector3.UP*1.013,.105,RUST)
		g.rod(a+Vector3.UP*.828,a+Vector3.BACK*.632,.096,SLATE)
	g.box(Vector3(15.51,.886,-18.49),Vector3(5.06,.242,.193),SAFFRON)
	g.box(Vector3(15.51,1.041,-18.49),Vector3(5.094,.11,.214),SNOW)
	solid(Vector3(15.51,.53,-18.492),Vector3(5.061,1.032,.221))
	# Шпалы и крепёж. Торцы смотрят в сторону мастерской.
	for j in 5:
		for i in 8-j:
			var p:=Vector3(26.673+i*.4+j*.2,.184+j*.323,13.838)
			var length_m:=rng.randf_range(4.086,4.514)
			wood.box(p,Vector3(.354,.315,length_m),WALL.lerp(BEAM,rng.randf_range(.15,.82)))
			if i==0 or i==7-j or j==4:
				g.box(p+Vector3.UP*.174,Vector3(.311,.08,length_m-.053),SNOW)
			g.box(p-Vector3.BACK*(.5*length_m),Vector3(.11,.12,.026),RUST)
	solid(Vector3(28.063,.833,13.838),Vector3(3.117,1.678,4.299))
	for z:float in [16.963,-17.251]:
		for i in 7:
			var a:=Vector3(15.23+i*3.43,-.082,z+rng.randf_range(-.87,.74))
			if z<0 and i<2:continue
			g.ellipsoid(a,Vector3(rng.randf_range(2.215,3.17),rng.randf_range(.29,.7),1.737),SNOW,10,5)

func _shift()->void:
	crew("asya",[
		[Vector3(13.127,.093,-5.385),-PI*.5,"paint",8.7],
		[Vector3(13.078,.093,-2.576),-2.37,"watch",2.4],
		[Vector3(13.127,.093,-4.688),-PI*.5,"paint",4.1]
	],[
		[Vector3(13.11,.093,-4.698),-1.66,"watch",4.1],
		[Vector3(13.046,.093,-2.846),.818,"wave",3.9]
	])
	crew("marat",[
		[Vector3(19.316,.108,6.638),PI*.5,"work",7.1],
		[Vector3(19.457,.108,5.489),PI*.5,"measure",3.7],
		[Vector3(19.369,.108,7.728),1.632,"drink",5.2]
	],[
		[Vector3(19.471,.108,6.834),1.51,"drink",6.4],
		[Vector3(19.314,.108,5.496),PI*.5,"work",6.9]
	])
	for i in 2:
		var x:=25.461+1.079*(i*2-1)
		crew("miner"+str(i+1),[
			[Vector3(x+(2*i-1)*.201,.108,-6.979),-.401+.802*i,"work",4.2+1.4*i],
			[Vector3(x,.108,-6.91),.22-.44*i,"warm",1.9],
			[Vector3(x,.108,-6.448),-1.61+PI*i,"talk",3.6]
		])
	crew("keeper",[
		[Vector3(30.553,.108,.625),-PI*.5,"paint",5.9],
		[Vector3(30.576,.108,1.516),-PI*.5,"work",2.5],
		[Vector3(30.409,.108,5.341),-PI*.5,"read",4.3]
	])
	for j in 2:
		crew(["crane","foreman"][j],[[Vector3(BOARD.x,.108,BOARD.z+SEAT*(j*2-1)),PI if j==0 else .0,"sit",6.]])
