extends "res://station/stops/yard.gd"
## Сосновая. Веранда стоит отдельно от основания лесопилки, справа от
## крыльца можно обогнуть цех и выйти к раздаточному окну и лесовозу.
const FIR=Color("#234639")
const RED=Color("#a43b29")
const OCHRE=Color("#dc943d")
const NUT=Color("#613521")
const CREAM=Color("#f5deaa")
const STEEL=Color("#546165")
const GLOW=Color("#ffd690")
const CENTER:=-3.55
const DECK:=.48
const BUCKET:=Vector3(19.73,DECK,-.32)
const TRUCK:=Vector3(30.02,0.,11.18)
const TURN:=-.29
var bench:Node3D
var meal:Node3D
var gauge:Node3D
var bubble:Node3D
var apron:Node3D
var trolley:Node3D
var shoe:Node3D
var crust:=[]
var chip_kg:Array=[]

func build()->void:
	_house()
	_roof()
	_porch()
	_seat()
	_level()
	_tools()
	_canteen()
	_loading()
	_lorry()
	_edges()
	_shift()

func animate(t:float,s:Dictionary)->void:
	var loose:=not bool(s.get("done",false))
	var lunch:bool=s.get("returned",false)
	var laid:bool=s.get("plank",false) or not loose
	var tilt:=.035 if loose else .0
	var shake:=.012*sin(t*4.6)*(1.-smoothstep(.85,2.1,fmod(t,5.6))) if loose else .0
	bench.rotation.x=shake
	bench.position.y=DECK+absf(sin(shake))*1.82
	meal.visible=lunch
	# Когда на скамье сидят, область осмотра кончается на сиденье.
	# У экземпляра своя форма, общий шаблон не меняется.
	var target:StaticBody3D=props.bench
	var height:=.708 if lunch else 1.03
	if not is_equal_approx(target.position.y,height):
		var hit:CollisionShape3D=target.get_child(0)
		var fresh:=BoxShape3D.new()
		fresh.size=Vector3(.781,.5 if lunch else 1.146,4.67)
		hit.shape=fresh
		target.position.y=height
	apron.rotation.x=tilt
	apron.position.y=DECK-1.95*sin(tilt)
	shoe.rotation.x=.21 if loose else .0
	shoe.position.z=-1.49 if loose else -1.6
	gauge.rotation.x=tilt if laid else .0
	gauge.position=Vector3(17.16,apron.position.y+.824,CENTER) if laid else Vector3(16.94,.97,CENTER)
	bubble.position.z=-.071 if laid and loose else .0
	var chips:int=s.get("chips",0)
	for i in crust.size():crust[i].visible=i>=chips and loose
	# Накат от одного укладчика к другому. После разгона тележка
	# замедляется до полной остановки и полсекунды стоит у рук.
	var u:=maxf(.0,fposmod(t,5.)-.6)
	var distance:=3.5/2.2*(u*u if u<.5 else 2.2-(4.4-u)*(4.4-u)/7.8)
	trolley.position.x=21.4 if lunch else (19.65+distance if fposmod(t,10.)<5. else 23.15-distance)

func _shift()->void:
	# Пока смена не вернулась, у скамьи свободен центральный пролёт.
	# Укладчики подталкивают тележку с концов короткого приёмного стола.
	crew("egor",[
		[Vector3(19.34,DECK,-.98),-.59,"measure",8.7],
		[Vector3(19.41,DECK,-2.14),-1.46,"work",4.1],
		[Vector3(19.34,DECK,-.98),1.2,"watch",6.2]
	],[[BUCKET,1.21,"sit",18.]])
	crew("sawyer",[
		[Vector3(24.45,0.,3.59),-1.18,"talk",8.1],
		[Vector3(23.23,0.,3.36),1.91,"sweep",6.2]
	],_lunch(0))
	crew("cook",[
		[Vector3(25.71,0.,3.14),1.83,"talk",5.5],
		[Vector3(26.63,0.,3.2),-.23,"work",5.1]
	],_lunch(1))
	crew("stacker1",[[Vector3(18.424,0.,10.26),-PI*.5,"pull",5.]],_lunch(2))
	crew("stacker2",[[Vector3(24.376,0.,10.26),PI*.5,"pull",5.]],_lunch(3))
	crew("trucker",[
		[Vector3(26.34,0.,8.17),-2.71,"sweep",7.31],
		[Vector3(27.54,0.,8.18),3.12,"work",6.1]
	],_lunch(4))

func _lunch(i:int)->Array:
	return [[Vector3(20.36,DECK,CENTER+(i-2)*.844),PI*.5,"sit",20.]]

func _house()->void:
	# Подоконники и боковая раздача обращены во двор. Внутренность
	# кухни недоступна, силуэты утвари читаются через тёплые стёкла.
	var mid:=Vector3(25.875,2.04,CENTER)
	var size:=Vector3(6.65,4.12,10.2)
	solid(mid,size)
	wood.box(mid,size,NUT)
	for j in 17:
		var y:float=.54+j*.212
		var stain:=CHEST.lerp(NUT,rng.randf_range(.04,.39))
		wood.box(Vector3(mid.x,y,CENTER),Vector3(6.741,.205,10.29),stain)
	g.box(Vector3(mid.x,.192,CENTER),Vector3(6.95,.47,10.41),STONE)
	for x in [22.56,29.2]:
		for z in [-8.65,1.55]:
			var p:=Vector3(x,2.18,z)
			wood.box(p,Vector3(.32,3.8,.34),FIR)
			wood.box(p,Vector3(.202,3.8,.39),TRIM)
			for y in [-1.76,-.77,1.65]:
				g.box(p+Vector3.UP*y,Vector3(.346,.107,.416),BRASS)
		for y in [.55,3.66,3.92]:
			wood.box(Vector3(x,y,CENTER),Vector3(.26,.182,10.48),FIR)
	for z in [-6.91,-4.62,-2.33]:
		_window(Vector3(22.46,2.22,z),.0)
	for x in [24.28,27.15]:
		_window(Vector3(x,1.95,-8.764),-PI*.5)
	for z in [-6.13,-2.02]:
		_window(Vector3(29.27,2.,z),PI)
	# За раздвижной решёткой остывают чашки и чайник.
	var door:=Vector3(22.39,1.794,.064)
	wood.box(door,Vector3(.203,2.62,1.35),FIR)
	for s:int in [-1,1]:
		wood.box(door+Vector3(-.052,.0,s*.723),Vector3(.195,2.659,.129),TRIM)
		g.box(door+Vector3(-.122,.0,s*.638),Vector3(.063,2.569,.059),BRASS)
	wood.box(door+Vector3(-.083,1.33,.0),Vector3(.28,.138,1.59),TRIM)
	light.box(door+Vector3(-.11,.417,.0),Vector3(.02,1.067,.948),GLOW)
	for z in [-.48,.0,.48]:wood.box(door+Vector3(-.153,.417,z),Vector3(.078,1.102,.068),BEAM)
	for y in [-.803,-.48,-.114,.378,.937]:wood.box(door+Vector3(-.16,y,.0),Vector3(.096,.065,1.023),BEAM)
	g.box(door+Vector3(-.161,-.303,-.432),Vector3(.151,.05,.05),BRASS)
	g.box(door+Vector3(-.248,-.303,-.375),Vector3(.047,.054,.21),GOLD)
	caption("СЛУЖЕБНАЯ",door+Vector3(-.138,-.64,.0),.096,-PI*.5,PAPER,8.)
	# Печная труба с вьюшкой, шапкой снега и жестяным дымником.
	var stack:=Vector3(27.,6.05,-6.67)
	g.box(stack,Vector3(.723,2.73,.859),RED)
	for h in [1.01,1.36]:
		g.box(stack+Vector3.UP*h,Vector3(.869,.112,.994),IRON)
	for s:int in [-1,1]:
		for k:int in [-1,1]:g.box(stack+Vector3(.32*s,1.64,.39*k),Vector3(.063,.51,.063),IRON)
	g.box(stack+Vector3.UP*1.9,Vector3(1.11,.093,1.26),STEEL)
	g.box(stack+Vector3.UP*1.998,Vector3(1.14,.122,1.32),SNOW)
	solid(stack,Vector3(.8,2.78,.96))

