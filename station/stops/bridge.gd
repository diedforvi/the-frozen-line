extends "res://station/stops/yard.gd"
## Боковой пролёт. Привод и калитка остаются на настиле, за ограждением
## смотровая люлька ходит по направляющим. Верхний пролёт над поездом
## принадлежит исходному проекту восстановления и свободен на всём ходу.
const Ship=preload("res://station/stops/ship.gd")
const VERMILION:=Color("#b84d2e")
const OCHRE:=Color("#e79a3d")
const SLATE:=Color("#354a4e")
const RIVET:=Color("#81867c")
const SEAT:=Vector3(28.78,0.,5.72)
const LIFT:=2.06
const DRUM:=Vector3(26.56,1.08,3.47)
var basket:Node3D
var rope:Node3D
var spool:Node3D
var pointer:Node3D
var pendants:=[]
var beam:Node3D
var level:=-1
var departure:=.0
var lift_start:=.0

func build()->void:
	_house()
	_sill()
	_workshop()
	_coats()
	_frame()
	_elevator()
	_booth()
	_service()
	_practice_track()
	_walks()
	_stock()
	crew("grisha",[
		[Vector3(16.65,.0,-1.81),1.81,"watch",7.],
		[Vector3(17.484,.0,-1.74),-1.42,"paint",12.],
		[Vector3(17.01,.0,-2.62),.1,"measure",4.]],
		[[Vector3(18.86,.094,-4.43),1.84,"wave",6.],
		[Vector3(21.54,.094,-4.59),-1.54,"watch",7.]])
	crew("welder",[[Vector3(16.899,.0,-10.579),.31,"pull",6.],
		[Vector3(16.899,.0,-10.579),-1.5,"warm",3.9]])
	crew("trolley",[[Vector3(16.18,.173,8.619),PI,"warm",10.],
		[Vector3(17.86,.173,8.27),-1.41,"watch",5.2]])

func _house()->void:
	var mid:=Vector3(20.97,.0,-4.8)
	shelter(mid+Vector3.UP*1.52,Vector3(6.91,3.22,7.01))
	for i in 30:
		wood.box(Vector3(17.777+i*.22,.035,-4.8),Vector3(.213,.118,6.45),WALL.lerp(CHEST,rng.randf_range(.04,.67)))
	solid(mid+Vector3.UP*.021,Vector3(6.6,.146,6.45))
	# Остекление на восток освещает подоконник. На торцевой площадке
	# остаётся сквозной проход к трапу.
	wood.box(Vector3(24.17,.567,-4.8),Vector3(.066,.967,6.43),BEAM)
	wood.box(Vector3(24.17,2.707,-4.8),Vector3(.066,.61,6.43),BEAM)
	for z in [-7.21,-2.39]:wood.box(Vector3(24.17,1.721,z),Vector3(.066,1.414,1.61),BEAM)
	for z in [-7.95,-1.65]:wood.box(Vector3(22.13,1.50,z),Vector3(4.14,2.98,.078),BEAM)
	for i in 15:
		var y:=.184+.194*i
		var c:=TEAL.lerp(MOSS,(i%3)*.116)
		if i<5 or i>11:
			wood.box(Vector3(24.17,y,-4.8),Vector3(.164,.188,6.43),c)
		else:
			for z in [-7.21,-2.39]:
				wood.box(Vector3(24.17,y,z),Vector3(.164,.188,1.61),c)
		for z in [-7.95,-1.65]:
			wood.box(Vector3(22.13,y,z),Vector3(4.14,.188,.166+.009*(i%2)),c)
	solid(Vector3(24.17,1.48,-4.8),Vector3(.164,3.0,6.43))
	glass.box(Vector3(24.17,1.732,-4.8),Vector3(.029,1.39,3.34),PAPER)
	for i in 5:
		wood.box(Vector3(24.077,1.731,-6.43+i*.815),Vector3(.149,1.422,.067),TRIM)
	for y in [1.046,1.98,2.426]:wood.box(Vector3(24.043,y,-4.8),Vector3(.179,.073,3.374),TRIM)
	for side:int in [-1,1]:
		var z:=mid.z+side*3.15
		solid(Vector3(22.13,1.48,z),Vector3(4.14,3.0,.165))
		for x in [17.96,20.06,24.15]:
			wood.box(Vector3(x,1.65,z),Vector3(.198,3.32,.219),WALL)
			g.box(Vector3(x,.23,z),Vector3(.228,.386,.267),IRON)
			wood.box(Vector3(x,1.312,z),Vector3(.216,.32,.231),VERMILION)
			wood.rod(Vector3(x,2.196,z),Vector3(x,3.018,z-.691*side),.133,TRIM)
			wood.rod(Vector3(x,2.18,z),Vector3(x+(.714 if x<20. else -.714),3.061,z),.149,TRIM)
			solid(Vector3(x,1.65,z),Vector3(.198,3.32,.219))
		wood.box(Vector3(20.96,3.038,z),Vector3(7.21,.244,.25),BEAM)
		# Два ската опираются на конёк, свес крыши держат раскосы.
		var rot:=Basis(Vector3.RIGHT,side*.437)
		var r:=Vector3(20.96,4.031,mid.z+1.844*side)
		wood.box(r,Vector3(7.59,.188,4.14),CHEST,rot)
		solid(r,Vector3(7.59,.188,4.14),rot)
		g.box(r+rot.y*.112,Vector3(7.629,.061,4.214),SLATE,rot)
		g.box(r+rot.y*.217,Vector3(7.667,.188,4.232),SNOW,rot)
		for j in 4:
			wood.box(r+Vector3.RIGHT*(-3.71+j*2.479)-rot.y*.088,Vector3(.154,.322,4.204),WALL,rot)
		for j in 8:
			var icicle:=Vector3(17.76+j*.877,3.27,mid.z+side*3.797)
			g.tube(icicle,icicle-Vector3.UP*rng.randf_range(.127,.45),.048,.0,Color("#c1d9e3"),6)
	for x in [17.965,24.169]:
		wood.tri(Vector3(x,2.946,-8.17),Vector3(x,2.946,-1.43),Vector3(x,4.887,-4.8),TEAL)
		wood.box(Vector3(x,3.101,-4.8),Vector3(.27,.22,6.87),TRIM)
	wood.box(Vector3(17.804,3.37,-4.8),Vector3(.176,.794,5.08),FASCIA)
	wood.box(Vector3(17.696,3.37,-4.8),Vector3(.069,.686,4.98),VERMILION)
	for z in [-7.1,-2.5]:
		g.tube(Vector3(17.621,3.372,z),Vector3(17.667,3.372,z),.072,.072,GOLD,9)
	caption("ВЫСОКИЙ МОСТ",Vector3(17.653,3.378,-4.8),.353,-PI*.5,TRIM,64.,true)
	caption("ПРОЛЁТ   194",Vector3(17.931,4.041,-4.8),.164,-PI*.5,TRIM,29.,true)
	fixture(Vector3(18.741,2.79,-4.8),1.81,.302)
	fixture(Vector3(22.419,2.741,-4.8),1.79,.235)

