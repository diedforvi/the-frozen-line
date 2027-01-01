extends Node3D
## Предметы в проходе загружаются и выгружаются вместе с вагоном.
## Никаких невидимых целей сквозь лёд. На слой действий попали только
## аппараты, открытые муфты и контакты. У ленты и ограждения нет коллайдера.
const W=preload("res://core/wire.gd")
const Bay=preload("res://story/post_bay.gd")
const Recorder=preload("res://story/recorder.gd")
var bay:Bay
var console:Recorder
var heat_lamp:OmniLight3D
var heater:Node3D
const P=preload("res://story/reels/props.gd")
const G=preload("res://world/geometry.gd")
const Ch=preload("res://core/chapter.gd")
const Phone=preload("res://story/telephone.gd")
const Counter=preload("res://story/switchboard/fittings.gd")
const PAGE=Color("#ffe6b4")
const SEAL=Color("#b63526")
const DARK=Color("#393139")
const RIBBON:=Vector3(1.667,2.145,5.937)
var sheet:Node3D
var end:Node3D
var meter:Counter
var lights:Array[MeshInstance3D]=[]
var phones:Array[Phone]=[]
var barrier:Node3D
var run
var index:int
var angle:=.0
var flutter:=.0

func install(session,i:int)->void:
	run=session
	index=i
	if i in W.BAYS:
		bay=Bay.new()
		add_child(bay)
		bay.install(session,i)
	match i:
		W.OFFICE:
			_heater()
			console=Recorder.new()
			add_child(console)
			console.position=Recorder.MOUNT
			console.basis=P.SIDE
			console.install()
		0:
			make_strip()
			meter=Counter.new()
			add_child(meter)
			meter.make_meter(self)
		31:
			for n in 2:
				var rec:=Phone.new()
				add_child(rec)
				rec.install(n>0,true)
				phones.append(rec)
			_switch_wire()
		499:_fence()
	refresh()

func _heater()->void:
	# Подача проходит поверх коробки дверей. Петля остаётся за
	# косяками, без тел в проходе и на пути выдвижения трапа.
	var support:=P.pivot(self,Vector3(1.69,3.38,5.8),P.SIDE)
	var pipes:=P.new()
	var strip:=P.new()
	for side in [-1,1]:
		var elbow:=Vector3(.899*side,.0,.035)
		pipes.rod(elbow,elbow-Vector3.UP*2.39,.033,Color("#985334"))
		pipes.rod(elbow,elbow-Vector3(side*.71,0.,0.),.032,Color("#ac673d"))
		for j in 4:
			pipes.drum(elbow-Vector3.UP*(.21+j*.66),.047,.062,DARK)
		pipes.rod(elbow-Vector3(.022*side,2.4,.01),elbow-Vector3(.13*side,2.4,.01),.026,Color("#975023"))
		strip.rod(elbow-Vector3(.0,.13,-.032),elbow-Vector3(.0,2.38,-.032),.009,Color("#ffb05b"))
	pipes.slab(Vector3(0.,0.,.03),Vector3(.49,.121,.137),.026,DARK)
	for n in 3:
		strip.slab(Vector3(.139*(n-1),.0,.102),Vector3(.113,.043,.014),.012,Color("#ffb861"))
	pipes.join(support,P.STEEL)
	heater=strip.join(support,P.LIT,false)
	heat_lamp=P.omni(self,Vector3(2.42,2.56,5.83),Color("#ffaf60"),1.04,2.48)

func make_strip()->void:
	sheet=P.pivot(self,RIBBON,Basis(Vector3.UP,PI*.5)*Basis(Vector3.BACK,-.146))
	var g:=P.new()
	var length:=.246
	for j in 17:
		var s:=j/16.
		var a:=Vector3(0.,-.055*s,.086*s)
		g.rod(a-Vector3.RIGHT*length*.5,a+Vector3.RIGHT*length*.5,.008,PAGE,.003)
	g.box(Vector3(.0,-.065,.089),Vector3(length,.021,.004),PAGE)
	g.box(Vector3(.0,-.048,.086),Vector3(.194,.014,.006),SEAL)
	g.node(sheet,null,false)
	end=P.pivot(sheet,Vector3(.0,-.073,.089))
	var slip:=P.new()
	slip.slab(Vector3(0,-.116,.0),Vector3(.233,.237,.004),.003,PAGE)
	for x in [-.1,.10]:
		for i in 12:
			slip.disc(Vector3(x,-.012-.0186*i,.002),.0038,.0015,DARK,8)
		slip.box(Vector3(x*.906,-.106,.002),Vector3(.002,.201,.001),SEAL)
	for i in 4:
		slip.box(Vector3(.0,-.127-.008*i,.0024),Vector3(.123 if i!=1 else .141,.0016,.0014),DARK)
	var material:=G.material().duplicate() as StandardMaterial3D
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color=Color(1.2,1.1,.94)
	slip.node(end,material,false)
	G.caption(end,"И Н Е Й",Vector3(.0,-.056,.004),.023,.0,Color("#753123"),true)
	var tag:=P.new()
	tag.slab(Vector3(0,-.195,.003),Vector3(.166,.03,.004),.004,SEAL)
	for n in 7:tag.box(Vector3(-.066+.022*n,-.195,.006),Vector3(.008,.025,.002),PAGE,Basis(Vector3.BACK,.55))
	tag.node(end,material,false)

