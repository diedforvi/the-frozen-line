extends Node3D
## Локальное оборудование. Загружается с детальным вагоном. Рейка и
## флажок визуальны. У прибора есть только слой взаимодействия, и лишь
## когда реальный лёд уже не закрывает его приёмное окно.
const P=preload("res://story/reels/props.gd")
const G=preload("res://world/geometry.gd")
const R=preload("res://core/route_line.gd")
const RED=Color("#bc4e28")
const STRIPE=Color("#fec270")
const DARK=Color("#282a28")
const PALE=Color("#eedcb0")
const ENAMEL=Color("#245146")
const ALARM=Color("#ff692c")
const LIGHT=Color("#8afdc3")
const Z=Vector3.BACK
const Y=Vector3.UP
const X=Vector3.RIGHT
const CARD={
	109:"ФОТОКАССЕТА",126:"ПРОЯВОЧНАЯ",179:"ПЕРЕДАЧА",202:"КЛЮЧ",235:"ДВА ВВОДА",249:"МАРШРУТ",
	257:"ИЗЛУЧАТЕЛЬ",284:"САМОПИСЕЦ",343:"ПОСТ СВЯЗИ",382:"БОРТОВАЯ ЗАПИСЬ",461:"ПРОЕКТОР"}
var run
var i:int
var body:StaticBody3D
var cabinet:Node3D
var lamp:MeshInstance3D
var cover:Node3D
var stock:Node3D
var flag:Node3D
var leads:Node3D
var marker:Node3D
var shade:MeshInstance3D
var roll:Node3D
var reel:Node3D
var opened:=-1.
var checked:=-1
var arms:=[]
var feeds:=[]
var knobs:=[]
var service:Label3D
var bay:Node3D
var top:Node3D
var sides:=[]
var last_t:=-1.

func install(session,n:int)->void:
	run=session
	i=n
	if i in R.OBJECTS:
		_face()
		_mast()
	if i in R.POSTS:_post()
	if i==250:_renumber()
	if i==235:_yard()
	refresh()

func _post()->void:
	var led:=P.new()
	var box:=P.new()
	var center:=Vector3(1.425,3.54,8.35)
	box.box(center,Vector3(.171,.15,.57),DARK)
	for row in 3:
		led.disc(center+Vector3(.104,.0,(row-1)*.142),.049,.037,STRIPE,12,P.SIDE)
	box.node(self)
	shade=led.node(self,G.material(true),false)

func _renumber()->void:
	var back:=P.pivot(self,Vector3(1.603,1.63,7.86),P.SIDE)
	var plate:=P.new()
	plate.slab(Vector3.ZERO,Vector3(1.04,.399,.061),.047,ENAMEL)
	plate.face_frame(Vector3(0,0,.033),.984,.354,.009,.009,P.BRASS)
	plate.join(back,P.PAINT)
	P.type(back,"1",Vector3(.153,.0,.041),.13,.185,PALE)
	P.type(back,"25",Vector3(-.052,.011,.045),.28,.181,Color("#a3ac94"),Basis(Z,.078))
	var chalk:=G.new()
	for m in 7:chalk.tube(Vector3(-.206,.014*m-.023,.049),Vector3(.076,-.101+.015*m,.049),.003,.004,Color("#71867f"),5)
	chalk.node(back)

func _mast()->void:
	var z:float=cabinet.position.z
	marker=P.pivot(self,Vector3(1.22,3.76,z),P.SIDE)
	var mount:=P.new()
	var red:=P.new()
	mount.drum(Vector3(.0,.48,.0),.035,1.21,DARK)
	mount.slab(Vector3(.0,.793,.0),Vector3(1.43,.44,.121),.036,RED)
	mount.slab(Vector3(.0,1.033,.0),Vector3(1.5,.054,.21),.024,PALE)
	mount.face_frame(Vector3(0,.794,.064),1.354,.377,.006,.008,PALE)
	for s in [-1,1]:
		mount.slab(Vector3(.62*s,.778,.027),Vector3(.07,.304,.09),.02,DARK)
		red.disc(Vector3(.62*s,.783,.078),.036,.022,STRIPE,12)
	mount.join(marker,P.PAINT)
	P.type(marker,"СВЯЗЬ    /    %03d"%(i+1),Vector3(.0,.795,.069),1.085,.137,PALE,Basis.IDENTITY,2,true)
	top=red.node(marker,G.material(true),false)