func _sill()->void:
	wood.box(Vector3(23.688,1.08,-4.8),Vector3(.89,.126,3.612),CHEST)
	wood.box(Vector3(23.26,1.017,-4.8),Vector3(.065,.086,3.63),TRIM)
	for z in [-6.332,-3.268]:
		wood.rod(Vector3(24.062,.399,z),Vector3(23.34,1.037,z),.116,WALL)
	solid(Vector3(23.7,.553,-4.8),Vector3(.88,1.162,3.61))
	Ship.model(wood,Vector3(23.588,1.14,-4.79),1.67)
	Ship.model(wood,Vector3(23.722,1.14,-5.875),.84,false,-.27)
	Ship.model(wood,Vector3(23.673,1.14,-3.617),.72,false,.321)
	caption("АРКАДИЙ",Vector3(23.399,1.267,-5.076),.043,-PI*.5,PAPER,5.,true)
	# Три риски на борту выведены той же краской, что и имя на корме.
	for j in 3:
		g.box(Vector3(23.43,1.216+.027*j,-4.568),Vector3(.028,.009,.067),PAPER)
	point("models","Рассмотреть кораблики",Vector3(23.549,1.327,-4.8),Vector3(.738,.651,3.26))
	# Стружка, расщеплённая рейка и оставленный нож.
	for i in 12:
		var p:=Vector3(rng.randf_range(23.327,23.58),1.155,rng.randf_range(-6.48,-5.709))
		wood.box(p,Vector3(.013,.014,rng.randf_range(.041,.135)),GOLD,Basis(Vector3.UP,rng.randf_range(-1.,1.)))
	wood.box(Vector3(23.409,1.164,-3.7),Vector3(.042,.043,.19),BEAM)
	g.box(Vector3(23.409,1.158,-3.552),Vector3(.033,.016,.105),RIVET)

