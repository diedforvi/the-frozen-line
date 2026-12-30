extends "res://landmarks/iney_stock.gd"
## Два независимых контакта. Верхняя лампа питается от ввода станции,
## нижняя замыкается через катушку. Отдельная линза связана с тягой.

const LIT:=Color("ffb446")
const READY:=Color("8cf0a1")
var needle:MeshInstance3D
var handle:MeshInstance3D
var contacts:Array[MeshInstance3D]=[]
var lever:=0.
var age:=0.
var voltage:=0.
var stable:=false
var panel:OmniLight3D

func install(parent:Node3D,state:Dictionary,done:bool) -> void:
	var pieces:=recall(parent,"relay")
	if not pieces.is_empty():
		needle=pieces[0]
		handle=pieces[1]
		panel=pieces[2]
		contacts.assign(pieces.slice(3))
	else:
		_cabinet(parent)
		remember("relay",[needle,handle,panel]+contacts)
	lever=1.36 if done else 0.
	voltage=1. if state.grid else 0.
	tick(0.,state,done,0.)

func _cabinet(parent:Node3D) -> void:
	start(parent,"Шкаф привода")
	var p:Vector3=Course.NODES.key
	seat(Vector3(p.x+.255,0.,p.z+.536),.718,.676,.327)
	shadows()
	g.box(p+Vector3(.191,0,0),Vector3(.351,.831,.556),IRON)
	g.box(p+Vector3(.007,0,0),Vector3(.054,.792,.529),FOREST)
	g.box(p+Vector3(-.018,0,0),Vector3(.022,.751,.477),PATINA)
	g.box(p+Vector3(.172,.429,0),Vector3(.467,.043,.639),IRON)
	g.box(p+Vector3(.172,.457,0),Vector3(.47,.029,.637),SNOW)
	g.ellipsoid(p+Vector3(.122,.47,.033),Vector3(.218,.032,.277),SNOW)
	solid(p+Vector3(.178,0,0),Vector3(.354,.862,.552))
	item("key",Vector3(.457,.847,.61))
	for s:int in [-1,1]:
		var y:=.277*s
		g.drum(p+Vector3(.006,y,-.269),.028,.137,BRASS,8)
		for t:int in [-1,1]:
			face(p+Vector3(-.029,s*.356,t*.213),.012,.013,ZINC,6)
		for j in 4:
			g.box(p+Vector3(.187,.121-.037*j,s*.28),Vector3(.189,.019,.016),RUBBER)
	face(p+Vector3(-.028,.184,-.071),.151,.017,IRON,22)
	needle=dial(p+Vector3(-.04,.184,-.071),.142,"24 В")
	# Рамка пульта с латунными ограничителями и старой рукоятью.
	plate(p+Vector3(-.055,-.186,-.014),.41,.319,IRON,GREY)
	for z in [-.159,.127]:
		g.box(p+Vector3(-.068,-.188,z),Vector3(.041,.052,.043),BRASS)
		g.box(p+Vector3(-.086,-.191,z),Vector3(.018,.035,.035),RUBBER)
	caption("ПРОБА",p+Vector3(-.063,-.069,-.013),.048,-PI*.5,TRIM,7.)
	var axle:=p+Vector3(-.067,-.207,-.013)
	face(axle,.057,.051,ZINC,16)
	var crank=G.new()
	crank.tube(FRONT*.017,FRONT*.076,.048,.045,BRASS,12)
	crank.tube(FRONT*.077,FRONT*.086,.028,.027,IRON,6)
	var tip:=Vector3(-.054,.151,0.)
	crank.rod(FRONT*.054,tip,.037,GREY,.034)
	crank.tube(tip+Vector3.RIGHT*.016,tip+FRONT*.028,.032,.036,BRASS,10)
	crank.tube(tip+FRONT*.027,tip+FRONT*.133,.029,.038,VERMILION,12)
	crank.tube(tip+FRONT*.133,tip+FRONT*.149,.038,.03,GOLD,12)
	handle=G.instance(shell,crank.finish(surface("iron")),axle)
	handle.name="Пробная рукоять"
	handle.visibility_range_end=32.
	for i in 3:
		var dot:=p+Vector3(-.035,.297-i*.105,.146)
		face(dot,.041,.018,IRON)
		face(dot+FRONT*.018,.034,.014,BRASS)
		face(dot+FRONT*.032,.026,.008,Color("3d302a"))
		var top=G.new()
		top.tube(dot+FRONT*.039,dot+FRONT*.049,.026,.022,LIT if i==0 else READY,12)
		var lit:MeshInstance3D=top.node(shell,G.material(true),false)
		lit.visibility_range_end=22.
		contacts.append(lit)
	panel=bulb(p+Vector3(-.55,.272,.096),.383,1.77,Color("ffdb9c"),true)
	finish()

func tick(dt:float,state:Dictionary,done:bool,dark:float) -> void:
	age=fmod(age+dt,TAU*10.)
	voltage=move_toward(voltage,float(state.grid),dt*2.35)
	needle.rotation.x=lerpf(-1.,.639,voltage)
	if state.grid and state.coil and not done:
		needle.rotation.x+=.028*sin(21.*age)+.008*sin(41.*age)
	if done:
		lever=minf(1.36,lever+dt)
	else:
		lever=0.
	handle.rotation.x=lerpf(-1.082,1.082,smoothstep(0.,.236,lever))
	stable=lever>=1.324
	contacts[0].visible=state.grid
	contacts[1].visible=state.grid and state.coil
	contacts[2].visible=stable
	panel.light_energy=(.042+.448*dark)*(.48 if not state.grid else 1.)
