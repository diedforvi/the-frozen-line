extends Node3D
## Действующая почтовая щель встроена в тумбу под маршрутным плакатом.
## Игроку не приходится искать маленькую цель при каждой отправке.
const Exhibits=preload("res://world/exhibits.gd")
const G=preload("res://world/geometry.gd")
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
const SLOT=Vector3(-1.155,1.486,5.84)
const CARBON=Color("#28272a")
const PAINT=Color("#7e2920")
const TRIM=Color("#c79a54")
const METAL=Color("#665348")
var run
var state:Dictionary
var index:int
var cover:Node3D
var label:Label3D
var point:StaticBody3D
var diodes:MeshInstance3D
var pulse:MeshInstance3D
var active:=false
var button:MeshInstance3D
var package

func install(session,k:int) -> void:
	run=session
	state=run.car_data(k)
	index=k
	if S.Waybill.present(run,k):
		package=preload("res://world/dispatch_bag.gd").new()
		add_child(package)
		package.install(run,k)
	if C.car(k)==0:_post()
	if S.Rarities.LOTS.has(k):button=Exhibits.inside(self,k)
	refresh()

func _post() -> void:
	var box:=Node3D.new()
	add_child(box)
	box.position=SLOT
	box.rotation.y=PI*.5
	var g:=G.new()
	g.box(Vector3(.0,-.071,-.13),Vector3(.994,.728,.302),METAL)
	g.box(Vector3(0.,-.131,.024),Vector3(.952,.602,.044),PAINT)
	g.box(Vector3(0.,.022,.052),Vector3(.835,.215,.024),CARBON)
	for side in [-1,1]:
		g.box(Vector3(side*.464,-.051,.045),Vector3(.017,.655,.038),TRIM)
		g.box(Vector3(.0,-.95*.022+side*.208,.081),Vector3(.913,.014,.025),TRIM)
		for y in [-.368,.193]:
			g.tube(Vector3(side*.433,y,.048),Vector3(side*.433,y,.078),.016,.016,TRIM)
	g.box(Vector3(.0,.236,.026),Vector3(.987,.058,.168),TRIM)
	for k in range(6):
		g.box(Vector3((k-2.5)*.084,-.358,.058),Vector3(.062,.014,.026),CARBON)
	g.node(box).layers=1|(1<<14)
	cover=Node3D.new()
	cover.position=Vector3(0.,.128,.101)
	box.add_child(cover)
	var part:=G.new()
	part.box(Vector3(.0,-.094,.0),Vector3(.808,.19,.035),Color("#353236"))
	part.tube(Vector3(-.414,0.,0.),Vector3(.414,0.,0.),.021,.021,TRIM,12)
	part.box(Vector3(.0,-.146,.035),Vector3(.324,.021,.051),TRIM)
	part.node(cover).layers=1|(1<<14)
	label=G.caption(cover,"ПРИЁМ ЛЬДА",Vector3(0.,-.069,.026),.053,0.,Color("#f0daae"))
	var lit:=G.new()
	lit.box(Vector3(0.,-.279,.055),Vector3(.672,.023,.022),Color("#96eed3"))
	diodes=lit.node(box,G.material(true),false)
	var signal_mesh:=G.new()
	signal_mesh.box(Vector3(.0,-.279,.073),Vector3(.145,.042,.024),Color("#fff6cf"))
	pulse=signal_mesh.node(box,G.material(true),false)
	var plaque:=G.caption(box,"ЛИНИЯ   /   %03d"%(index+1),Vector3(.0,-.162,.097),.043,.0,Color("#e9d8b7"))
	plaque.visibility_range_end=12.
	for piece in [diodes,pulse,label]: piece.visibility_range_end=14.
	point=G.collider(box,Vector3(0.,-.048,.069),Vector3(.94,.545,.153),"mailport",index)
	point.collision_layer=0

func refresh() -> void:
	if button:
		button.visible=state.get("powered",false) and not run.d.discoveries.has(index)
	if not point:return
	active=state.get("powered",false)
	diodes.visible=active
	point.collision_layer=8 if active else 0
	label.modulate=Color("#ffd885") if active else Color("#716960")
	tick()

func tick() -> void:
	if package and package.visible:package.tick()
	if not point:return
	var age:float=run.d.elapsed-state.get("pulse",-10.)
	if age<0. or age>=1.13 or not active:
		pulse.visible=false
		cover.rotation.x=.0
		return
	pulse.visible=true
	pulse.position.x=lerpf(-.279,.279,fposmod(age*2.,1.))
	cover.rotation.x=-1.24*sin(PI*clampf(age/.92,.0,1.))