func _window(p:Vector3,yaw:float)->void:
	for geo in [wood,g,glass,light]:geo.place(p,yaw)
	wood.box(Vector3.ZERO,Vector3(.12,1.72,1.716),FIR)
	light.box(Vector3(-.076,0.,0.),Vector3(.026,1.57,1.548),GLOW)
	# Складки штор остаются за стеклом и оконным переплётом.
	for s:int in [-1,1]:
		for j in 4:
			wood.box(Vector3(-.095-(j%2)*.018,.0,s*(.741-.049*j)),Vector3(.037,1.53,.06),FASCIA if j%2==0 else RED)
		wood.box(Vector3(-.163,0.,s*.813),Vector3(.162,1.862,.117),TRIM)
		wood.box(Vector3(-.114,s*.839,0.),Vector3(.23,.135,1.946),TRIM)
		wood.box(Vector3(-.14,s*.94,0.),Vector3(.26,.08,1.969),FIR)
		wood.box(Vector3(-.14,s*.275,0.),Vector3(.065,.056,1.55),NUT)
	wood.box(Vector3(-.158,.0,.0),Vector3(.077,1.576,.063),NUT)
	glass.box(Vector3(-.128,.0,.0),Vector3(.009,1.574,1.554),Color.WHITE)
	wood.box(Vector3(-.207,-.886,0.),Vector3(.338,.086,2.04),BEAM)
	# На каждом окне свой силуэт. В средней раме сушатся травы.
	if is_equal_approx(p.z,-4.62):
		for i in 3:
			var q:=Vector3(-.193,.751,-.5+i*.491)
			g.tube(q,q+Vector3.DOWN*.241,.006,.007,NUT,5)
			for j in 5:
				var tip:=q+Vector3(.0,-.343-(j%2)*.082,.04*(j-2))
				g.tube(q+Vector3.DOWN*.227,tip,.01,.024,MOSS.lightened(.039*j),5)
				g.ellipsoid(tip,Vector3(.017,.041,.013),OCHRE,5,3)
	elif p.z< -3. and yaw==.0:
		for j in 3:
			var q:=Vector3(-.216,-.726,-.58+.21*j)
			g.drum(q,.085,.202,[TEAL,RED,BRASS][j],10)
			g.drum(q+Vector3.UP*.1,.093,.027,TRIM,10)
	else:
		_cup(g,Vector3(-.273,-.819,.371),TEAL)
		_cup(g,Vector3(-.262,-.819,.162),RED)
	for geo in [wood,g,glass,light]:geo.place()

func _roof()->void:
	# Ферма перекрывает всю веранду без колонны перед входом.
	var lift:=.567
	var reach:=5.82
	var h:=7.18
	var span:=sqrt(1.+lift*lift)*reach
	for s:int in [-1,1]:
		var rot:=Basis(Vector3.RIGHT,s*atan(lift))
		var p:=Vector3(23.03,h-reach*.5*lift,CENTER+s*reach*.5)
		wood.box(p,Vector3(13.13,.182,span),FIR,rot)
		var snow:=p+rot.y*.199
		g.box(snow,Vector3(13.229,.286,span+.139),SNOW,rot)
		solid(p+rot.y*.1,Vector3(13.18,.377,span),rot)
		for j in 17:
			wood.box(Vector3(16.66+j*.79,p.y,CENTER+s*reach*.5)-rot.y*.155,Vector3(.158,.201,span-.032),BEAM,rot)
		for x in [16.533,29.514]:
			var q:=Vector3(x,p.y,p.z)-rot.y*.128
			wood.box(q,Vector3(.337,.396,span+.175),FIR,rot)
			wood.box(q+Vector3.LEFT*(.18 if x<20. else -.18),Vector3(.05,.138,span+.215),CREAM,rot)
			wood.box(q+Vector3.DOWN*.207,Vector3(.317,.076,span+.035),NUT,rot)
		# Обледеневшая кромка над боковым окном, не над входом.
		for j in 8:
			var icicle:=Vector3(rng.randf_range(24.67,27.56),3.955,CENTER+s*5.89)
			g.tube(icicle,icicle+Vector3.DOWN*rng.randf_range(.153,.59),.041,.0,Color("#c1e6f4"),5)
	g.box(Vector3(23.03,7.452,CENTER),Vector3(13.26,.25,.452),SNOW)
	for x in [16.88,22.58,29.31]:
		wood.box(Vector3(x,3.98,CENTER),Vector3(.3,.34,10.85),FIR)
		for j in 13:
			var y:=4.21+j*.213
			var width:=2.*(h-y-.087)/lift
			wood.box(Vector3(x,y,CENTER),Vector3(.104,.21,width),RED.darkened(rng.randf_range(.12,.31)))
		for s:int in [-1,1]:
			var lo:=Vector3(x-.097,3.91,CENTER+s*4.52)
			var hi:=Vector3(x-.097,6.61,CENTER+s*.016)
			wood.rod(lo,hi,.18,FIR,.193)
			for k in range(1,4):
				var top:=lo.lerp(hi,k*.231)
				var bot:=Vector3(top.x,4.1,top.z)
				wood.rod(bot,top,.123,FIR)
		wood.box(Vector3(x-.083,5.35,CENTER),Vector3(.192,2.77,.224),FIR)
	g.box(Vector3(16.546,4.36,CENTER),Vector3(.23,1.04,6.05),NUT)
	g.box(Vector3(16.417,4.36,CENTER),Vector3(.054,.926,5.923),BRASS)
	wood.box(Vector3(16.37,4.36,CENTER),Vector3(.058,.859,5.845),FIR)
	caption("С О С Н О В А Я",Vector3(16.327,4.376,CENTER),.473,-PI*.5,CREAM,62.,true)
	for s:int in [-1,1]:
		g.box(Vector3(16.329,4.36,CENTER+s*2.664),Vector3(.035,.157,.157),GOLD,Basis(Vector3.RIGHT,PI*.25))
		g.rod(Vector3(16.6,4.922,CENTER+s*1.814),Vector3(15.96,4.922,CENTER+s*1.814),.056,IRON)
		fixture(Vector3(15.961,4.81,CENTER+s*1.814),.12,.141,true)
	_mark(Vector3(16.57,5.706,CENTER))

