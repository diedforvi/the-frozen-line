extends Node3D
## Почта с сорванной тележки. Снег сходит с обёртки по часам партии,
## поэтому повторная загрузка и пауза не проигрывают открытие заново.
const G=preload("res://world/geometry.gd")
const C=preload("res://core/catalog.gd")
var drift:MeshInstance3D
var flap:Node3D
var start:float
var side:float

static func spot(game,i:int)->Vector3:
	# За игроком может тянуться целая линия оборудования. Ищем полосу
	# между ней и лесом, проверяем и парковку, и предыдущие отправления.
	var x:=maxf(5.1,3.8+C.thickness(i)*1.48)
	for s in [1,-1]:
		for r in [x,9.12]:
			for off in [8.35,3.4,.15,-4.58,-8.66]:
				var p:=Vector3(s*r,0.,float(off)-20.*i)
				if not game.logistics.valid_position(p,1):continue
				var free:=true
				for e in game.run.d.events:
					if e.pos.distance_squared_to(p)<3.15:free=false
				if free:return p
	var p:Vector3=game.safe_spot(i)
	p.y=0.
	return p

func install(job:Dictionary)->void:
	start=job.issued
	position=job.pos
	rotation.y=-.28 if position.x>=0. else .34
	side=1. if job.id%2 else -1.
	var g:=G.new()
	var snow:=Color("#eaf3f8")
	var tan:=Color("#ae7641")
	var kraft:=Color("#ce995b")
	var seam:=Color("#83613c")
	var rope:=Color("#eee0b4")
	var mark:=Color("#8f3323")
	var paper:=Color("#fff6d8")
	var text:=Color("#47382c")
	# Оставшиеся гребни наста разной высоты.
	for q in 16:
		var a:=q*TAU/16.
		var v:=Vector3(cos(a)*.517,-.077,sin(a)*.388)
		g.ellipsoid(v,Vector3(.279+.063*sin(a*7.),.148+.061*cos(a*3.),.215),snow.lerp(Color("#bfd6e1"),.32+.21*sin(a*3.)),9,4)
	g.ellipsoid(Vector3(.29,.0,-.17),Vector3(.53,.235,.367),snow,15,7)
	g.ellipsoid(Vector3(-.476,-.047,.082),Vector3(.212,.245,.324),snow,11,6)
	g.box(Vector3(.0,.148,.0),Vector3(.774,.512,.562),tan)
	g.box(Vector3(0.,.327,.0),Vector3(.765,.161,.574),kraft)
	for signum in [-1,1]:
		var z:float=.289*signum
		g.tri(Vector3(-.38,.401,z),Vector3(.38,.401,z),Vector3(.0,.217,z),tan.lightened(.11))
		g.rod(Vector3(-.38,.403,z),Vector3(0.,.216,z),.008,seam)
		g.rod(Vector3(.38,.403,z),Vector3(0.,.216,z),.008,seam)
		g.box(Vector3(.392*signum,.207,.0),Vector3(.009,.405,.023),rope)
		for v in [-.165,-.149]:
			g.box(Vector3(v,.18,z*1.025),Vector3(.011,.464,.012),rope)
			g.box(Vector3(v,.412,0.),Vector3(.011,.011,.59),rope)
	g.box(Vector3(.0,.414,.0),Vector3(.787,.009,.023),rope)
	g.drum(Vector3(-.153,.426,.0),.058,.026,mark,13)
	g.drum(Vector3(-.153,.44,.0),.046,.003,mark.lightened(.12),14)
	g.box(Vector3(.143,.414,.092),Vector3(.289,.009,.178),paper)
	for i in 3:
		g.box(Vector3(.111,.42,.09+i*.031),Vector3(.185-.024*i,.004,.005),seam)
	g.box(Vector3(.25,.42,.057),Vector3(.038,.004,.052),Color("#545844"))
	var slip:=G.caption(self,"ИНЕЙ",Vector3(.101,.425,.046),.042,0.,text,false)
	slip.rotation.x=-PI*.5
	# Жёлтый угол бланка торчит из снега. Издали читается двусторонняя бирка.
	var root:=Vector3(.207,.365,-.142)
	g.tube(root,root+Vector3(.072,.526,-.055),.012,.011,seam,7)
	flap=Node3D.new()
	add_child(flap)
	flap.position=root+Vector3(.073,.513,-.055)
	var flag:=G.new()
	flag.box(Vector3(-.179,-.099,0.),Vector3(.358,.195,.008),Color("#efb04d"))
	for h in [-.174,-.025]:
		flag.box(Vector3(-.179,h,0.),Vector3(.358,.012,.014),mark)
	for f in [0.,PI]:G.caption(flap,"ПОЧТА",Vector3(-.178,-.102,.008*cos(f)),.068,f,text,false)
	flag.node(flap)
	g.node(self)
	var cap:=G.new()
	cap.ellipsoid(Vector3(.08,-.021,.013),Vector3(.527,.327,.4),snow,14,7)
	cap.ellipsoid(Vector3(-.256,-.006,.047),Vector3(.324,.336,.415),snow,13,6)
	drift=cap.node(self)
	G.collider(self,Vector3(.0,.257,.0),Vector3(.819,.537,.62),"event",job.id).collision_layer=8
	G.collider(self,Vector3(.092,.773,-.169),Vector3(.427,.254,.243),"event",job.id).collision_layer=8

func tick(now:float,reduced:bool=false)->void:
	var t:=now-start
	if drift:
		var erosion:=smoothstep(.0,3.42,t) if not reduced else 1.
		drift.position=Vector3(.28*erosion,.343-.524*erosion,-.12*erosion)
		if erosion>=1.:
			drift.queue_free()
			drift=null
	flap.rotation.y=side*(.35 if reduced else .42+.13*sin(t*4.8)+.052*sin(t*8.15))