func _face()->void:
	cabinet=P.pivot(self,R.at(i)+Z*20.*i,P.SIDE)
	var outer:=P.new()
	var metal:=P.new()
	var dark:=P.new()
	var light:=P.new()
	outer.slab(Vector3(0.,-.016,-.081),Vector3(.951,.677,.238),.05,DARK,Basis.IDENTITY,.016)
	outer.slab(Vector3(0.,0.,.018),Vector3(.912,.652,.086),.047,ENAMEL,Basis.IDENTITY,.014)
	outer.slab(Vector3(.0,.329,.024),Vector3(.992,.056,.321),.02,RED)
	outer.slab(Vector3(.006,.372,-.029),Vector3(.969,.043,.254),.018,Color("#d4d7cf"))
	metal.face_frame(Vector3(.0,.0,.065),.857,.595,.01,.009,P.BRASS)
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			var p:=Vector3(.385*x,.251*y,.075)
			metal.disc(p,.016,.018,P.BRASS,9)
			dark.slab(p+Z*.01,Vector3(.018,.004,.004),.001,DARK,Basis(Z,.74*x))
	var tag:String=CARD[i]
	P.type(cabinet,tag+"  /  %03d"%(i+1),Vector3(.0,.234,.073),.668,.055,PALE,Basis.IDENTITY,2,true)
	outer.slab(Vector3(0.,.0,.068),Vector3(.721,.337,.016),.021,DARK)
	for m in 2:
		var side:=float(m*2-1)
		var dy:float=3.64-cabinet.position.y
		var bottom:=Vector3(.317*side,.0,-.139)
		var d:=.056*side
		outer.cord([bottom,bottom+Y*(dy-.35),Vector3(.274*side,dy-.22,-.19),Vector3(d,dy-.184,-.2),Vector3(d,dy+.021,-.245)],.022,RED if m else DARK,9)
		for j in 3:outer.drum(bottom+Y*(dy-.59+j*.048),.043,.035,PALE)
		metal.drum(bottom+Y*.42,.041,.117,P.BRASS)
	if i in [109,382,461]:
		# Вращающиеся бобины под крышкой. Кромки и перфорацию видно вблизи.
		for dx in [-.144,.144]:
			var origin:=Vector3(dx,.003,.094)
			var spool:=P.pivot(cabinet,origin)
			arms.append(spool)
			var flange:=P.new()
			flange.disc(Vector3.ZERO,.135,.041,P.BRASS)
			flange.disc(Z*.026,.109,.016,PALE)
			flange.disc(Z*.039,.023,.024,P.IRON)
			for j in 6:flange.disc((Y*.071).rotated(Z,j*TAU/6.)+Z*.038,.026,.008,DARK,10)
			flange.join(spool,P.STEEL)
	elif i in [179,249,284,126]:
		outer.slab(Vector3(.0,.0,.095),Vector3(.556,.254,.033),.015,PALE)
		for dy in [-1,1]:
			for j in 15:dark.disc(Vector3(-.247+j*.035,.1*dy,.114),.009,.008,DARK,7)
			metal.tube(Vector3(.299*dy,-.158,.085),Vector3(.299*dy,.159,.085),.036,.036,P.BRASS)
		for j in 7:dark.slab(Vector3((j-3)*.06,.0,.118),Vector3(.012,.034+(j%3)*.026,.009),.004,RED if j==3 else DARK)
	elif i==235:
		for j in 2:
			var lever:=P.pivot(cabinet,Vector3((2*j-1)*.177,.0,.1))
			var pull:=G.new()
			pull.rod(Vector3.ZERO,Y*.135+Z*.055,.034,P.BRASS)
			pull.tube(Vector3(-.083,.135,.055),Vector3(.083,.135,.055),.033,.033,RED)
			pull.node(lever)
			knobs.append(lever)
			metal.disc(lever.position,.043,.036,P.BRASS)
			P.type(cabinet,"ПОЧТА" if j==0 else "ПОВОРОТ",Vector3(-.178+j*.356,-.229,.128),.219,.042,PALE)
	elif i==257:
		metal.disc(Z*.109,.151,.064,P.BRASS)
		outer.disc(Z*.145,.133,.018,PALE)
		for j in 11:
			var ray:=Y.rotated(Z,-1.37+.274*j)
			dark.tube(ray*.09+Z*.154,ray*.123+Z*.154,.006,.006,DARK,6)
		dark.tube(Z*.157,Y*.087+X*.069+Z*.157,.008,.006,RED)
	else:
		for j in 5:
			var pos:=Vector3((j-2.)*.128,-.046,.102)
			metal.disc(pos,.041,.039,P.BRASS)
			dark.disc(pos+.02*Z,.024,.021,DARK)
		outer.slab(Vector3(.0,.091,.109),Vector3(.53,.043,.072),.02,RED)
		outer.cord([Vector3(-.284,.095,.109),Vector3(-.31,-.101,.14),Vector3(-.202,-.122,.141),Vector3(-.15,-.062,.137)],.012,RED,8)
	metal.join(cabinet,P.STEEL)
	outer.join(cabinet,P.PAINT)
	dark.node(cabinet)
	light.disc(Vector3(-.383,-.19,.079),.021,.021,LIGHT,12)
	lamp=light.node(cabinet,G.material(true),false)
	service=G.caption(cabinet,"",Vector3(0,-.227,.079),.042,.0,STRIPE)
	body=G.collider(cabinet,Z*.116,Vector3(.84,.594,.172),"line_post",i)
	body.collision_mask=0
	body.collision_layer=0