func _mark(p:Vector3)->void:
	# У лесопилки табличку обрамляют зубья от старого пильного диска.
	for j in 32:
		var theta:=TAU*j/32.
		var a:=p+Vector3(0.,cos(theta),sin(theta))*.674
		var b:=p+Vector3(0.,cos(theta+.38),sin(theta+.38))*.674
		var c:=p+Vector3(0.,cos(theta+.282),sin(theta+.282))*.812
		g.tri(a,b,c,BRASS)
	g.tube(p+Vector3.RIGHT*.161,p+Vector3.LEFT*.04,.688,.718,GOLD,40)
	g.tube(p+Vector3.LEFT*.041,p+Vector3.LEFT*.06,.664,.66,FIR,40)
	for k in 3:
		var y:=.114-k*.227
		var z:=.212+k*.082
		light.tri(p+Vector3(-.085,y,-z),p+Vector3(-.085,y,.0)+Vector3.UP*.38,p+Vector3(-.085,y,z),CREAM)
	light.box(p+Vector3(-.08,-.394,.0),Vector3(.011,.231,.1),CREAM)

func _porch()->void:
	shelter(Vector3(19.62,1.87,CENTER),Vector3(5.89,3.9,10.88))
	trail([Vector3(11.84,.0,.136),Vector3(16.34,.0,.136)],1.82)
	for s:int in [-1,1]:
		var line:=Vector3(14.09,.043,.136+.91*s)
		wood.box(line,Vector3(4.5,.061,.092),NUT)
		for j in 23:
			if rng.randf()<.4:continue
			var q:=line+Vector3(-2.187+j*.193,.04,-s*.038)
			g.box(q,Vector3(.16,.019,rng.randf_range(.128,.267)),SNOW)
	solid(Vector3(14.09,.009,.136),Vector3(4.5,.064,1.869))
	# За ступенями и у левого торца настил доступен без прыжка.
	solid(Vector3(19.844,.218,CENTER),Vector3(5.411,.524,10.2))
	wood.box(Vector3(17.604,.227,CENTER),Vector3(.302,.393,10.163),BEAM)
	wood.box(Vector3(17.3,.201,CENTER),Vector3(.389,.181,4.427),NUT)
	for j in 47:
		var z:float=-8.65+(j+.5)*10.2/47.
		var x:=17.17 if z< -5.92 or z> -1.18 else 17.45
		wood.box(Vector3((x+22.55)*.5,DECK-.041,z),Vector3(22.55-x,.082,.213),
			CHEST.lerp(GREY,rng.randf_range(.32,.68)))
		for dx in [x+.132,22.127]:g.drum(Vector3(dx,DECK,z),.012,.003,IRON,5)
	for z in [-8.59,1.49]:
		wood.box(Vector3(19.855,.313,z),Vector3(5.502,.216,.159),NUT)
		for x in [17.36,20.18,22.35]:
			g.box(Vector3(x,.097,z),Vector3(.293,.26,.268),STONE)
			wood.box(Vector3(x,.225,z),Vector3(.246,.452,.232),NUT)
		var pole:=Vector3(17.42,2.12,z)
		wood.box(pole,Vector3(.25,3.5,.257),FIR)
		solid(pole,Vector3(.264,3.5,.267))
		for y in [.643,.813,3.299,3.655]:
			g.box(Vector3(pole.x,y,z),Vector3(.322,.085,.317),TRIM)
		for axis in [Vector3.BACK*signf(CENTER-z),Vector3.RIGHT]:
			wood.rod(pole+Vector3.UP*.749,pole+axis*1.23+Vector3.UP*1.71,.133,BEAM,.153)
			wood.rod(pole+Vector3.UP*1.18,pole+axis*.68+Vector3.UP*1.7,.063,OCHRE)
		wood.box(Vector3(19.83,3.82,z),Vector3(5.17,.23,.26),BEAM)
	# Низкая защитная решётка на торце у поленницы.
	for j in 18:
		wood.box(Vector3(17.7+j*.261,1.,-8.54),Vector3(.106,.981,.085),TRIM)
	wood.box(Vector3(19.89,1.493,-8.54),Vector3(5.07,.113,.154),FIR)
	solid(Vector3(19.89,.944,-8.54),Vector3(5.07,1.16,.144))
	for z in [-7.095,.151]:
		for i in 2:
			var p:=Vector3(16.437+i*.474,.08+i*.16,z)
			var size:=Vector3(.488,.16,2.12)
			wood.box(p-Vector3.UP*.08*i,Vector3(.488,.16*(i+1),2.12),NUT)
			wood.box(p+Vector3.UP*.058,Vector3(.512,.046,2.177),CHEST)
			solid(p,size)
			for k in 3:
				g.box(p+Vector3(-.193+k*.039,.083,.0),Vector3(.018,.012,2.08),BRASS)
		wood.box(Vector3(17.18,.278,z),Vector3(.122,.342,2.11),NUT)
	# Плоские пороги под карнизом и с тыльного угла веранды.
	for i in 2:
		var p:=Vector3(21.047,.08+i*.16,2.279-i*.475)
		wood.box(p-Vector3.UP*.08*i,Vector3(2.217,.16*(i+1),.496),BEAM)
		wood.box(p+Vector3.UP*.06,Vector3(2.24,.043,.522),CHEST)
		solid(p,Vector3(2.217,.16,.496))
	for z in [-6.067,-.833]:
		var q:=Vector3(18.718,3.17,z)
		fixture(q,2.31,.221)
	# Фартук прогибается на конце Б. Его перекос заметен относительно
	# горизонтальной кромки, на которую опираются ножки скамьи.
	var boards:=G.new()
	for j in 20:
		var z:float=(j-9.5)*.216
		boards.box(Vector3(.162,-.039,z),Vector3(.452,.078,.211),CHEST.lerp(BEAM,rng.randf_range(.06,.27)))
	boards.box(Vector3(.056,-.133,.0),Vector3(.21,.142,4.31),NUT)
	boards.box(Vector3(-.046,-.057,.0),Vector3(.067,.041,4.32),GOLD)
	apron=boards.node(shell,surface("wood"))
	apron.position=Vector3(17.1,DECK,CENTER)