func _workshop()->void:
	var p:=Vector3(22.7,.1,-7.123)
	for side:int in [-1,1]:
		g.box(p+Vector3(side*.31,.094,.0),Vector3(.073,.193,.622),IRON)
	g.box(p+Vector3.UP*.59,Vector3(.83,.82,.71),IRON)
	solid(p+Vector3.UP*.518,Vector3(.831,1.011,.711))
	for y in [.18,1.]:g.box(p+Vector3.UP*y,Vector3(.921,.065,.767),RUBBER)
	g.box(p+Vector3(-.442,.62,.0),Vector3(.085,.406,.497),RUBBER)
	light.box(p+Vector3(-.487,.622,.0),Vector3(.011,.25,.33),Color("#fe8b39"))
	for j in 4:g.box(p+Vector3(-.51,.625,-.157+j*.101),Vector3(.042,.259,.023),IRON)
	bulb(p+Vector3(-.62,.66,.0),1.45,3.24,Color("#ffc067"),true)
	g.drum(p+Vector3.UP*3.25,.126,4.65,IRON,14)
	g.drum(p+Vector3.UP*5.53,.22,.076,SLATE,12)
	g.drum(p+Vector3.UP*5.69,.35,.17,VERMILION,12,.06)
	g.drum(p+Vector3.UP*5.786,.273,.114,SNOW,12,.073)
	for j in 7:
		var log_pos:=p+Vector3(.729+.166*(j%3),.084+.155*floori(j/3.),.0)
		wood.tube(log_pos-Vector3.BACK*.322,log_pos+Vector3.BACK*.322,.09,.078,CHEST,7)
	# Альбом образцов эмали и вымытые кисти у боковой стены.
	wood.box(Vector3(22.14,.934,-1.99),Vector3(2.94,.104,.68),CHEST)
	for x in [20.84,23.44]:
		wood.box(Vector3(x,.496,-1.973),Vector3(.109,.919,.554),WALL)
	solid(Vector3(22.14,.521,-1.99),Vector3(2.96,.97,.68))
	for i in 4:
		var ink:Color=[OCHRE,LIME,VERMILION,SLATE][i]
		g.drum(Vector3(21.104+i*.38,1.122,-1.976),.164,.266,ink,10)
		g.drum(Vector3(21.104+i*.38,1.254,-1.976),.17,.029,RIVET,10)
		g.drum(Vector3(21.104+i*.38,1.266,-1.976),.148,.016,ink,10)
		wood.rod(Vector3(21.104+i*.38,1.155,-1.976),Vector3(20.963+i*.38,1.522,-1.963),.031,CHEST)
	for i in 6:
		wood.box(Vector3(22.88,1.024+i*.006,-1.994),Vector3(.353,.012,.245),PAPER,Basis(Vector3.UP,i*.12))
	caption("МАЛЯРНАЯ",Vector3(21.963,1.906,-1.752),.157,PI,TRIM)

func _frame()->void:
	# Ферма выносит смотровой пост к внешней опоре. Каждый пояс имеет
	# свою отбортовку. В нижнем остался не закрашенный при ремонте участок.
	for z in [2.46,8.98]:
		for x in [28.78,31.43]:
			g.box(Vector3(x,4.27,z),Vector3(.34,8.54,.414),SLATE)
			g.box(Vector3(x,.24,z),Vector3(.71,.44,.75),IRON)
			g.box(Vector3(x,.53,z),Vector3(.63,.14,.67),OCHRE)
			for side:int in [-1,1]:
				g.box(Vector3(x+.177*side,4.29,z),Vector3(.064,8.57,.571),VERMILION)
			for i in 3:
				g.box(Vector3(x,1.744+2.06*i,z),Vector3(.493,1.59,.523),FASCIA)
				for s:int in [-1,1]:
					g.box(Vector3(x-.248,1.744+2.06*i,z+s*.147),Vector3(.05,.241,.077),RIVET)
		for j in 4:
			var a:=Vector3(28.84,.517+2.018*j,z)
			var b:=a+Vector3(2.528,0,0)
			g.rod(a,b+Vector3.UP*2.03,.181,SLATE)
			g.rod(b,a+Vector3.UP*2.03,.153,VERMILION)
			g.rod(a,b,.163,IRON)
		g.rod(Vector3(28.78,6.12,z),Vector3(28.78,7.88,5.72),.188,VERMILION)
		g.box(Vector3(30.1,8.17,z),Vector3(4.09,.648,.42),SLATE)
	for x in [28.78,31.43]:
		g.box(Vector3(x,7.863,5.72),Vector3(.44,.304,8.21),VERMILION)
		g.box(Vector3(x,8.52,5.72),Vector3(.44,.228,8.22),VERMILION)
		g.box(Vector3(x,8.69,5.72),Vector3(.49,.138,8.27),SNOW)
		for i in 16:
			var a:=Vector3(x,7.964+.514*(i%2),1.656+.508*i)
			g.rod(a,a+Vector3(.0,.514*(1-2*(i%2)),.508),.123,SLATE)
	for j in 3:
		var y:=1.753+LIFT*j
		g.box(Vector3(31.421,y,5.72),Vector3(.188,1.587,6.52),SLATE)
		for side:int in [-1,1]:
			var edge:=y+.761*side
			g.box(Vector3(31.421,edge,5.72),Vector3(.442,.072,6.57),VERMILION)
			for i in 12:
				g.tube(Vector3(31.318,y+.625*side,2.966+i*.5),Vector3(31.343,y+.625*side,2.966+i*.5),.041,.051,RIVET,7)
		if j>0:
			for i in 3:
				g.box(Vector3(31.271,y-.39+i*.386,5.72),Vector3(.142,.158,1.59),IRON)
	# Контур старой краски идёт за рисунком, следы кисти обрываются у него.
	var green:=Color("#638783")
	var stencil:=[Vector2(-1.123,.137),Vector2(-.938,-.399),Vector2(.818,-.451),
		Vector2(1.195,.132),Vector2(.713,.295),Vector2(.593,.681),Vector2(-.511,.692),Vector2(-.723,.344)]
	var origin:=Vector3(31.313,1.6,5.72)
	for i in stencil.size():
		var a:Vector2=stencil[i]
		var b:Vector2=stencil[(i+1)%stencil.size()]
		var pa:=origin+Vector3(0.,a.y,a.x)
		var pb:=origin+Vector3(0.,b.y,b.x)
		g.tri(origin,pb,pa,green)
		for j in 5:
			var off:=pa.lerp(pb,.2*j)
			g.rod(off,off+(pb-pa)*rng.randf_range(.04,.278),rng.randf_range(.029,.044),green)
	Ship.drawing(g,origin+Vector3.LEFT*.023,2.04)
	beam=Node3D.new()
	shell.add_child(beam)
	var lit:=G.new()
	for z in [2.46,8.98]:
		g.drum(Vector3(28.78,8.995,z),.241,.71,IRON,9)
		lit.drum(Vector3(28.78,9.039,z),.252,.346,GLINT,9)
		g.drum(Vector3(28.78,9.383,z),.28,.157,VERMILION,9,.17)
		g.drum(Vector3(28.78,9.509,z),.251,.112,SNOW,9,.04)
	lit.node(beam,G.material(true),false)
	bulb(Vector3(29.985,2.68,5.72),2.37,5.37,Color("#ffe6b4"),true)