func _yard()->void:
	# Фонари стоят на ведомственной полосе, не занимают дорогу.
	var mast:=P.new()
	for sign_x in [-1.,1.]:
		var place:=Vector3(3.43,0.,sign_x*4.12)
		mast.tube(place,place+Y*4.82,.063,.049,P.IRON)
		mast.rod(place+Y*4.83,place+Y*4.83+X*.82,.069,DARK)
		for j in 4:mast.drum(place+Y*(2.88+j*.11),.072,.068,STRIPE)
		var bulb:=P.new()
		bulb.drum(place+Y*4.711+X*.74,.17,.182,STRIPE)
		var target:=bulb.node(self,G.material(true),false)
		feeds.append(target)
		var l:=OmniLight3D.new()
		target.add_child(l)
		l.position=place+Y*4.31+X*.74
		l.light_color=Color("#ffc586")
		l.light_energy=.94
		l.omni_range=6.5
		l.shadow_enabled=false
	mast.node(self)

func _protection()->void:
	if i==499:return
	leads=P.pivot(self,Vector3(0.,0.,R.LIMIT))
	# Положение на вагоне, а не неподвижная стенка поперёк пути.
	var g:=P.new()
	for side in [-1.,1.]:
		for y in [1.32,2.13,3.27]:g.box(Vector3(side*1.63,y,.0),Vector3(.12,.27,.112),P.BRASS)
		g.cord([Vector3(side*1.72,.51,-1.11),Vector3(side*1.73,.65,-.13),Vector3(side*1.694,1.41,.0),Vector3(side*1.704,3.89,.0),Vector3(side*1.48,4.16,.0),Vector3(side*.423,4.26,.0)],.046,RED,8)
		for j in 8:g.drum(Vector3(side*1.705,1.4+j*.276,.0),.052,.115,STRIPE)
	g.tube(Vector3(-.425,4.26,.0),Vector3(.425,4.26,.0),.046,.046,RED,8)
	g.node(leads)
	flag=P.pivot(leads,Vector3(3.82,0.,.0))
	var stand:=P.new()
	stand.drum(Y*.09,.246,.18,DARK,12,.118)
	stand.drum(Y*1.342,.042,2.68,DARK,12)
	for m in 9:stand.drum(Y*(.32+m*.19),.046,.081,STRIPE)
	for turn in [Basis.IDENTITY,P.SIDE]:
		var loc:Vector3=Y*2.08+turn.z*.485
		stand.slab(loc,Vector3(.924,.54,.054),.031,DARK,turn)
		stand.slab(loc+turn.z*.029,Vector3(.894,.511,.014),.018,RED,turn)
		P.type(flag,"КАБЕЛЬ",loc+turn.z*.042+Y*.089,.773,.123,PALE,turn,2,true)
		P.type(flag,"ПОД ТОКОМ",loc+turn.z*.042-Y*.094,.742,.089,PALE,turn,2,true)
		stand.rod(loc,Y*2.08,.04,DARK)
	stand.node(flag)
	var alert:=P.new()
	alert.drum(Y*2.735,.081,.224,ALARM,16)
	alert.node(flag,G.material(true),false)

func refresh()->void:
	if R.locked(run.d,i) and not leads:_protection()
	if leads:leads.visible=R.locked(run.d,i)
	if shade:shade.visible=run.d.chapter.line.posts.has(i)
	tick()

func tick()->void:
	if flag and leads.visible:
		flag.visible=i==R.limit(run.d) or R.waiting(run.d,i)
	if not cabinet:return
	var a:Dictionary=run.d.chapter.line
	var t:float=run.d.elapsed
	var free:bool=a.pieces.has(i)
	var status:int=1 if free else 0
	if a.first>=0:status+=10*(a.side+1)
	if status!=checked:
		checked=status
		body.collision_layer=8 if free else 0
		lamp.visible=free
		if shade:shade.visible=a.posts.has(i)
		for j in knobs.size():
			knobs[j].rotation.x=.0 if a.side==j or a.side==2 else 1.98
			feeds[j].visible=a.side==j or a.side==2
		if i!=235:
			service.text="ПОЛУЧЕНО" if free else "ВСКРЫТЬ"
			if free and i>=235 and a.side>=0:service.text=["ПРИЁМ ЛЬДА","ПРОГРЕВ","ПРИЁМ   /   ПРОГРЕВ"][a.side]
		if free:opened=t
	top.visible=not free or (not a.posts.has(i) and int(t*2.)%2==0)
	for j in arms.size():
		if free and t-opened<=1.65:arms[j].rotation.z=(t-opened)*2.12
	last_t=t