func _seat()->void:
	var seat:=G.new()
	for i in 4:
		var col:=OCHRE.lerp(CHEST,.154+i*.052)
		seat.box(Vector3((i-1.5)*.136,.433,.0),Vector3(.129,.057,4.594),col)
	for s:int in [-1,1]:
		var z:=s*1.82
		for k:int in [-1,1]:
			var x:=.177*k
			seat.rod(Vector3(x,.41,z),Vector3(x*1.26,.0,z),.086,FIR)
			seat.box(Vector3(x*1.163,.154,z),Vector3(.093,.01,.096),NUT)
			seat.drum(Vector3(x*1.26,.013,z),.065,.024,IRON,9)
			seat.drum(Vector3(x*1.26,.05,z),.068,.033,BRASS,9)
			seat.drum(Vector3(x,.461,z),.017,.006,IRON,8)
		seat.box(Vector3(.0,.362,z),Vector3(.536,.091,.143),RED)
		seat.rod(Vector3(.218,.363,z),Vector3(.336,1.08,z),.074,FIR)
		seat.rod(Vector3(.0,.18,z),Vector3(.0,.375,z*.784),.063,FIR)
	for y in [.722,.961]:
		seat.box(Vector3(.235+(y-.72)*.158,y,.0),Vector3(.075,.198,4.59),CHEST,Basis(Vector3.BACK,-.157))
		for s:int in [-1,1]:
			var p:=Vector3(.192+(y-.72)*.158,y,s*1.82)
			seat.tube(p,p+Vector3.LEFT*.009,.019,.016,BRASS,8)
	seat.box(Vector3(.0,.18,.0),Vector3(.071,.088,3.719),FIR)
	bench=seat.node(shell,surface("wood"))
	bench.position=Vector3(20.36,DECK,CENTER)
	solid(Vector3(20.37,.702,CENTER),Vector3(.532,.451,4.592))
	solid(Vector3(20.624,1.238,CENTER),Vector3(.142,.654,4.592))
	point("bench","Проверить скамью",Vector3(20.36,1.03,CENTER),Vector3(.781,1.146,4.67))
	# Перевёрнутое ведро остаётся у угла скамьи и после обеда.
	g.drum(BUCKET+Vector3.UP*.225,.257,.447,STEEL,22,.203)
	for side in [0,1]:
		g.drum(BUCKET+Vector3.UP*(.023+.421*side),.266-.05*side,.026,IRON,22)
		g.drum(BUCKET+Vector3.UP*(.06+.332*side),.253-.036*side,.016,BRASS,22)
	for k in 10:
		var a:=PI*k/10.
		var b:=PI*(k+1)/10.
		g.tube(BUCKET+Vector3(-.263*sin(a),.044,.263*cos(a)),BUCKET+Vector3(-.263*sin(b),.044,.263*cos(b)),.011,.011,IRON,6)
	solid(BUCKET+Vector3.UP*.23,Vector3(.437,.46,.437))
	# Смена забрала ведёрки из раздаточной. На доске остаются обёртки,
	# приборы и открытый судок, у края стоят два высоких термоса.
	var spread:=G.new()
	for i in 4:
		var z:=CENTER+(i-1.5)*.844
		var p:=Vector3(20.32,DECK+.468,z)
		spread.box(p,Vector3(.33,.009,.203),PAPER,Basis(Vector3.UP,rng.randf_range(-.17,.17)))
		if i<3:_cup(spread,p+Vector3(-.03,.0,.0),[FIR,RED,BRASS][i])
		else:spread.ellipsoid(p+Vector3.UP*.041,Vector3(.112,.044,.058),OCHRE)
	for x in [20.39,20.11]:
		var p:=Vector3(x,DECK,-1.06)
		spread.drum(p+Vector3.UP*.171,.089,.336,TEAL)
		spread.drum(p+Vector3.UP*.312,.094,.069,BRASS)
		spread.drum(p+Vector3.UP*.371,.071,.061,STEEL)
	spread.box(Vector3(19.25,DECK+.058,-.428),Vector3(.262,.119,.162),RED)
	spread.box(Vector3(19.25,DECK+.121,-.428),Vector3(.246,.009,.151),CREAM)
	spread.box(Vector3(19.46,DECK+.009,-.39),Vector3(.136,.022,.241),STEEL)
	meal=spread.node(shell,surface("iron"))

func _cup(geo,p:Vector3,col:Color)->void:
	geo.drum(p+Vector3.UP*.061,.05,.115,col,12,.061)
	geo.drum(p+Vector3.UP*.119,.063,.01,CREAM,12)
	geo.drum(p+Vector3.UP*.125,.054,.005,NUT,12)
	for k in 6:
		var a:=PI*k/6.
		var b:=PI*(k+1)/6.
		geo.tube(p+Vector3(.0,.066+.042*cos(a),.05+.037*sin(a)),p+Vector3(.0,.066+.042*cos(b),.05+.037*sin(b)),.009,.009,col,6)

func _level()->void:
	# Высоты двух одинаковых стоек сравниваем одной и той же рейкой.
	# Уровень вмонтирован в середину и читается с обеих сторон.
	for s:int in [-1,1]:
		var z:=CENTER+s*1.95
		var leg:=Vector3(17.16,.0,z)
		g.box(leg+Vector3(-.23,.038,.0),Vector3(.65,.097,.72),STONE)
		var jack:=G.new()
		jack.box(Vector3(.0,.157,.0),Vector3(.324,.183,.348),FIR)
		jack.box(Vector3(.0,.317,.0),Vector3(.25,.153,.263),NUT)
		jack.box(Vector3(.0,.083,.0),Vector3(.461,.054,.415),IRON)
		jack.box(Vector3(-.019,.238,.0),Vector3(.355,.053,.379),BRASS)
		jack.tube(Vector3(-.12,.167,.0),Vector3(-.217,.167,.0),.078,.066,BRASS,8)
		jack.box(Vector3(-.23,.167,.0),Vector3(.049,.031,.326),RED,Basis(Vector3.RIGHT,.32))
		var block:=jack.node(shell,surface("iron"))
		block.position=leg+Vector3.LEFT*.183
		if s==1:shoe=block
		# Стойки и верхние накладки сидят на одном подвижном фартуке.
		var block_top:=G.new()
		block_top.box(Vector3(.065,.371,.0),Vector3(.169,.765,.166),FIR)
		block_top.box(Vector3(.065,.711,.0),Vector3(.289,.115,.319),TRIM)
		block_top.box(Vector3(.0,.466,.0),Vector3(.145,.076,.154),BRASS)
		block_top.rod(Vector3(.136,.046,.179*s),Vector3(.084,.311,.0),.07,NUT)
		var stamp:=block_top.node(apron,surface("wood"))
		stamp.position.z=s*1.95
		var p:=Vector3(16.829,.584,z)
		wood.box(p,Vector3(.082,.304,.327),FIR)
		g.box(p+Vector3.LEFT*.041,Vector3(.025,.267,.296),GOLD)
		wood.box(p+Vector3.LEFT*.059,Vector3(.021,.233,.26),RED)
		wood.box(p+Vector3(.163,.0,.0),Vector3(.295,.09,.121),BEAM)
		var letter:="А" if s<0 else "Б"
		caption(letter,p+Vector3.LEFT*.077,.191,-PI*.5,CREAM,15.,true)
		solid(leg+Vector3.UP*.602,Vector3(.268,1.214,.323))
		point("foot_a" if s<0 else "foot_b","Осмотреть опору "+letter,Vector3(16.88,.35,z),Vector3(.82,.69,.86))
		# Два красных крюка для рейки. Ровный белый шнур остаётся
		# горизонтальным и после того, как рейка ляжет на опоры.
		var hook:=leg+Vector3(.0,.863,.0)
		g.box(hook+Vector3.LEFT*.162,Vector3(.437,.042,.068),RED)
		g.box(hook+Vector3(-.337,.054,.0),Vector3(.047,.149,.063),RED)
		g.drum(leg+Vector3(.194,.91,.0),.014,1.05,BRASS,6)
		var mark:=leg+Vector3(.162,1.388,.0)
		g.box(mark,Vector3(.032,.024,.218),CREAM)
		g.tri(mark+Vector3(-.017,.0,.0),mark+Vector3(-.017,.062,-.058),mark+Vector3(-.017,.062,.058),CREAM)
	g.tube(Vector3(17.354,1.388,-5.5),Vector3(17.354,1.388,-1.6),.007,.007,CREAM,6)
	var rule:=G.new()
	rule.box(Vector3.ZERO,Vector3(.121,.168,4.427),OCHRE)
	rule.box(Vector3(.0,.068,.0),Vector3(.139,.021,4.44),TRIM)
	for side in [-1,1]:
		rule.box(Vector3(.0,.0,2.184*side),Vector3(.142,.182,.128),FASCIA)
		for j in 17:
			rule.box(Vector3(.0,.042,(.365+j*.102)*side),Vector3(.128,.022 if j%5!=0 else .058,.01),NUT)
	rule.box(Vector3.ZERO,Vector3(.137,.174,.519),IRON)
	rule.box(Vector3.ZERO,Vector3(.148,.107,.41),Color("#b7cd58"))
	for s:int in [-1,1]:rule.box(Vector3(.0,.0,s*.044),Vector3(.153,.104,.012),RUBBER)
	gauge=rule.node(shell,surface("wood"))
	var bead:=G.new()
	for s:int in [-1,1]:
		bead.ellipsoid(Vector3(.081*s,.0,.0),Vector3(.011,.036,.035),GLINT,12,6)
	bubble=bead.node(gauge,G.material(true),false)
	point("plank","Проверить доску",Vector3(17.18,1.08,CENTER),Vector3(.803,.604,4.43))
	solid(Vector3(17.15,.975,CENTER),Vector3(.161,.417,4.164))
	for j in 3:_ice_piece(j)

