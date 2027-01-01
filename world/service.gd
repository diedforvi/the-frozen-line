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
var mail_light:MeshInstance3D
var mail_flap:Label3D
var button:MeshInstance3D
var package
var desk
var side_post
var clue
var junction
const Desk=preload("res://world/desk.gd")

func install(session,k:int) -> void:
	run=session
	state=run.car_data(k)
	index=k
	if k>=0:
		junction=preload("res://story/line_post.gd").new()
		add_child(junction)
		junction.install(run,k)
	if k in [0,499] or k in S.Chapter.Wire.BAYS:
		clue=preload("res://story/clues.gd").new()
		add_child(clue)
		clue.install(run,k)
	if S.Waybill.present(run,k):
		package=preload("res://world/dispatch_bag.gd").new()
		add_child(package)
		package.install(run,k)
	if k in [1,2,3]:
		side_post=preload("res://world/side_post.gd").new()
		add_child(side_post)
		side_post.install(run,k)
	if C.car(k)==0:_post()
	if S.Rarities.LOTS.has(k):button=Exhibits.inside(self,k)
	if k in S.Jobs.SITES:
		desk=Desk.new()
		add_child(desk)
		desk.install(run,k)
	refresh()

func _post() -> void:
	if index==0:_post_sign()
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

# С обратной стороны притолоки. Табло видно через расчищенный проём
# со стороны плавильни. Створка и настоящий лёд его закрывают.
func _post_sign()->void:
	var head:=Node3D.new()
	add_child(head)
	head.position=Vector3(1.386,3.148,5.8)
	head.rotation.y=PI*.5
	var mount:=G.new()
	mount.box(Vector3.ZERO,Vector3(1.26,.224,.065),CARBON)
	mount.box(Vector3(0.,0.,.031),Vector3(1.22,.19,.014),Color("#264034"))
	for s in [-1,1]:
		mount.box(Vector3(0.,s*.097,.04),Vector3(1.23,.012,.014),TRIM)
		mount.box(Vector3(s*.604,0.,.04),Vector3(.012,.19,.013),TRIM)
		mount.box(Vector3(s*.49,.151,0.),Vector3(.041,.10,.045),METAL)
	mount.node(head)
	var g:=G.new()
	var a:=Vector3(-.403,.0,.051)
	for s in [-1,1]:
		g.box(a+Vector3(.0,s*.059,0.),Vector3(.204,.009,.009),Color("#fff6c1"))
		g.box(a+Vector3(s*.099,.0,0.),Vector3(.009,.119,.009),Color("#fff6c1"))
		g.tube(a+Vector3(s*.101,.057,.0),a+Vector3(0.,-.015,.0),.006,.006,Color("#fff6c1"))
	mail_light=g.node(head,G.material(true),false)
	mail_flap=G.caption(head,"ПРИЁМ ЛЬДА",Vector3(.129,.002,.048),.086,.0,Color("#ffe6a5"))
	mail_flap.visibility_range_end=22.

func refresh() -> void:
	if junction:junction.refresh()
	if clue:clue.refresh()
	if desk:desk.refresh()
	if button:
		button.visible=state.get("powered",false) and not run.d.discoveries.has(index)
	if not point:return
	active=state.get("powered",false)
	diodes.visible=active
	if mail_light:
		mail_light.visible=active
		mail_flap.visible=active
	point.collision_layer=8 if active else 0
	label.modulate=Color("#ffd885") if active else Color("#716960")
	tick()

func tick() -> void:
	if junction:junction.tick()
	if clue:clue.tick()
	if side_post:side_post.tick()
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