func _elevator()->void:
	# Верхние блоки неподвижны. Концы канатов и каретка сходятся
	# даже посередине хода, при возврате на другой уровень и на паузе.
	var cabin:=G.new()
	var lines:=G.new()
	for side:int in [-1,1]:
		var z:=side*1.526
		g.tube(Vector3(28.46,7.522,5.72+z),Vector3(29.09,7.522,5.72+z),.282,.282,SLATE,16)
		g.tube(Vector3(28.414,7.522,5.72+z),Vector3(29.114,7.522,5.72+z),.118,.118,OCHRE,10)
		lines.tube(Vector3(.0,.0,z),Vector3(.0,-1.,z),.038,.038,RUBBER,7)
		cabin.rod(Vector3(-.801,.021,z),Vector3(.0,2.24,z),.089,IRON)
		cabin.rod(Vector3(.801,.021,z),Vector3(.0,2.24,z),.089,IRON)
		cabin.tube(Vector3(-.116,2.236,z),Vector3(.116,2.236,z),.127,.127,OCHRE,11)
		cabin.box(Vector3(.788*side,.828,.0),Vector3(.078,.082,3.191),OCHRE)
		cabin.box(Vector3(.788*side,.438,.0),Vector3(.062,.066,3.197),SLATE)
		for j in [-1,1]:
			cabin.box(Vector3(.788*side,.423,.96*j),Vector3(.089,.869,.089),SLATE)
	for j in 7:
		cabin.box(Vector3(.0,-.041,-1.47+.49*j),Vector3(1.694,.104,.469),GREY)
	cabin.box(Vector3(.0,.033,.0),Vector3(1.763,.184,3.314),VERMILION)
	for j in 8:cabin.box(Vector3(-.89,.034,-1.462+j*.407),Vector3(.027,.181,.178),OCHRE,Basis(Vector3.RIGHT,.29))
	basket=cabin.node(shell,surface("iron"))
	rope=lines.node(shell,surface("iron"))
	rope.position=SEAT+Vector3.UP*7.52
	solid(Vector3(29.388,4.345,5.72),Vector3(5.942,8.69,7.23))
	# На каждом борту одинаковый зазор до движущейся люльки.
	for z in [2.187,9.253]:
		for x in [26.561,28.652,30.493,32.19]:g.box(Vector3(x,.57,z),Vector3(.095,1.14,.095),SLATE)
		for y in [.602,1.139]:g.box(Vector3(29.38,y,z),Vector3(5.763,.08,.08),OCHRE)
	for z in [2.187,4.709,6.731,9.253]:
		g.box(Vector3(26.56,.731,z),Vector3(.14,1.464,.14),SLATE)
		g.box(Vector3(26.56,1.491,z),Vector3(.169,.071,.169),OCHRE)
	for y in [.251,.75,1.25]:
		g.box(Vector3(26.555,y,3.455),Vector3(.12,.098,2.525),SLATE)
		g.box(Vector3(26.555,y,7.992),Vector3(.12,.098,2.525),SLATE)
		g.box(Vector3(26.555,y,5.72),Vector3(.08,.053,1.957),OCHRE)
	g.box(Vector3(26.448,.933,5.72),Vector3(.139,.58,1.683),VERMILION)
	g.box(Vector3(26.356,.938,5.72),Vector3(.055,.485,1.591),SLATE)
	caption("ЛЮЛЬКА",Vector3(26.319,.937,5.72),.193,-PI*.5,TRIM,19.,true)
	# Визир направлен от калитки на опору.
	g.tube(Vector3(26.261,1.421,5.72),Vector3(26.752,1.421,5.72),.111,.131,IRON,14)
	g.tube(Vector3(26.191,1.421,5.72),Vector3(26.315,1.421,5.72),.129,.128,BRASS,16)
	glass.tube(Vector3(26.157,1.421,5.72),Vector3(26.177,1.421,5.72),.076,.076,TEAL,17)
	g.tube(Vector3(26.168,1.421,5.72),Vector3(26.198,1.421,5.72),.111,.111,RUBBER,18)
	g.tube(Vector3(26.162,1.421,5.72),Vector3(26.171,1.421,5.72),.079,.079,TEAL,17)
	light.ellipsoid(Vector3(26.156,1.457,5.678),Vector3(.004,.016,.009),GLINT,6,3)
	g.box(Vector3(26.519,1.276,5.72),Vector3(.18,.16,.154),SLATE)
	point("cradle","Посмотреть из люльки",Vector3(26.331,1.12,5.72),Vector3(.481,1.074,1.946))