func _ice_piece(index:int)->void:
	# Соседние обломки обтекают пяту и рычаг. У каждого замкнутая
	# оболочка, объём равен сумме ориентированных тетраэдров.
	var ice:=G.new()
	var sections:=[
		[Vector3(.11,.0,-.344),Vector3(.099,.064,-.311),Vector3(.047,.09,-.29),Vector3(-.028,.079,-.292),Vector3(-.085,.045,-.311),Vector3(-.108,.0,-.34)],
		[Vector3(.14,.0,-.099),Vector3(.116,.144,-.128),Vector3(.034,.252,-.142),Vector3(-.091,.191,-.135),Vector3(-.122,.096,-.103),Vector3(-.136,.0,-.077)],
		[Vector3(.132,.0,.104),Vector3(.113,.17,.071),Vector3(.03,.188,.064),Vector3(-.084,.159,.079),Vector3(-.127,.067,.111),Vector3(-.132,.0,.102)],
		[Vector3(.093,.0,.34),Vector3(.12,.112,.333),Vector3(.065,.151,.334),Vector3(-.02,.121,.317),Vector3(-.091,.07,.29),Vector3(-.11,.0,.301)]]
	var base:Array=sections[index]
	var rim:Array=sections[index+1]
	var frost:=[Color("#437c76"),Color("#7bddbf"),Color("#c5fff3"),Color("#7bdfc2"),Color("#47af99"),Color("#367269")]
	for j in 6:
		var k:=(j+1)%6
		ice.tri(base[j],base[k],rim[j],frost[j].darkened(.038*index))
		ice.tri(base[k],rim[k],rim[j],frost[j].lightened(.049*(index+1)))
	for j in range(1,5):
		ice.tri(base[0],base[j+1],base[j],frost[j])
		ice.tri(rim[0],rim[j],rim[j+1],frost[j])
	var volume:=.0
	for j in range(0,ice.verts.size(),3):
		volume+=ice.verts[j].dot(ice.verts[j+1].cross(ice.verts[j+2]))/6.
	chip_kg.append(absf(volume)*preload("res://ice/field.gd").DENSITY)
	var piece:=ice.node(shell,surface("iron"))
	piece.position=Vector3(16.747,.085,-1.6+(index-1)*.003)
	crust.append(piece)

func _tools()->void:
	# Переносной ящик у дальнего конца скамьи. В крышке висят
	# пила, пара стамесок и ключ, на открытом борту лежит рубанок.
	var p:=Vector3(21.79,DECK,-7.2)
	wood.place(p)
	g.place(p)
	wood.box(Vector3(.0,.312,.0),Vector3(.64,.613,1.403),FIR)
	for i in 4:
		wood.box(Vector3(-.323,.12+i*.138,.0),Vector3(.057,.129,1.365),TEAL)
		g.box(Vector3(-.377,.129+i*.138,.0),Vector3(.071,.032,.236),BRASS)
	for s:int in [-1,1]:
		g.box(Vector3(-.334,.312,.65*s),Vector3(.051,.643,.058),BRASS)
		g.box(Vector3(.016,.316,.704*s),Vector3(.373,.106,.066),IRON)
	wood.box(Vector3(.0,.638,.0),Vector3(.793,.073,1.487),CHEST)
	wood.box(Vector3(.305,.978,.0),Vector3(.086,.633,1.41),NUT)
	for y in [.746,1.232]:wood.box(Vector3(.239,y,.0),Vector3(.072,.059,1.431),CHEST)
	for s:int in [-1,1]:g.box(Vector3(.24,.969,.65*s),Vector3(.073,.566,.031),BRASS)
	for j in 3:
		var q:=Vector3(.187,.948,.291+.134*j)
		g.drum(q+Vector3.UP*.134,.042,.163,RED if j==0 else BRASS,8)
		g.box(q+Vector3.DOWN*.068,Vector3(.021,.235,.035),STEEL)
		g.box(q,Vector3(.096,.057,.118),IRON)
	g.box(Vector3(.232,.986,-.216),Vector3(.016,.136,.631),STEEL)
	for j in 18:
		var v:=Vector3(.212,.919,-.546+.036*j)
		g.tri(v,v+Vector3(.0,-.029,.026),v+Vector3.BACK*.034,STEEL)
	wood.box(Vector3(.215,.989,.122),Vector3(.063,.188,.156),RED)
	wood.box(Vector3(.178,.993,.122),Vector3(.024,.108,.094),NUT)
	g.box(Vector3(-.069,.701,-.02),Vector3(.129,.058,.45),STEEL)
	wood.box(Vector3(-.069,.763,-.02),Vector3(.108,.079,.436),OCHRE)
	g.box(Vector3(-.069,.802,-.028),Vector3(.094,.157,.029),IRON,Basis(Vector3.RIGHT,.54))
	wood.ellipsoid(Vector3(-.069,.835,-.178),Vector3(.05,.063,.049),NUT,8,4)
	wood.rod(Vector3(-.069,.785,.145),Vector3(-.069,.941,.116),.059,NUT)
	_cup(g,Vector3(-.037,.677,.484),FASCIA)
	for j in 22:
		var q:=Vector3(-.384-rng.randf_range(.0,.56),.009,rng.randf_range(-.74,.613))
		wood.box(q,Vector3(.024,.014,rng.randf_range(.051,.157)),GOLD,Basis(Vector3.UP,rng.randf_range(-PI,PI)))
	g.place()
	wood.place()
	solid(p+Vector3.UP*.328,Vector3(.737,.677,1.471))
	solid(p+Vector3(.305,.966,.0),Vector3(.122,.662,1.421))