func wave(t:float)->void:
	end.rotation=Vector3(-.126-.207*sin(t*4.064)-.078*sin(t*11.41),.083*cos(t*5.56),.031*sin(t*5.45))

func _switch_wire()->void:
	var g:=P.new()
	var path:=[Phone.NEAR+Vector3(.078,.262,.0),Vector3(-1.25,3.126,5.875),Vector3(-1.184,3.312,5.771)]
	for k in range(10):
		var z:=5.62-1.304*k
		path.append(Vector3(-1.184,3.312,z))
		g.slab(Vector3(-1.19,3.32,z),Vector3(.056,.067,.041),.009,P.BRASS)
	path.append_array([Vector3(-1.19,3.304,-6.756),Vector3(-1.03,3.27,-6.926),Vector3(.856,3.274,-6.932),Vector3(1.027,3.106,-6.958),Phone.FAR+Vector3(0.,.285,.117)])
	g.cord(path,.017,Color("#803229"))
	g.join(self,P.PAINT)
	for n in 5:
		var p:=Vector3(-1.184,3.29,5.62-n*2.608)
		var glow:=P.new()
		glow.round_part(p,Vector3(.027,.031,.023),Color("#f8c071"))
		lights.append(glow.join(self,P.LIT,false))

func jack_point(i:int)->Vector3:
	return console.point(i)

func far_point()->Vector3:
	return phones[1].to_global(Vector3(0.,.066,.202))

func _fence()->void:
	barrier=P.pivot(self)
	for side in [-1,1]:
		var pole:=P.pivot(barrier,Vector3(4.09*side,0.,Ch.NOSE),Basis(Vector3.UP,side*PI*.5))
		var g:=P.new()
		g.drum(Vector3(.0,.051,.0),.282,.104,DARK,15,.158)
		g.drum(Vector3(.0,1.08,.0),.044,2.05,Color("#584336"),14)
		for j in 10:g.drum(Vector3(.0,.26+j*.164,.0),.046,.078,Color("#ed793c"),14)
		g.slab(Vector3(.0,1.538,.049),Vector3(1.05,.42,.061),.037,P.CREAM)
		g.slab(Vector3(.0,1.538,.082),Vector3(1.007,.375,.022),.026,SEAL)
		g.node(pole)
		G.caption(pole,"СТОП",Vector3(0.,1.596,.102),.138,.0,PAGE)
		G.caption(pole,"СВЯЗЬ",Vector3(0.,1.436,.102),.082,.0,PAGE)
		var head:=P.new()
		head.round_part(Vector3(0.,2.15,0.),Vector3(.092,.12,.092),Color("#ffac36"))
		head.node(pole,G.material(true),false)

func refresh()->void:
	var v:Dictionary=run.d.chapter
	if sheet:
		sheet.visible=not v.ribbon
		meter.wheel.rotation.x=Counter.ROLL if v.panel else 0.
		meter.flag.rotation.z=-.49 if v.panel else .515
	if barrier:barrier.visible=Ch.held(run.d)
	tick()

func tick()->void:
	var v:Dictionary=run.d.chapter
	var t:float=run.d.elapsed
	if bay:bay.tick()
	if console:
		heater.visible=W.heat(v)
		heat_lamp.visible=heater.visible
		console.at_rest(v.answer and W.branch(v),v.tape_mark,v.receiver==0,v.exchange,t)
	if sheet and sheet.visible:
		sheet.visible=not v.ribbon
		wave(t)
	if not phones.is_empty():
		var live:bool=W.connected(v) and not v.answer
		for i in 2:
			var power:=.0
			if live:power=.53+.214*sin(6.7*t)
			elif v.answer:power=.13
			phones[i].pulse(power)
		# Цепь показывает подачу тока. Бегущая к одной трубке дорожка
		# раньше невольно превращала лампы в постоянную стрелку.
		for lamp in lights:lamp.visible=live and fposmod(t,3.8)<3.51