func _booth()->void:
	g.box(DRUM+Vector3(0.,-.073,0.),Vector3(.442,1.923,1.636),TEAL)
	g.box(DRUM+Vector3(-.256,.0,.0),Vector3(.096,1.751,1.527),LIME)
	g.box(DRUM+Vector3(.0,.946,.0),Vector3(.842,.121,1.845),SLATE)
	g.box(DRUM+Vector3(.0,1.042,.0),Vector3(.821,.082,1.858),SNOW)
	caption("ПРИВОД",DRUM+Vector3(-.316,.666,.0),.146,-PI*.5,IRON,18.)
	g.box(DRUM+Vector3(-.327,.0,-.508),Vector3(.073,1.003,.343),IRON)
	for i in 3:caption(["I","II","III"][i],DRUM+Vector3(-.372,-.324+i*.324,-.543),.136,-PI*.5,GLINT,13.,true)
	for i in 4:
		g.box(DRUM+Vector3(-.307,-.483-.047*i,.18),Vector3(.032,.025,.646),SLATE)
	for s:int in [-1,1]:
		for j:int in [-1,1]:
			var p:=DRUM+Vector3(-.31,.799*s,.694*j)
			g.tube(p+Vector3.LEFT*.027,p,.032,.031,BRASS,6)
		g.box(DRUM+Vector3(-.129,.567*s,.832),Vector3(.194,.068,.071),SLATE)
	var arrow:=G.new()
	arrow.tri(Vector3(.0,.0,-.091),Vector3(.0,-.079,.062),Vector3(.0,.079,.062),Color("#ffb03d"))
	pointer=arrow.node(shell,G.material(true),false)
	var crank:=G.new()
	for i in 16:
		var a:=Vector3(.0,.351*cos(i*TAU/16.),.351*sin(i*TAU/16.))
		var b:=Vector3(.0,.351*cos((i+1)*TAU/16.),.351*sin((i+1)*TAU/16.))
		crank.tube(a,b,.028,.028,VERMILION,6)
		if i%4==0:crank.rod(Vector3.ZERO,a,.061,SLATE)
	crank.tube(Vector3.LEFT*.079,Vector3.RIGHT*.145,.085,.085,BRASS,11)
	crank.tube(Vector3.UP*.351,Vector3(-.189,.351,.0),.033,.043,RUBBER,11)
	spool=crank.node(shell,surface("iron"))
	spool.position=DRUM+Vector3(-.448,.0,.186)
	point("winch","Повернуть привод люльки",DRUM+Vector3(-.396,.053,.0),Vector3(.613,1.657,1.579))
	solid(DRUM+Vector3(-.238,.0,.0),Vector3(.466,2.148,1.587))

func animate(t:float,s:Dictionary)->void:
	var target:=clampi(s.get("level",2),0,2)
	var height:=.243+LIFT*target
	if level!=target:
		lift_start=basket.position.y if level>=0 else height
		departure=t
		level=target
	var y:=lerpf(lift_start,height,smoothstep(.0,.32+absf(lift_start-height)*.375,t-departure))
	if not is_equal_approx(basket.position.y,y):
		basket.position=SEAT+Vector3.UP*y
		rope.scale.y=7.52-y-2.236
		spool.rotation.x=-y*1.927
		pointer.position=DRUM+Vector3(-.388,-.324+.324*(y-.243)/LIFT,-.365)
	beam.visible=s.get("done",false)
	for i in pendants.size():
		pendants[i].rotation.x=.039*sin(t*1.18+1.491*i)+.025*sin(t*2.075)