func _canteen()->void:
	# Из-под полосатого козырька виден путь укладчиков и лесовоз.
	var p:=Vector3(26.19,1.98,1.72)
	wood.box(p,Vector3(3.964,1.996,.153),FIR)
	light.box(p+Vector3.BACK*.081,Vector3(3.622,1.807,.041),GLOW)
	wood.box(p+Vector3(0.,-.23,.174),Vector3(3.67,.075,.24),BEAM)
	for s:int in [-1,1]:
		wood.box(p+Vector3(1.857*s,.0,.108),Vector3(.107,1.969,.148),TRIM)
		wood.box(p+Vector3(0.,.951*s,.108),Vector3(3.936,.121,.205),TRIM)
		wood.box(p+Vector3(1.141*s,.0,.113),Vector3(.077,1.873,.186),FIR)
	# Полка с эмалированной посудой, жестяные банки и прихватки.
	for j in 9:
		var mug:=Vector3(25.28+j*.221,1.794,1.904)
		_cup(g,mug,RED if j%3==0 else TEAL)
	for j in 3:
		var jar:=Vector3(24.626,1.253+j*.194,2.073)
		g.drum(jar,.157,.187,FIR,12)
		g.drum(jar+Vector3.UP*.086,.163,.029,GOLD,12)
		wood.box(jar+Vector3.BACK*.144,Vector3(.108,.077,.022),CREAM)
	wood.box(Vector3(26.246,.531,1.977),Vector3(4.41,1.103,.478),FIR)
	wood.box(Vector3(26.246,1.086,2.018),Vector3(4.66,.102,.727),CHEST)
	solid(Vector3(26.246,.55,2.018),Vector3(4.622,1.13,.718))
	for j in 19:
		var q:=Vector3(24.152+j*.231,.511,2.246)
		wood.box(q,Vector3(.224,.953,.076),TEAL.darkened(.026*(j%4)))
	for y in [.082,.994]:g.box(Vector3(26.244,y,2.286),Vector3(4.451,.051,.041),BRASS)
	# У раздачи стоят горячий чайник, миски с хлебом и деревянная доска.
	var kettle:=Vector3(27.506,1.145,2.152)
	g.drum(kettle+Vector3.UP*.093,.138,.18,RED,16,.174)
	g.drum(kettle+Vector3.UP*.252,.174,.144,RED,16,.102)
	g.drum(kettle+Vector3.UP*.334,.107,.027,CREAM,16)
	g.drum(kettle+Vector3.UP*.36,.033,.031,IRON)
	g.tube(kettle+Vector3(-.129,.176,.0),kettle+Vector3(-.312,.342,.0),.058,.032,RED,9)
	for j in 9:
		var a:=PI*j/9.
		var b:=PI*(j+1)/9.
		g.tube(kettle+Vector3(.16*cos(a),.268+.241*sin(a),.0),kettle+Vector3(.16*cos(b),.268+.241*sin(b),.0),.019,.019,IRON,7)
	var tray:=Vector3(25.434,1.156,2.157)
	wood.box(tray,Vector3(.671,.044,.364),TRIM)
	for j in 5:
		var loaf:=tray+Vector3(.124*(j-2),.081,.0)
		wood.ellipsoid(loaf,Vector3(.063,.068,.129),OCHRE.lightened(.04*j),9,5)
		for k:int in [-1,1]:wood.rod(loaf+Vector3(-.034,.061,.042*k),loaf+Vector3(.039,.061,.027*k),.011,CHEST)
	for j in 3:_cup(g,Vector3(26.077+.194*j,1.145,2.188),[OCHRE,FIR,RED][j])
	var awning:=Vector3(25.925,3.535,3.109)
	var tilt:=Basis(Vector3.RIGHT,.192)
	for j in 17:
		var x:float=(j-8)*.385
		var col:Color=RED if j%2==0 else TRIM
		wood.box(awning+Vector3.RIGHT*x,Vector3(.382,.073,3.211),col,tilt)
		wood.box(awning+Vector3(x,-.368,1.557),Vector3(.382,.16,.075),col)
	g.box(awning+tilt.y*.085,Vector3(6.585,.115,3.26),SNOW,tilt)
	solid(awning,Vector3(6.58,.12,3.17),tilt)
	shelter(Vector3(25.925,1.41,3.062),Vector3(6.51,3.086,3.027))
	for x in [22.894,28.951]:
		var post:=Vector3(x,1.589,4.52)
		wood.box(post,Vector3(.141,3.27,.141),FIR)
		g.box(post+Vector3.DOWN*1.336,Vector3(.18,.561,.18),BRASS)
		wood.rod(post+Vector3.UP*.796,post+Vector3(.0,1.812,-.924),.12,NUT)
		solid(post,Vector3(.159,3.23,.159))
	fixture(Vector3(26.062,2.944,3.146),.631,.217)
	wood.box(Vector3(25.99,2.752,4.511),Vector3(3.085,.586,.133),FIR)
	caption("СТОЛОВАЯ",Vector3(25.99,2.745,4.596),.314,.0,CREAM,24.,true)
	wood.box(Vector3(23.298,1.781,1.721),Vector3(1.032,1.443,.105),BRASS)
	wood.box(Vector3(23.298,1.781,1.787),Vector3(.955,1.36,.06),FIR)
	for j in 4:
		caption(["ОБЕД","ЩИ","ПИРОЖКИ","МОРС"][j],Vector3(23.298,2.172-j*.273,1.828),.16 if j==0 else .109,.0,CREAM,8.)

