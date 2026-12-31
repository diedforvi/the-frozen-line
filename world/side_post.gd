extends Node3D
## Три узла первой служебной линии. На № 002 скоба сдвигает заслонку,
## на № 003 маховик переводит стрелку, на № 004 бачок скрыт за грузом.
const G=preload("res://world/geometry.gd")
const Line=preload("res://core/service_line.gd")
const RED=Color("#b4442b")
const DARK=Color("#202829")
const IRON=Color("#4a4b41")
const YELLOW=Color("#f8b330")
const BRASS=Color("#bd8251")
const LINE=Color("#ead6ad")
const EMERALD=Color("#8afdc5")
var run
var index:int
var body:StaticBody3D
var brass:Node3D
var open_lamp:MeshInstance3D
var red_lamp:MeshInstance3D
var trace:MeshInstance3D
var sign_text:Label3D
var printed:Label3D
var mount:Vector3
var mark:=Vector3.ZERO
var checked:=-1.
var free:=false
var first:=true
var pose:=0.
var age:=0.
var last:=0.
var material_hint:=""

func install(session,k:int):
	run=session
	index=k
	mount=Line.where(k)
	position=mount+Vector3.BACK*20.*k
	rotation.y=PI*.5
	var g:=G.new()
	if k==3:position.z-=.06
	var back:=Color("#1a3b39") if k!=2 else Color("#4c3227")
	var wide:=.918 if k==2 else .81
	g.box(Vector3(.0,.0,-.153),Vector3(wide+.071,.827,.151),DARK)
	g.box(Vector3(.0,.0,-.071),Vector3(wide,.786,.035),back)
	g.box(Vector3(.0,.288,-.039),Vector3(wide-.045,.158,.031),RED if k==1 else YELLOW)
	for x in [-1,1]:
		g.box(Vector3((wide*.5-.041)*x,-.08,-.042),Vector3(.058,.54,.037),IRON)
		for y in range(3):
			var p:=Vector3((wide*.5-.041)*x,-.282+y*.202,-.025)
			g.tube(p,p+Vector3.BACK*.024,.019,.017,BRASS,8)
		for y in range(3):
			g.box(Vector3((wide*.5-.039)*x,.244+.042*y,-.019),Vector3(.063,.021,.027),DARK,Basis(Vector3.BACK,-.39))
	if k==2:_wheel(g)
	else:_shutter(g)
	g.node(self)
	var label:="ПОЧТА  /  001" if k==1 else ("003    ПУТЬ    004" if k==2 else "КУХНЯ")
	printed=G.caption(self,label,Vector3(.0,.288,-.015),.067,0.,LINE if k==1 else DARK)
	sign_text=G.caption(self,"",Vector3(.053,-.314,.006),.045)
	g=G.new()
	g.box(Vector3(-.278,-.311,-.012),Vector3(.074,.05,.028),YELLOW)
	red_lamp=g.node(self,G.material(true),false)
	g=G.new()
	g.box(Vector3(-.278,-.311,-.012),Vector3(.074,.05,.028),EMERALD)
	open_lamp=g.node(self,G.material(true),false)
	g=G.new()
	g.box(Vector3.ZERO,Vector3(.073,.021,.013),Color("#fff6c1"))
	trace=g.node(self,G.material(true),false)
	trace.visible=false
	if k!=3:
		body=G.collider(self,Vector3(.0,.0,.003),Vector3(.586,.369,.152),"side_post",k)
		body.collision_layer=0