func _service()->void:
	# У сварщицы к концу работы остаётся моток с тянущимся за ним хвостом.
	var p:=Vector3(16.818,.644,-11.415)
	g.tube(p-Vector3.RIGHT*.269,p+Vector3.RIGHT*.269,.325,.325,RUBBER,15)
	for side:int in [-1,1]:
		var pad:=p+Vector3.RIGHT*side*.275
		g.tube(pad,pad+Vector3.RIGHT*.037*side,.42,.42,VERMILION,15)
		g.tube(pad,pad+Vector3.RIGHT*.143*side,.089,.089,RIVET,10)
		for j in [-1,1]:
			g.rod(pad+Vector3.RIGHT*.087*side,pad+Vector3(.087*side,-.641,.489*j),.063,SLATE)
	for j in 17:
		var prev:=p+Vector3(.031*j-.255,.333,.0)
		for i in 14:
			var a:=TAU*(i+1)/14.
			var tip:=p+Vector3(.031*j-.255,.333*cos(a),.333*sin(a))
			g.rod(prev,tip,.024,Color("#665142") if j%3==0 else IRON)
			prev=tip
	solid(p,Vector3(.899,1.153,.855))
	var line:=[Vector3(16.846,.381,-11.612),Vector3(16.846,.041,-12.051),
		Vector3(17.62,.041,-12.46),Vector3(19.587,.041,-12.754),Vector3(20.3,.492,-12.66)]
	for i in range(1,line.size()):g.rod(line[i-1],line[i],.046,RUBBER)
	p=Vector3(20.848,.0,-12.78)
	g.box(p+Vector3.UP*.542,Vector3(1.151,.823,.964),OCHRE)
	g.box(p+Vector3.UP*.952,Vector3(1.233,.083,1.018),SLATE)
	for i in 7:g.box(p+Vector3(.0,.383+.069*i,.485),Vector3(.716,.038,.045),RUBBER)
	for x in [-.415,.415]:
		g.tube(p+Vector3(x,.174,-.561),p+Vector3(x,.174,.56),.176,.176,IRON,9)
		var c:=p+Vector3(x*.633,1.,-.08)
		g.drum(c+Vector3.UP*.63,.204,1.241,TEAL if x<0 else VERMILION)
		g.drum(c+Vector3.UP*1.324,.204,.163,TEAL if x<0 else VERMILION,12,.053)
		g.drum(c+Vector3.UP*1.426,.071,.111,BRASS,8)
		g.drum(c+Vector3.UP*1.499,.103,.034,IRON,9)
	solid(p+Vector3.UP*1.242,Vector3(1.195,2.477,.933))
	# Перевозные козлы с запасным двутавром.
	for x in [24.4,29.3]:
		for side:int in [-1,1]:
			wood.rod(Vector3(x,.0,-13.6+.57*side),Vector3(x,.968,-13.6-.102*side),.133,WALL)
			wood.box(Vector3(x,.892,-13.6+.255*side),Vector3(.245,.148,.51),CHEST)
	g.box(Vector3(26.82,1.327,-13.6),Vector3(7.46,.698,.12),SLATE)
	for y in [1.01,1.684]:g.box(Vector3(26.82,y,-13.6),Vector3(7.465,.074,.572),VERMILION)
	solid(Vector3(26.82,.846,-13.6),Vector3(7.47,1.721,.786))

func _practice_track()->void:
	# Короткая поперечная ветка с салазками и моторной дрезиной.
	var p:=Vector3(16.18,.0,11.284)
	for i in 19:wood.box(p+Vector3(.0,.039,-4.372+i*.602),Vector3(2.932,.111,.219),BEAM)
	# Обход у двигателя со стороны машиниста вровень с головкой рельса.
	for j in 7:
		var z:=7.727+j*.213
		for span in [[14.78,15.38],[15.533,16.827],[16.98,18.425]]:
			wood.box(Vector3((span[0]+span[1])*.5,.129,z),Vector3(span[1]-span[0],.088,.201),WALL.lerp(CHEST,.187*(j%3)))
	solid(Vector3(16.602,.081,8.366),Vector3(3.645,.184,1.491))
	for side:int in [-1,1]:
		g.box(p+Vector3(.724*side,.131,1.0),Vector3(.098,.094,11.307),RIVET)
		for z in [-1.46,1.46]:
			g.tube(p+Vector3(.613*side,.484,z),p+Vector3(.867*side,.484,z),.313,.313,IRON,14)
			g.tube(p+Vector3(.859*side,.484,z),p+Vector3(.899*side,.484,z),.147,.147,VERMILION,10)
	g.box(p+Vector3(.0,.784,.0),Vector3(2.21,.244,4.23),SLATE)
	g.box(p+Vector3(.0,.924,.0),Vector3(2.234,.053,4.267),BEAM)
	g.box(p+Vector3(.0,1.293,-1.521),Vector3(1.439,.768,1.194),VERMILION)
	g.box(p+Vector3(.0,1.722,-1.521),Vector3(1.488,.119,1.243),FASCIA)
	g.drum(p+Vector3(.0,1.842,-1.983),.116,.132,BRASS,12)
	for i in 11:g.box(p+Vector3(-.461+i*.093,1.307,-2.131),Vector3(.056,.514,.064),IRON)
	for s:int in [-1,1]:
		g.tube(p+Vector3(s*.771,1.318,-1.996),p+Vector3(s*.771,1.318,-2.232),.145,.147,SLATE,12)
		light.tube(p+Vector3(s*.771,1.318,-2.23),p+Vector3(s*.771,1.318,-2.245),.109,.109,GLINT,12)
		for z in [-.79,1.81]:
			g.box(p+Vector3(s*.923,1.856,z),Vector3(.119,1.81,.119),TEAL)
		wood.box(p+Vector3(.919*s,1.307,.46),Vector3(.12,.72,2.739),TEAL)
		wood.box(p+Vector3(.919*s,2.067,1.052),Vector3(.12,.816,1.522),TEAL)
		glass.box(p+Vector3(.923*s,2.054,-.252),Vector3(.04,.844,1.067),RIVET)
	glass.box(p+Vector3(.0,2.06,-.784),Vector3(1.799,.912,.046),RIVET)
	g.box(p+Vector3(.0,2.074,-.79),Vector3(.082,1.19,.084),TEAL)
	wood.box(p+Vector3(.0,1.769,1.811),Vector3(1.911,1.709,.151),TEAL)
	g.box(p+Vector3(.0,2.599,.537),Vector3(2.314,.222,3.072),SLATE)
	g.box(p+Vector3(.0,2.772,.537),Vector3(2.332,.138,3.095),SNOW)
	wood.box(p+Vector3(.0,1.515,.516),Vector3(1.696,.16,.51),CHEST)
	wood.box(p+Vector3(.0,1.86,.728),Vector3(1.696,.631,.082),CHEST)
	solid(p+Vector3(.0,1.404,.0),Vector3(2.122,2.784,4.284))
	caption("ПЧ   194",p+Vector3(1.001,2.092,1.073),.149,PI*.5,TRIM)
	for j in 2:
		var q:=p+Vector3(.724*(2*j-1),.719,5.731)
		g.rod(q+Vector3.DOWN*.64,q+Vector3(.0,.314,-.436),.193,SLATE)
		g.rod(q+Vector3(.0,-.611,1.003),q+Vector3(.0,.314,-.436),.193,SLATE)
	g.box(p+Vector3(.0,1.044,5.328),Vector3(2.07,.244,.237),VERMILION)
	solid(p+Vector3(.0,.562,5.78),Vector3(2.03,1.146,1.462))