func _loading()->void:
	# Распорки и направляющие занимают ровно одну ограждённую полосу.
	for x in [19.296,20.697,22.103,23.504]:
		for z in [9.914,10.606]:
			wood.box(Vector3(x,.193,z),Vector3(.142,.472,.157),NUT)
			g.box(Vector3(x,.19,z),Vector3(.172,.084,.173),BRASS)
		wood.box(Vector3(x,.431,10.26),Vector3(.179,.112,1.085),BEAM)
	for z in [9.914,10.606]:
		g.box(Vector3(21.4,.527,z),Vector3(4.84,.113,.087),STEEL)
		g.box(Vector3(21.4,.583,z),Vector3(4.84,.025,.113),IRON)
		for x in [19.034,23.766]:g.box(Vector3(x,.608,z),Vector3(.1,.233,.215),RED)
	solid(Vector3(21.4,.393,10.26),Vector3(4.859,.78,1.097))
	var cart:=G.new()
	for x in [-.381,.381]:
		for z in [-.346,.346]:
			var p:=Vector3(x,.72,z)
			cart.tube(p+Vector3.FORWARD*.061,p+Vector3.BACK*.061,.122,.122,IRON,12)
			cart.tube(p+Vector3.FORWARD*.079,p+Vector3.BACK*.079,.093,.092,BRASS,12)
			cart.tube(p+Vector3.FORWARD*.083,p+Vector3.BACK*.083,.051,.051,STEEL,8)
		cart.box(Vector3(x,.849,.0),Vector3(.105,.081,1.056),GOLD)
	for j in 7:cart.box(Vector3(.151*(j-3),.907,.0),Vector3(.145,.065,1.04),RED)
	for s:int in [-1,1]:
		cart.box(Vector3(.52*s,.957,.0),Vector3(.064,.168,1.088),FASCIA)
		for k:int in [-1,1]:
			cart.rod(Vector3(.51*s,.91,.277*k),Vector3(.646*s,1.05,.277*k),.039,IRON)
		cart.tube(Vector3(.646*s,1.05,-.318),Vector3(.646*s,1.05,.318),.024,.024,BRASS,7)
	trolley=cart.node(shell,surface("iron"))
	trolley.position.z=10.26
	# Все штабеля используют одно и то же бревно, но диаметры, углы
	# поворота и вылет концов из-под навеса немного различаются.
	var logs:=G.new()
	logs.tube(Vector3.LEFT*2.19,Vector3.RIGHT*2.284,.153,.151,NUT,12)
	for s:int in [-1,1]:
		var cut:=Vector3.RIGHT*(2.284 if s>0 else -2.19)
		var dx:=Vector3.RIGHT*s*.005
		for i in 4:
			var radius:float=[.139,.111,.094,.049][i]
			var color:Color=[GOLD,BRASS,OCHRE,CHEST][i]
			logs.tube(cut,cut+dx,radius,radius*.98,color,12)
			cut+=dx+Vector3.UP*.004
	var poses:=[]
	_stock(Vector3(21.71,.0,14.68),.316,4,7,poses)
	_stock(Vector3(32.75,.0,-3.49),1.34,6,6,poses)
	_stock(Vector3(16.95,.0,-12.4),-.49,4,5,poses)
	var stack:=G.batch(shell,logs.finish(surface("wood")),poses)
	stack.visibility_range_end=108.

func _stock(pos:Vector3,yaw:float,tiers:int,across:int,poses:Array)->void:
	var rotation:=Basis(Vector3.UP,yaw)
	wood.place(pos,yaw)
	g.place(pos,yaw)
	for x in [-1.593,1.593]:
		wood.box(Vector3(x,.111,.0),Vector3(.238,.26,across*.32+.29),NUT)
		for s:int in [-1,1]:
			wood.box(Vector3(x,.164*tiers+.183,s*(across*.151+.045)),Vector3(.18,tiers*.33+.45,.113),FIR)
	for h in tiers:
		for i in across:
			var p:=Vector3(rng.randf_range(-.131,.131),.396+h*.299,(i-(across-1)*.5)*.298)
			var radius:=rng.randf_range(.958,1.012)
			var scaled:=Basis(Vector3.RIGHT,rng.randf_range(.0,TAU)).scaled_local(Vector3(1.,radius,radius))
			poses.append(Transform3D(rotation*scaled,pos+rotation*p))
	wood.box(Vector3(0.,.286+tiers*.3,.0),Vector3(4.913,.093,across*.31+.461),BEAM)
	g.box(Vector3(0.,.381+tiers*.3,.0),Vector3(4.976,.116,across*.31+.509),SNOW)
	wood.place()
	g.place()
	var ht:=.408+tiers*.3
	solid(pos+Vector3.UP*(ht*.5),Vector3(4.613,ht,across*.31+.226),rotation)

