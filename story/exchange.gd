extends "res://story/reels/stage.gd"
## Действие игрока уже выбрано по лучу в салоне. Здесь крупно видно,
## как штекер выходит из парковочного гнезда и принимается катушкой.
const Deck=preload("res://story/recorder.gd")
const Arms=preload("res://story/switchboard/forearms.gd")
const Car=preload("res://train/car.gd")
var lens:Camera3D
var deck:=Deck.new()
var glove:=Arms.new()
var warm:OmniLight3D
var thread:Node3D
var tension:Node3D

func install(cam:Camera3D)->void:
	lens=cam
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.current=true
	lens.near=.011
	lens.far=31.
	light_room(Color("#c5d3e2"),.42,Color("#a3b8c5"),1.03)
	lens.environment=environment
	var car:=Car.new()
	add_child(car)
	car.setup(99,0,{"open":true,"loot":true,"powered":false},true)
	car.basis=G.SIDE.inverse()
	car.position=-(car.basis*Deck.MOUNT)
	add_child(deck)
	deck.install(false)
	add_child(glove)
	glove.enabled(0,false)
	glove.toy.visible=false
	glove.light(.53,.04)
	warm=G.omni(self,Vector3(-.445,.282,.675),AMBER,.73,1.56)
	G.omni(self,Vector3(.774,.0,.843),BLUE,.91,2.1)
	G.omni(self,Vector3(-1.28,.32,1.526),Color("#ffd6a7"),1.48,4.21)
	var back:=G.new()
	for i in 12:
		var x:=(i-5.5)*.136
		back.slab(Vector3(x,.0,-.183),Vector3(.135,1.6,.201),.012,Color("#714732").lightened(.026*(i%3)))
	back.join(self,G.UPRIGHT)
	thread=G.pivot(deck,Vector3(.128,.051,.208))
	var tape:=G.new()
	tape.cord([Vector3.ZERO,Vector3(.017,.041,.002),Vector3(.021,.11,.025),Vector3(-.013,.16,.031)],.0042,Color("#ae6648"),8)
	tape.join(thread,G.CLOTH)
	tension=G.pivot(deck,Vector3(-.114,.07,.208))
	var spring:=G.new()
	spring.rod(Vector3.ZERO,Vector3(.044,.045,.0),.014,G.BRASS)
	spring.disc(Vector3(.044,.045,.0),.014,.016,LEAD)
	spring.join(tension,G.STEEL)

func _take(t:float)->Vector3:
	var across:=smoothstep(1.33,2.05,t)
	var lift:=smoothstep(1.09,1.421,t)-smoothstep(1.99,2.32,t)
	var p:=Deck.PARK.lerp(Deck.RIGHT,across)+Z*.105*lift+U*.021*sin(across*PI)
	var weight:=smoothstep(.72,1.038,t)-smoothstep(2.42,2.646,t)
	var near:=smoothstep(.12,.817,t)-smoothstep(2.55,3.32,t)
	var wrist:=Vector3(.875,-.343,.12).normalized()
	var finger:=p+.091*Z
	var point:=Arms.enter(1,finger,Z,wrist,Vector3(.681,-.482,.714),1.-near)
	glove.hold(1,point,Z,wrist,Vector3(.744,-.519,.756),.0187,1.-weight,.38+.56*lift)
	return p

func sample(shot:String,u:float,movement:bool)->void:
	var t:float=u*Sequence.TIME[shot]
	var move:=smoothstep(.0,1.,u) if movement else .41
	var speed:=.0
	var volume:=.0
	var p:=Deck.RIGHT
	var playing:=true
	glove.enabled(1,shot=="patch")
	thread.visible=shot=="coast" and t>.38
	thread.rotation.z=smoothstep(.38,1.24,t)*2.71
	match shot:
		"patch":
			p=_take(t)
			speed=maxf(.0,t-2.84)
			frame(Vector3(-.206,.071,1.083)+Vector3(.006,.02,.061)*move,Vector3(.156-.022*move,-.114,.237),43.,.071,1.28)
		"spool":
			speed=t+.51
			volume=_voice(t,.17,7.03,[[1.89,2.588],[3.89,4.1]])
			frame(Vector3(-.559,.288,.888)+Vector3(.231,-.053,-.122)*move,Vector3(-.122+.11*move,.195,.181),39.,.202,1.46)
		"vu":
			speed=7.98+t
			volume=_voice(t,.08,5.66,[[.54,1.35],[2.14,3.031]])
			frame(Vector3(.221,.237,.735)+Vector3(-.18,-.034,.072)*move,Vector3(.009,.186-.107*move,.183),32.,.144,2.72)
		"coast":
			speed=14.18+minf(t,.38)+.58*(1.-exp(-maxf(t-.38,.0)*1.724))
			frame(Vector3(.032,.132,1.162)+Vector3(.085,.126,.623)*move,Vector3(.0,.034,.116),51.,.39,2.12)
	tension.rotation.z=-.42*smoothstep(.3,.84,t) if shot=="coast" else .023*sin(17.*speed)
	deck.pose(p,speed,volume,playing)
	warm.light_energy=.77+volume*.114
	lens.look_at_from_position(eye,subject,U)
	lens.fov=field

func _voice(t:float,a:float,b:float,gaps:Array)->float:
	var env:=smoothstep(a,a+.12,t)*(1.-smoothstep(b-.11,b,t))
	for pause in gaps:
		env*=1.-smoothstep(pause[0]-.06,pause[0]+.13,t)+smoothstep(pause[1],pause[1]+.063,t)
	return env*clampf(.61+.23*sin(t*24.57)+.14*sin(16.72*t),.0,1.)