func _walks()->void:
	# Обходчик успел прокрасить только половину прохода. Ширина
	# сухой стороны позволяет пройти, не наступая на свежую эмаль.
	for j in 46:
		var x:=12.515+j*.223
		var wet:=-1 if j<23 else 1
		for side:int in [-1,1]:
			var c:=BEAM.lerp(GREY,rng.randf_range(.15,.55))
			if wet==side:c=VERMILION.lerp(FASCIA,rng.randf_range(.05,.46))
			wood.box(Vector3(x,.009,.13+.505*side),Vector3(.215,.064,1.005),c)
			g.drum(Vector3(x,.041,.13+.851*side),.014,.006,IRON,5)
	trail([Vector3(22.207,.007,.13),Vector3(25.449,.007,4.716)],2.018)
	trail([Vector3(14.98,.004,-.873),Vector3(14.98,.004,-5.514)],1.583)
	trail([Vector3(15.766,.004,-4.73),Vector3(17.74,.004,-4.73)],1.583)
	# На растяжке над входом к приводу покачиваются три переноски.
	for side:int in [-1,1]:
		var p:=Vector3(20.07,.0,-1.276) if side<0 else Vector3(26.367,.0,8.061)
		g.drum(p+Vector3.UP*2.235,.107,4.49,IRON,9)
		g.drum(p+Vector3.UP*.644,.118,1.142,VERMILION,9)
		g.drum(p+Vector3.UP*4.449,.176,.18,BRASS,9)
		solid(p+Vector3.UP*2.234,Vector3(.262,4.475,.262))
	var a:=Vector3(20.07,4.378,-1.276)
	var b:=Vector3(26.367,4.378,8.061)
	var last:=a
	for k in range(1,17):
		var pos:=a.lerp(b,k/16.)-Vector3.UP*(.614*sin(k*PI/16.))
		g.rod(last,pos,.024,RUBBER)
		last=pos
		if k%4==0 and k<16:
			var lamp:=Node3D.new()
			shell.add_child(lamp)
			lamp.position=pos
			var cap:=G.new()
			cap.drum(Vector3.DOWN*.224,.023,.451,RUBBER,6)
			cap.drum(Vector3.DOWN*.433,.236,.166,SLATE,11,.064)
			cap.drum(Vector3.DOWN*.497,.254,.028,OCHRE,11)
			cap.node(lamp,surface("iron"))
			var bulb_shape:=G.new()
			bulb_shape.ellipsoid(Vector3.DOWN*.543,Vector3(.093,.131,.093),GLINT,8,4)
			bulb_shape.node(lamp,G.material(true),false)
			if k!=8:bulb(pos-Vector3.UP*.714,2.997,6.481)
			pendants.append(lamp)