func _lorry()->void:
	# Лесовоз отведён по диагонали за конец направляющих.
	for geo in [g,wood,light,glass]:geo.place(TRUCK,TURN)
	g.box(Vector3(.0,.733,.0),Vector3(8.194,.367,1.21),IRON)
	g.box(Vector3(-2.817,1.343,.0),Vector3(2.414,.966,2.139),RED)
	g.box(Vector3(-2.468,2.091,.0),Vector3(1.717,.84,2.18),RED)
	g.box(Vector3(-2.443,2.236,.0),Vector3(1.897,.767,2.22),Color("#30474d"))
	glass.box(Vector3(-2.443,2.236,.0),Vector3(1.92,.772,2.24),Color.WHITE)
	g.box(Vector3(-2.49,2.668,.0),Vector3(2.129,.129,2.388),RED)
	g.box(Vector3(-2.51,2.765,.0),Vector3(2.145,.112,2.405),SNOW)
	g.box(Vector3(-3.421,2.255,.0),Vector3(.138,.825,.08),RED)
	g.box(Vector3(-4.091,.794,.0),Vector3(.227,.219,2.506),IRON)
	g.box(Vector3(-4.223,.794,.0),Vector3(.055,.175,.587),PAPER)
	g.box(Vector3(-3.76,1.832,.0),Vector3(.707,.036,2.114),RED)
	g.box(Vector3(-3.707,1.868,.0),Vector3(.508,.044,1.968),SNOW)
	g.box(Vector3(-3.412,1.931,.0),Vector3(.094,.077,2.125),IRON)
	g.box(Vector3(-3.412,2.56,.0),Vector3(.103,.058,2.195),IRON)
	g.box(Vector3(-4.047,1.315,.0),Vector3(.127,.712,1.283),STEEL)
	for j in 9:g.box(Vector3(-4.121,1.318,(j-4)*.127),Vector3(.061,.565,.043),IRON)
	g.box(Vector3(-4.163,1.339,.0),Vector3(.042,.176,.176),GOLD,Basis(Vector3.RIGHT,PI*.25))
	for s:int in [-1,1]:
		var z:=1.108*s
		var wiper:=Vector3(-3.462,1.926,.518*s)
		g.rod(wiper,wiper+Vector3(.0,.201,.137*s),.026,IRON)
		g.rod(wiper+Vector3(.0,.158,-.213*s),wiper+Vector3(.0,.244,.442*s),.032,RUBBER)
		g.box(Vector3(-3.603,1.492,z),Vector3(.644,.289,.067),FASCIA)
		for i in 4:
			g.box(Vector3(-3.784+i*.127,1.491,z+.043*s),Vector3(.042,.207,.04),IRON,Basis(Vector3.BACK,-.166))
		g.box(Vector3(-3.153,1.104,z),Vector3(1.151,.14,.483),IRON)
		for dx:int in [-1,1]:
			g.rod(Vector3(-3.153+.527*dx,1.094,z),Vector3(-3.153+.718*dx,.791,z),.106,IRON,.41)
		g.box(Vector3(-3.326,2.732,.911*s),Vector3(.306,.14,.134),FASCIA)
		light.box(Vector3(-3.487,2.749,.911*s),Vector3(.031,.091,.094),OCHRE)
		g.box(Vector3(-4.251,.786,.846*s),Vector3(.094,.196,.059),STEEL)
		for x in [-3.319,-1.717]:g.box(Vector3(x,2.197,z),Vector3(.114,.82,.106),RED)
		g.box(Vector3(-2.806,1.75,z),Vector3(2.366,.169,.087),CREAM)
		g.box(Vector3(-1.999,1.61,z),Vector3(.206,.055,.103),IRON)
		g.box(Vector3(-2.151,.66,1.063*s),Vector3(.867,.082,.48),IRON)
		g.rod(Vector3(-3.224,2.184,z),Vector3(-3.449,2.44,1.362*s),.041,IRON)
		g.box(Vector3(-3.453,2.356,1.41*s),Vector3(.089,.302,.163),IRON)
		g.tube(Vector3(-4.031,1.22,.877*s),Vector3(-4.121,1.22,.877*s),.164,.151,IRON,12)
		light.tube(Vector3(-4.119,1.22,.877*s),Vector3(-4.136,1.22,.877*s),.112,.105,GLOW,12)
		for x in [-3.147,1.996,3.126]:
			var hub:=Vector3(x,.548,.934*s)
			g.tube(hub+Vector3.FORWARD*.234,hub+Vector3.BACK*.234,.538,.538,RUBBER,18)
			for j in 12:
				var turn:=Basis(Vector3.BACK,j*PI/6.)
				g.box(hub+turn.y*.521,Vector3(.093,.053,.492),IRON,turn)
			var dir:=Vector3.BACK*s
			g.tube(hub+dir*.233,hub+dir*.253,.362,.346,STEEL,14)
			g.tube(hub+dir*.252,hub+dir*.292,.199,.166,RED,12)
		g.box(Vector3(2.551,1.096,z),Vector3(2.366,.096,.68),STEEL)
		for x in [-.941,3.839]:
			g.box(Vector3(x,2.052,z),Vector3(.157,2.14,.122),FIR)
			g.box(Vector3(x,2.792,z),Vector3(.162,.16,.136),OCHRE)
	g.box(Vector3(1.486,1.167,.0),Vector3(5.77,.156,2.14),NUT)
	for j in 8:g.box(Vector3(-1.462,2.036,(j-3.5)*.298),Vector3(.123,1.666,.165),IRON)
	for i in 3:
		for j in 4-i:
			var p:=Vector3(1.644,1.518+.455*i,(j-(3-i)*.5)*.526)
			var tip:=p+Vector3.RIGHT*rng.randf_range(2.868,3.199)
			wood.tube(p+Vector3.LEFT*2.965,tip,.261,.266,NUT.lerp(CHEST,.123*(j+i)),10)
			wood.tube(tip,tip+Vector3.RIGHT*.016,.217,.217,BRASS,10)
	for x in [.269,2.844]:
		g.rod(Vector3(x,1.243,-1.119),Vector3(x,2.713,-.43),.069,IRON)
		g.rod(Vector3(x,1.243,1.119),Vector3(x,2.713,.43),.069,IRON)
		g.rod(Vector3(x,2.713,.439),Vector3(x,2.713,-.439),.069,IRON)
	g.drum(Vector3(-1.37,2.,-.973),.084,2.424,STEEL,8)
	g.drum(Vector3(-1.37,3.239,-.973),.148,.109,IRON,10)
	for geo in [g,wood,light,glass]:geo.place()
	var rot:=Basis(Vector3.UP,TURN)
	caption("ЛС 066",TRUCK+rot*Vector3(-4.258,.796,.0),.097,TURN-PI*.5,IRON,9.)
	solid(TRUCK+rot*Vector3(.227,1.363,.0),Vector3(8.766,2.774,2.353),rot)
	# Неглубокие следы протектора показывают, куда отогнали машину.
	for j in 17:
		for s:int in [-1,1]:
			var q:=TRUCK+rot*Vector3(-3.4-j*.179,.009,s*.94)
			g.box(q,Vector3(.079,.012,.327),Color("#b7c8d8"),rot*Basis(Vector3.UP,.267*s))

func _edges()->void:
	# Доски, наколотые чурки и тропа к кухне на месте случайной россыпи.
	var poses:=[]
	for row in [[13.4,-15.58,.91],[17.31,-17.98,1.26],[24.59,-13.1,.68],[27.83,-15.69,.99],
		[35.3,-10.42,.97],[34.89,4.163,.95],[36.16,7.22,.71],[29.02,17.886,.8],[14.92,16.817,.83]]:
		var v:=Vector3(row[0],.0,row[1])
		poses.append(Transform3D(Basis(Vector3.UP,rng.randf_range(.0,TAU)).scaled(Vector3.ONE*row[2]),v))
		solid(v+Vector3.UP*2.51,Vector3(.38,5.1,.38))
		g.ellipsoid(v-Vector3.UP*.082,Vector3(1.59,.396,1.86),SNOW,10,5)
	preload("res://landmarks/grove.gd").batch(shell,poses,1,65)
	for row in [[17.42,-8.746,1.13,.37,1.724],[18.611,-13.201,1.768,.62,1.57],
		[27.369,-8.96,2.296,.71,1.823],[30.07,-.63,1.37,.64,1.887],[29.642,4.466,.77,.436,1.27],
		[27.041,13.49,2.021,.441,.932],[20.01,15.77,1.575,.543,1.54],[13.736,8.448,1.631,.504,.715]]:
		g.ellipsoid(Vector3(row[0],-.15,row[1]),Vector3(row[2],row[3],row[4]),SNOW,10,5)
	# В крестовинах лежит недопиленное бревно. Вокруг жёлтая стружка.
	var saw:=Vector3(13.956,.0,-8.858)
	for s:int in [-1,1]:
		var p:=saw+Vector3.BACK*s*.751
		for k:int in [-1,1]:
			wood.rod(p+Vector3(.61*k,.0,.0),p+Vector3(-.337*k,1.123,.0),.112,BEAM)
		g.tube(p+Vector3(.0,.726,-.085),p+Vector3(.0,.726,.085),.075,.075,BRASS,8)
	wood.tube(saw+Vector3(.0,1.055,-1.152),saw+Vector3(.0,1.055,1.307),.151,.154,NUT,10)
	wood.tube(saw+Vector3(.0,1.055,1.305),saw+Vector3(.0,1.055,1.316),.134,.134,OCHRE,10)
	solid(saw+Vector3.UP*.578,Vector3(1.02,1.139,2.415))
	for row in [[13.756,-8.582],[23.344,3.548],[18.784,10.06]]:
		for j in 23:
			var q:=Vector3(row[0]+rng.randfn(.0,.369),.022,row[1]+rng.randfn(.0,.383))
			wood.box(q,Vector3(.024,.024,rng.randf_range(.048,.151)),OCHRE.lerp(GOLD,rng.randf()),Basis(Vector3.UP,rng.randf_range(.0,TAU)))