func _shutter(g):
	g.box(Vector3(.0,.0,-.045),Vector3(.577,.311,.025),BRASS)
	g.box(Vector3(.0,.0,-.027),Vector3(.537,.275,.023),Color("#090a0d"))
	g.box(Vector3(.0,-.165,.005),Vector3(.58,.041,.14),IRON)
	for j in 8:
		g.box(Vector3(-.25+.07*j,-.141,.017),Vector3(.014,.019,.114),BRASS)
	brass=Node3D.new()
	add_child(brass)
	var h:=G.new()
	h.box(Vector3(.0,.0,-.016),Vector3(.519,.238,.041),RED)
	for q in [-1.,1.]:
		var p:=Vector3(.142*q,.0,.0)
		h.box(p,Vector3(.058,.131,.045),DARK)
		h.tube(p,p+Vector3.BACK*.094,.023,.021,YELLOW)
	h.tube(Vector3(-.147,.0,.094),Vector3(.147,.0,.094),.037,.037,YELLOW)
	h.node(brass)

func _wheel(g):
	for j in 18:
		var a:=PI*float(j)/17.
		g.box(Vector3(.281*cos(a),.204*sin(a),-.013),Vector3(.013,.031,.023),LINE,Basis(Vector3.BACK,a-PI*.5))
	g.box(Vector3(.0,-.034,-.045),Vector3(.143,.17,.123),DARK)
	brass=Node3D.new()
	add_child(brass)
	brass.position.y=-.022
	var h:=G.new()
	for i in 20:
		var a:=float(i)*TAU/20.
		var p:=Vector3(.182*cos(a),.182*sin(a),.068)
		var q:=Vector3(.182*cos(a+TAU/20.),.182*sin(a+TAU/20.),.068)
		h.tube(p,q,.021,.021,YELLOW,8,false)
		if i%5==0:h.rod(Vector3(.0,.0,.068),p,.03,RED)
	h.tube(Vector3(.0,.0,-.04),Vector3(.0,.0,.103),.067,.051,BRASS)
	h.rod(Vector3(.0,.0,.111),Vector3(.0,.212,.111),.023,LINE)
	h.box(Vector3(.0,.183,.111),Vector3(.049,.049,.022),RED,Basis(Vector3.BACK,.77))
	h.tube(Vector3(.18,.0,.062),Vector3(.18,.0,.148),.022,.03,IRON)
	h.node(brass)

func update(ice):
	if index==3 or ice.is_rebuilding() or checked==ice.progress():return
	checked=ice.progress()
	mark=Line.obstacle(index,ice)
	free=mark==Vector3.ZERO
	body.collision_layer=8 if free else 0

func interact(ice)->bool:
	if index==3 or ice.is_rebuilding() or not free or Line.obstacle(index,ice)!=Vector3.ZERO:return false
	return Line.operate(run,index)

func tick():
	var d:Dictionary=run.d
	if index==3:
		visible=d.delivered.has(3)
		if not visible:return
	var current:float=d.elapsed
	var delta:float=maxf(0.,current-last)
	last=current
	var mode:=Line.selected(d)
	var enabled:=Line.usable(d,index)
	var desired:=0.
	if index==2:desired=1. if mode==1 else (-1. if mode==2 else 0.)
	elif Line.enabled(d,index):desired=1.
	pose=desired if first else move_toward(pose,desired,delta*3.1)
	first=false
	if index==2:brass.rotation.z=pose*1.217
	else:
		# Заслонка уходит за табличку, не закрывая название окна и лампу.
		brass.position.y=.234*pose
		brass.position.z=-.125*smoothstep(.35,1.,pose)
	var active:=enabled and (free or index==3)
	open_lamp.visible=active
	red_lamp.visible=not active
	var status:="ЗАЩЁЛКА" if index==1 else "СТОП"
	if active:status="ПРИЁМ"
	elif Line.enabled(d,index):status="НЕТ ТОКА"
	if index==2 and mode==2:status="КУХНЯ  004"
	if index==3 and mode!=2:status="ПУЛЬТ  003"
	if status!=material_hint:
		material_hint=status
		sign_text.text=status
		sign_text.modulate=EMERALD if active else YELLOW
	age=current-d.cars[index].get("last_drop",-10.)
	trace.visible=active and age>=.0 and age<1.6
	if trace.visible:trace.position=Vector3(lerpf(-.242,.242,fposmod(age*1.89,1.)),-.218,.026)