func _coats()->void:
	# Пока на пролёте идёт работа, у печки сохнут вещи смены.
	wood.box(Vector3(21.046,1.978,-7.821),Vector3(1.776,.143,.081),CHEST)
	for i in 3:
		var p:=Vector3(20.398+.618*i,2.03,-7.722)
		g.rod(p+Vector3(.0,-.072,-.116),p+Vector3(.0,.017,.103),.029,BRASS)
		if i==0:
			wood.ellipsoid(p,Vector3(.168,.105,.147),MOSS,10,5)
			wood.box(p+Vector3(.0,-.076,.091),Vector3(.33,.04,.204),SLATE)
		elif i==1:
			wood.box(p+Vector3(.0,-.458,.038),Vector3(.362,.896,.116),FASCIA)
			for s:int in [-1,1]:
				wood.rod(p+Vector3(.171*s,-.039,.0),p+Vector3(.255*s,-.672,.0),.132,FASCIA)
				wood.box(p+Vector3(.104*s,-.617,.097),Vector3(.108,.11,.016),WALL)
			wood.box(p+Vector3(.0,-.194,.101),Vector3(.362,.097,.012),TRIM)
		else:
			for side:int in [-1,1]:
				wood.rod(p+Vector3(.0,-.019,.044),p+Vector3(side*.096,-.66-.161*side,.091),.128,OCHRE,.059)
				for k in 6:
					wood.rod(p+Vector3(side*.096-.052+.021*k,-.66-.161*side,.081),
						p+Vector3(side*.096-.061+.024*k,-.741-.161*side,.086),.012,CHEST)
	# Узкая лавка, стоптанные ботинки, термос и жестяная чашка.
	wood.box(Vector3(21.046,.552,-7.546),Vector3(1.86,.084,.524),CHEST)
	for side:int in [-1,1]:
		wood.box(Vector3(21.046+.833*side,.324,-7.546),Vector3(.079,.454,.45),WALL)
		wood.box(Vector3(20.972+.158*side,.244,-7.49),Vector3(.174,.236,.181),WALL)
		wood.ellipsoid(Vector3(20.972+.158*side,.192,-7.382),Vector3(.101,.096,.201),BEAM,7,4)
	solid(Vector3(21.046,.318,-7.546),Vector3(1.847,.558,.554))
	var q:=Vector3(20.388,.594,-7.466)
	g.drum(q+Vector3.UP*.172,.073,.345,TEAL,12)
	g.drum(q+Vector3.UP*.362,.073,.047,RIVET,12,.061)
	g.drum(q+Vector3.UP*.414,.062,.059,IRON,12)
	g.drum(q+Vector3(.195,.058,.0),.056,.116,TRIM,9)
	g.drum(q+Vector3(.195,.115,.0),.047,.005,BEAM,9)
	g.box(q+Vector3(.26,.061,.0),Vector3(.055,.058,.017),TRIM)
	# Резервный плафон висит со стороны непросохшего участка настила.
	g.rod(Vector3(17.957,2.746,-1.65),Vector3(17.241,2.746,-1.65),.058,IRON)
	fixture(Vector3(17.248,2.538,-1.65),.223,.198)
	wood.box(Vector3(22.388,1.971,-1.516),Vector3(2.62,.527,.082),WALL)
	caption("ЛЮЛЬКА",Vector3(22.159,1.974,-1.461),.228,.0,TRIM,21.,true)
	for s:int in [-1,1]:
		light.rod(Vector3(23.395,1.977,-1.455),Vector3(23.184,1.977+.124*s,-1.455),.047,TRIM)
	light.box(Vector3(23.19,1.977,-1.455),Vector3(.391,.042,.034),TRIM)
	for i in 6:
		wood.box(Vector3(20.778+.526*i,.382,-1.524),Vector3(.489,.515,.059),BEAM)

func _stock()->void:
	# Ограждённые места для ремонта вдоль наружной кромки, недалеко
	# от дрезины и от конца сварочного кабеля.
	for x in [24.5,26.86,29.22]:
		var p:=Vector3(x,.0,14.4+(x-26.86)*.38)
		g.drum(p+Vector3.UP*.708,.715,1.28,RUBBER,13)
		for j in 11:g.drum(p+Vector3.UP*(.127+.112*j),.74,.043,SLATE,13)
		for y in [.08,1.353]:
			wood.drum(p+Vector3.UP*y,.912,.146,CHEST,13)
			g.drum(p+Vector3.UP*y,.927,.037,IRON,13)
		g.drum(p+Vector3.UP*1.453,.165,.082,RUBBER,9)
		for i in 5:
			var a:=i*TAU/5.
			g.drum(p+Vector3(.473*cos(a),1.457,.473*sin(a)),.044,.088,IRON,6)
		solid(p+Vector3.UP*.719,Vector3(1.649,1.451,1.649))
	for i in 8:
		var p:=Vector3(36.893,.0,-18.54+i*4.86)
		g.ellipsoid(p-Vector3.UP*.144,Vector3(.991,.337,1.62+rng.randf()),SNOW,7,4)
	# Ведро, обрезок ветоши и складная табличка.
	var sign_at:=Vector3(17.663,.0,1.762)
	for s:int in [-1,1]:
		wood.box(sign_at+Vector3(s*.183,.398,.0),Vector3(.044,.845,1.151),OCHRE,Basis(Vector3.BACK,s*.379))
	wood.box(sign_at+Vector3.UP*.799,Vector3(.099,.087,1.193),WALL)
	caption("ОКРАШЕНО",sign_at+Vector3(-.224,.387,.0),.126,-PI*.5,IRON,11.).rotation.x=-.379
	var can:=sign_at+Vector3(-.585,.0,.411)
	g.drum(can+Vector3.UP*.169,.171,.29,SLATE,12,.191)
	g.drum(can+Vector3.UP*.314,.197,.025,RIVET,12)
	g.drum(can+Vector3.UP*.329,.181,.012,VERMILION,12)
	wood.rod(can+Vector3(.0,.24,.0),can+Vector3(-.158,.486,.125),.042,CHEST)
	solid(sign_at+Vector3(-.127,.413,.0),Vector3(1.177,.825,1.186))
