extends Node3D
## Съёмный почтовый кофр на шести креплениях. Рукоять появляется после
## снятия льда со всех шести точек. Физику прохода не меняет.
const W=preload("res://core/waybill.gd")
const G=preload("res://world/geometry.gd")
const C=preload("res://core/catalog.gd")
var index:int
var session
var checked:=-1.
var count:=0
var mark:=Vector3.ZERO
var studs:=[]
var hook:StaticBody3D
var handle:Node3D
var pickup:Vector3
var _ready_at:=-1.
const leather=Color("#9c4624")
const wear=Color("#b75a32")
const seam=Color("#ecd6a2")
const iron=Color("#393536")
const brass=Color("#dca65e")
const rim=Color("#5f3323")

func install(run,i:int) -> void:
	session=run
	index=i
	pickup=W.target(i)
	position=pickup+Vector3.BACK*C.STEP*i
	rotation.y=PI*.5
	var g:=G.new()
	for side in [-1,1]:
		g.box(Vector3(side*.246,.0,-.059),Vector3(.072,.55,.062),iron)
		g.rod(Vector3(side*.246,.242,-.047),Vector3(side*.246,.41,-.162),.044,rim,.032)
		g.box(Vector3(side*.246,.238,-.016),Vector3(.088,.032,.052),brass)
	g.box(Vector3(.0,0.,-.024),Vector3(.608,.397,.077),rim)
	g.box(Vector3(.0,-.028,.002),Vector3(.578,.293,.051),leather)
	g.box(Vector3(.0,.089,.031),Vector3(.574,.18,.036),wear)
	g.tube(Vector3(-.278,.181,.009),Vector3(.278,.181,.009),.035,.035,wear,14)
	for side in [-1,1]:
		g.box(Vector3(side*.163,.0,.049),Vector3(.039,.378,.02),rim)
		for p in [-1,1]:
			g.box(Vector3(side*.163+p*.024,.003,.067),Vector3(.008,.066,.015),brass)
			g.box(Vector3(side*.163,.003+p*.031,.067),Vector3(.056,.008,.015),brass)
	for j in 35:
		for y in [-.185,.005]:
			g.box(Vector3((j-17)*.016,y,.053 if y>-.05 else .026),Vector3(.009,.0023,.002),seam)
	g.box(Vector3(0.,-.086,.034),Vector3(.194,.068,.011),iron)
	g.box(Vector3(0.,-.086,.041),Vector3(.176,.052,.006),Color("#e6cca2"))
	for k in W.FIXINGS:
		g.tube(Vector3(k.x,k.y,.018),Vector3(k.x,k.y,.056),.033,.035,iron,14)
		g.tube(Vector3(k.x,k.y,.054),Vector3(k.x,k.y,.064),.031,.029,brass,14)
		var pin:=G.new()
		pin.tube(Vector3(k.x,k.y,.063),Vector3(k.x,k.y,.072),.021,.02,Color("#bcffae"),14)
		var lamp:=pin.node(self,G.material(true),false)
		lamp.visible=false
		studs.append(lamp)
	g.node(self).visibility_range_end=32.
	G.caption(self,"ПОЧТА",Vector3(0.,.079,.051),.044,0.,seam)
	G.caption(self,"%03d   /   ПС"%(index+1),Vector3(0.,-.086,.048),.023,0.,Color("#392b26"))
	handle=Node3D.new()
	add_child(handle)
	handle.position=Vector3(0.,.176,.059)
	var h:=G.new()
	for side in [-1,1]:
		h.tube(Vector3(side*.11,0.,0.),Vector3(side*.1,.081,0.),.013,.014,brass)
	h.tube(Vector3(-.104,.081,0.),Vector3(.104,.081,0.),.019,.019,iron)
	h.node(handle)
	hook=G.collider(self,Vector3(0.,.01,.026),Vector3(.643,.46,.159),"package",index)
	hook.collision_layer=0

func update(ice) -> void:
	if not visible or ice.is_rebuilding() or checked==ice.progress():return
	checked=ice.progress()
	count=0
	mark=Vector3.ZERO
	for j in W.FIXINGS.size():
		var offset:Vector2=W.FIXINGS[j]
		var fastener:=pickup+Vector3(-.11,offset.y,-offset.x)
		var box:=AABB(fastener-Vector3(0.,.058,.061),Vector3(4.72,.116,.122))
		if ice.intersects_box(box):
			if mark==Vector3.ZERO:
				var p:Vector3=ice.contact_point()
				if p.is_finite():mark=p
		else:
			count+=1
			studs[j].visible=true
	if count==W.FIXINGS.size():
		hook.collision_layer=8
		_ready_at=session.d.elapsed if _ready_at<0. else _ready_at
		if checked>0. and session.d.player.distance_to(pickup)<6. and not session.d.get("reported_bags",{}).has(index):
			if not session.d.has("reported_bags"):session.d.reported_bags={}
			session.d.reported_bags[index]=true
			session.sound.emit("switch")

func tick() -> void:
	if _ready_at<0.:handle.rotation.x=-PI+.09
	else:
		var ratio:=clampf((session.d.elapsed-_ready_at)*2.5,0.,1.)
		handle.rotation.x=lerpf(-PI+.09,.39,smoothstep(0.,1.,ratio))

func take(ice) -> bool:
	if count!=W.FIXINGS.size() or ice.is_rebuilding() or not visible:return false
	if not W.collect(session,index):return false
	hook.collision_layer=0
	hide()
	return true
