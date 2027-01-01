extends "res://story/reels/stage.gd"
## Морозное утро у почты. Эпизод с окнами использует копию выемки
## игрока. Сценические инструменты никогда не вызывают Route.mine.
const Coach=preload("res://train/car.gd")
const C=preload("res://core/catalog.gd")
const Ice=preload("res://ice/ice.gd")
const Grove=preload("res://landmarks/grove.gd")
const Actor=preload("res://story/switchboard/performer.gd")
const Arms=preload("res://story/switchboard/forearms.gd")
const Prop=preload("res://story/clues.gd")
const Brigade=preload("res://story/brigade.gd")
const Tent=preload("res://story/camp.gd")
const Weather=preload("res://story/crossing/film.gd")
const Tape:=Vector3(1.81,1.975,5.951)
var lens:Camera3D
var car:=Coach.new()
var crew:Node3D
var post:=Tent.new()
var vera:=Actor.new()
var timur:=Actor.new()
var book:=Prop.new()
var tools:Arms
var light:DirectionalLight3D
var lamp:OmniLight3D
var soft:OmniLight3D
var glass_fill:OmniLight3D
var blade:Node3D
var shovel:Node3D
var sky:=Weather.new()
var beams:Array[MeshInstance3D]=[]
var party:Brigade
var daylight:=1.
var night:=false
var copy:Dictionary={}
var clear_view:=false
var cart:Node3D

func configure(shot:String,data:Dictionary,clean:bool)->void:
	night=shot=="windows"
	copy=data
	clear_view=clean

func install(camera:Camera3D)->void:
	lens=camera
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.current=true
	lens.near=.023
	lens.far=128.
	light_room(Color("#aac6ed").lerp(Color("#c5ddee"),daylight),.61,Color("#152038").lerp(Color("#c1d8e6"),daylight),1.05)
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	environment.adjustment_contrast=1.09
	environment.fog_enabled=true
	environment.fog_light_color=Color("#293d5d").lerp(Color("#b9d1df"),daylight)
	environment.fog_density=.0093
	environment.fog_light_energy=.81
	lens.environment=environment
	light=DirectionalLight3D.new()
	light.rotation=Vector3(-.689,1.561,.0)
	light.light_energy=1.24
	light.light_color=Color("#ffe9c9")
	light.shadow_enabled=true
	light.shadow_bias=.015
	light.shadow_normal_bias=.46
	light.shadow_blur=1.3
	light.directional_shadow_max_distance=45.
	add_child(light)
	_yard()
	_carriage()
	if night:
		party=Brigade.new()
		add_child(party)
		party.hide()
	crew=G.pivot(self)
	crew.add_child(vera)
	crew.add_child(timur)
	vera.make("vera")
	timur.make("timur")
	crew.add_child(book)
	book.make_strip()
	soft=G.omni(crew,Vector3(3.181,2.699,5.594),Color("#ffe8cd"),.376,3.)
	glass_fill=G.omni(crew,Vector3(2.095,2.434,5.651),Color("#ffe1a0"),.456,1.165)
	_tools()
	add_child(sky)
	sky.near_snow=sky._snow(sky.ground,false)
	sky.near_snow.position=Vector3(2.721,.0,7.63)
	sky.wide_snow=sky._snow(sky.powder,true)
	sky.wide_snow.position=Vector3(4.,.0,12.)
	crew.visible=not night
	lamp=G.omni(self,Vector3(3.243,2.412,-4.358),Color("#ffb160"),.0,5.46)

func _yard()->void:
	var snow:=G.new()
	snow.box(Vector3(.0,-.153,-6.76),Vector3(160.,.306,179.),Color("#e2eff7"))
	var trees:=[]
	for side in [-1,1]:
		for i in 61:
			var z:=rng.randf_range(-74.,29.)
			var x:float=side*(rng.randf_range(11.,48.)+(17. if side==1 and z> -23. else .0))
			var basis:=Basis(U,i*1.613)*rng.randf_range(.57,1.68)
			trees.append(Transform3D(basis,Vector3(x,.0,z)))
			if i%2==0:
				snow.ellipsoid(Vector3(x*.85,-.443,z),Vector3(3.21,rng.randf_range(.71,2.132),5.23),Color("#e0eef8"),16,8)
		for j in 17:
			var center:=Vector3(side*(2.03+.16*cos(j*3.71)),-.34,j*1.22-10.)
			snow.ellipsoid(center,Vector3(.642,rng.randf_range(.31,.44),1.46),Color("#e0eef8"),15,6)
	snow.join(self,G.PAGE)
	Grove.batch(self,trees,0,809)
	var road:=G.new()
	for i in range(-65,16):
		road.box(Vector3(.0,.009,i*.721),Vector3(2.841,.057,.211),Color("#634a3c"))
	for side in [-1,1]:road.box(Vector3(.76*side,.074,-17.),Vector3(.093,.14,56.),Color("#877f78"))
	for i in range(-99,26):
		var h:=i*.606
		road.box(Vector3(8.42,.005,h),Vector3(2.42,.046,.169),Color("#8c8383"))
		for side in [-1,1]:
			var q:=Vector3(8.42+side*.767,.048,h)
			road.box(q,Vector3(.082,.081,.617),G.IRON)
			road.box(q+U*.053,Vector3(.092,.043,.617),G.SILVER)
			road.box(q+R*side*.084,Vector3(.073,.051,.097),Color("#574339"))
	for i in 17:
		var q:=Vector3(10.47,.0,-3.18-4.852*i)
		road.tube(q,q+U*4.226,.074,.052,Color("#4a4b4c"),12)
		road.rod(q+U*4.204,q+U*4.232-R*.883,.063,G.IRON)
		road.box(q+U*4.231-R*.87,Vector3(.417,.131,.279),G.IRON)
		road.box(q+U*4.161-R*.87,Vector3(.359,.035,.231),G.HONEY)
		if i<16:
			var cable:=[]
			for n in 15:
				var a:=n/14.
				cable.append(q+U*(4.236-.254*sin(PI*a))-Z*4.852*a)
			road.cord(cable,.021,G.IRON)
		if i%2==0:
			road.slab(q+U*1.713,Vector3(.586,.369,.05),.036,G.BLUE)
			G.type(self,"%03d"%(i+1),q+U*1.732+Z*.038,.493,.182,G.CREAM)
	for n in 27:
		var s:=1. if n%2==0 else -1.
		var q:=Vector3(3.798+.38*sin(n*.518)+s*.121,.007,11.882-n*.608)
		road.round_part(q,Vector3(.083,.012,.159),Color("#b6cddf"),10,4,Basis(U,.2*sin(n*.41)))
	road.join(self,G.UPRIGHT)
	add_child(post)
	post.install(false)
	var depot:=preload("res://station/building.gd").new()
	depot.install(self,false,{"grid":false,"door":{}})
	_sled()

func _carriage()->void:
	add_child(car)
	car.setup(0,0,{"open":night,"powered":night,"switched":night,"loot":true},true)
	for i in 4:
		if i>0:
			var coach:=Coach.new()
			add_child(coach)
			coach.position.z=-20.*i
			coach.setup(i,C.car(i),{},false)
		if clear_view and i==0:
			car.update_ramp(null)
			continue
		var frost:=Ice.new()
		add_child(frost)
		frost.position.z=-20.*i
		frost.setup(i,C.sort_id(i),C.thickness(i),copy if i==0 else {},i==0)
		if i==0 and night:car.update_ramp(frost)
	for j in 3:
		var z:float=-5.805+j*1.471
		if night:
			G.omni(car,Vector3(1.644,2.579,z),Color("#ffa35f"),1.25,2.16)
			var halo:=G.veil(car,Vector3(1.605 if clear_view else 2.101,2.529,z),1.84,1.91,Color(1.,.720,.381,.29 if clear_view else .435),G.SIDE,0,2.07)
			halo.mesh.material.render_priority=58
			beams.append(halo)

func _sled()->void:
	cart=G.pivot(self)
	var frame_parts:=G.new()
	frame_parts.slab(Vector3(0.,.578,.0),Vector3(1.953,.236,2.997),.058,Color("#b95338"))
	frame_parts.slab(Vector3(0.,1.129,.32),Vector3(1.543,.954,1.412),.079,Color("#e3af5b"))
	for side in [-1,1]:
		for z in [-.971,1.011]:
			var q:=Vector3(.758*side,.388,z)
			frame_parts.tube(q-R*.043,q+R*.043,.311,.314,G.IRON,22)
			frame_parts.tube(q-R*.046,q+R*.046,.167,.167,G.COPPER,19)
			frame_parts.tube(q-R*.06,q+R*.06,.102,.102,G.IRON,14)
		frame_parts.slab(Vector3(side*.767,1.35,.405),Vector3(.82,.43,.037),.031,G.INK,G.SIDE)
		frame_parts.slab(Vector3(side*.359,1.34,1.027),Vector3(.637,.424,.034),.018,G.BLUE)
	frame_parts.slab(Vector3(.0,1.646,.312),Vector3(1.678,.096,1.541),.026,Color("#dddfe2"))
	frame_parts.join(cart,G.STEEL)
	var glint:=G.new()
	for s in [-1,1]:glint.disc(Vector3(.63*s,.833,1.069),.074,.039,Color("#f24f24"))
	glint.join(cart,G.LIT)

func _tools()->void:
	tools=Arms.new()
	crew.add_child(tools)
	for k in 2:tools.enabled(k,false)
	tools.light(.74,.092)
	blade=G.pivot(crew)
	var grip:=G.new()
	grip.tube(Vector3(.0,-.331,.0),Vector3(.0,.181,.0),.021,.021,Color("#9a5d31"),18)
	grip.tube(Vector3(.0,-.179,.0),Vector3(.0,-.074,.0),.023,.024,Color("#242427"),18)
	grip.tube(Vector3(.0,.111,.0),Vector3(.0,.217,.0),.026,.03,G.IRON,18)
	grip.slab(Vector3(0.,.252,.0),Vector3(.432,.11,.015),.013,G.SILVER)
	grip.slab(Vector3(0.,.198,.009),Vector3(.429,.034,.034),.011,G.COPPER)
	for j in 5:grip.disc(Vector3(.082*(j-2),.198,.028),.009,.007,Color("#2d2c2b"),8)
	grip.join(blade,G.STEEL)
	shovel=tools.toy
	var crate:=G.new()
	var q:=Vector3(3.202,.266,5.575)
	crate.box(q-U*.14,Vector3(.619,.216,.571),Color("#75442c"))
	crate.box(q+U*.035,Vector3(.619,.041,.571),Color("#462823"))
	crate.box(q+Z*.186+U*.118,Vector3(.581,.058,.094),G.IRON)
	for j in 5:
		for s in [-1,1]:
			var h:=q+U*(.107*j-.201)
			crate.box(h+Z*.291*s,Vector3(.631,.097,.022),Color("#986038"))
			crate.box(h+R*.317*s,Vector3(.019,.098,.575),Color("#9c663e"))
	for s in [-1,1]:
		crate.box(q+R*.201*s+Z*.31,Vector3(.029,.531,.017),G.IRON)
		crate.box(q+Z*.159*s+R*.326,Vector3(.017,.531,.03),G.IRON)
		crate.tube(q+Vector3(.049,.247,.043*s),q+Vector3(.186,.47,.074*s),.026,.024,G.BRASS)
	# Донышко совка стоит в открытой скобе на поперечине.
	var dock:=Vector3(3.18,.617,5.662)-(Basis(U,.397)*Basis(R,.218)*Basis(Z,.227)).y*.084
	crate.box(dock-U*.016,Vector3(.612,.032,.109),Color("#834729"))
	crate.disc(dock+U*.001,.034,.003,G.IRON,18,Basis(R,PI*.5))
	for sign_x:float in [-1.,1.]:
		crate.box(dock+Vector3(.032*sign_x,.018,-.003),Vector3(.006,.036,.057),G.IRON)
	crate.join(crew,G.WOOD)

func _ribbon(t:float)->void:
	# Указывая на край, Вера следит за бумагой. В просьбе
	# обращается к собеседнику, в конце проверяет, не порвалась ли лента.
	var label:=crew.to_local(book.end.to_global(Vector3(.0,-.097,.003)))
	var hero:=eye if t>=2.1 and t<5.481 else Vector3(3.1,1.67,5.75)
	var question:=smoothstep(1.816,2.379,t)*(1.-smoothstep(4.863,5.407,t))
	var direct:=smoothstep(1.793,2.232,t)*(1.-smoothstep(4.864,5.187,t))
	var worry:=smoothstep(2.396,3.257,t)*(1.-smoothstep(4.613,5.453,t))
	var nod:=sin(PI*smoothstep(3.117,3.994,t))
	var feeling:=Vector3(.052+.579*worry,.138+.251*(1.-question),-.233*worry)
	var tilt:=Vector3(-.047*nod,.0,-.071*worry+.018*direct)
	var blink:=Actor.blink_at(t,1.984)+Actor.blink_at(t,4.954)
	vera.focus(t,vera.sweep(label,hero,question),1.,vera.sweep(label,hero,direct),feeling,tilt,blink)
	vera.speak("v20",t-.16)
	# Тимур отводит внимание от ледяной стенки только услышав просьбу.
	var move:=smoothstep(5.996,6.641,t)
	var turn:=smoothstep(5.972,6.479,t)
	var guest:=eye if t>=5.481 else Vector3(3.478,1.643,6.058)
	var lift:=sin(PI*smoothstep(6.039,7.927,t))
	timur.focus(t,timur.sweep(label,guest,move),.0,timur.sweep(label,guest,turn),
		Vector3(.579*lift,.374*(1.-move),.164*move),Vector3(.034*lift,.0,.042*lift),Actor.blink_at(t,6.085))

func _offer(t:float,voice:float)->void:
	# Плечо остаётся у черенка. Взгляд поднимается на собеседника
	# и проверяет его хват прежде, чем Тимур разожмёт пальцы.
	var tool:=shovel.position+shovel.basis.y*lerpf(.239,.081,smoothstep(2.98,3.332,t))
	var glance:=smoothstep(1.474,1.823,t)*(1.-smoothstep(3.037,3.403,t))+smoothstep(4.137,4.456,t)
	var turn:=smoothstep(1.539,1.953,t)*(1.-smoothstep(3.123,3.52,t))+smoothstep(4.239,4.836,t)
	var six:=sin(PI*smoothstep(1.77,2.767,t))
	var kind:=smoothstep(2.773,3.888,t)*(1.-smoothstep(5.201,5.931,t))
	var nod:=sin(PI*smoothstep(2.046,2.661,t))
	var mood:=Vector3(.159+.538*six,.184*(1.-glance),.065+.61*kind)
	var tilt:=Vector3(-.054*nod,.0,-.038*six+.062*kind)
	# Смена объектива на 3,12 с приходится на перевод взгляда вниз.
	# У собеседника при этом одна непрерывная траектория.
	var guest:=eye.lerp(Vector3(3.58,1.72,6.7),1.-smoothstep(.0,.084,absf(t-3.12)))
	timur.focus(t,timur.sweep(tool,guest,turn),voice,timur.sweep(tool,guest,glance),mood,tilt,
		Actor.blink_at(t,1.554)+Actor.blink_at(t,4.238))
	timur.speak("v29",t-1.01)

func _meet(shot:String,t:float)->void:
	var showing:=shot=="ribbon"
	var passing:=shot=="trowel"
	var point:=smoothstep(.0,.68,t)*(1.-smoothstep(4.94,6.25,t)) if showing else .0
	var up:=1.-.52*smoothstep(1.47,2.7,t)
	var left:=Vector3(2.247,1.092,6.307).lerp(Vector3(2.097,1.892,6.111),point*up)
	var hero:=Vector3(3.478,1.643,6.058)
	var look:=Tape if showing else hero
	var v:=Vector3(2.51,.02,6.63)
	vera.play(t,v,.139,look,Vector3(-.052,-.026,.018),.0,showing)
	vera.reach(0,left,Vector3(-.481,.0,.63),-.435)
	var lunge:=smoothstep(4.777,6.116,t)*(1.-smoothstep(6.277,7.743,t)) if showing else .0
	var lean:=smoothstep(.0,.629,t)*(1.-smoothstep(.72,1.77,t)) if passing else .0
	var hand_back:=smoothstep(3.892,5.182,t) if passing else .0
	var give:=smoothstep(.881,2.628,t) if passing else .0
	# Перед замахом он встаёт ближе и левее ящика. При опущенном
	# скребке рука у пятки черенка остаётся согнутой в локте.
	var place:=Vector3(2.675,.013,5.233) if passing else Vector3(2.608,.013,5.328)
	var face:=hero if passing else Tape
	var voice:=1. if passing and t>.96 and t<5.46 else .0
	var spot:=face.lerp(Vector3(3.179,.61,5.611),lean)
	timur.play(t,place,-2.974,spot,Vector3(-.118-.762*lean,-.016,.031),voice,passing or showing)
	if showing:_ribbon(t)
	blade.visible=not passing
	shovel.visible=passing
	tools.enabled(1,passing and t>2.91)
	if not passing:
		var b:=Vector3(2.54,1.226,5.58).lerp(Vector3(2.321,1.641,5.727),lunge)
		b.y+=.022*sin(t*3.097)
		var rot:=Basis(U,1.726)*Basis(Z,-.33+lunge*.66)*Basis(R,.113)
		blade.transform=Transform3D(rot,b)
		timur.reach(1,b+rot.y*.044,Vector3(-.55,-.58,-.114),.09)
		timur.reach(0,b-rot.y*.235,Vector3(.6,-.83,.07),-.56)
		timur.close_on(1,rot.y,21,.0,Vector3(-.055,-.29,-1.))
		timur.close_on(0,rot.y,21,.0,Vector3(.84,-.24,-.512))
		return
	var palm:=Vector3(3.18,.617,5.662).lerp(Vector3(2.904,1.219,5.9),give)
	palm+=U*(.036*smoothstep(.807,1.083,t)*(1.-smoothstep(1.134,1.46,t))+.014*sin(3.39*t)*give)
	palm=palm.lerp(Vector3(3.16,1.171,6.118),hand_back)
	var held:=Basis(U,.397)*Basis(R,.218-.186*give-.163*hand_back)*Basis(Z,.227-.341*give)
	shovel.transform=Transform3D(held,palm)
	_offer(t,voice)
	var t_hold:=palm+held.y*.121
	var reach:=smoothstep(.0,.548,t)
	var settle:=t_hold.lerp(Vector3(3.001,1.11,5.676),hand_back)
	timur.reach(0,settle+Vector3(.045,.157,-.226)*(1.-reach),Vector3(.793,-.69,.2),.219)
	var loosen:=1.-smoothstep(.373,.731,t)+smoothstep(3.811,4.217,t)
	timur.close_on(0,held.y,18,loosen,Vector3(.592,-.076,-.835))
	if tools.gloves[1].visible:
		var take:=smoothstep(2.91,3.678,t)
		var hand:=tools.enter(1,palm,held.y,held.x,palm+Vector3(.376,-.141,.51),1.-take)
		tools.hold(1,hand,held.y,held.x,Vector3(3.697,.986,6.535),.0164,1.-smoothstep(3.631,3.817,t),.39+hand_back*.16)
		tools.light(.7,.117)

func sample(shot:String,u:float,movement:bool)->void:
	var t:float=Sequence.TIME[shot]*u
	var ease:=smoothstep(.0,1.,u) if movement else .41
	var after:=shot=="windows"
	sky.ground.set_shader_parameter("t",t)
	sky.powder.set_shader_parameter("t",t)
	crew.visible=not after
	light.light_energy=lerpf(.13,.61,daylight) if after else 1.21
	environment.ambient_light_energy=lerpf(.178,.516,daylight) if after else .62
	light.light_color=Color("#b2d8fa") if after else Color("#ffecd1")
	lamp.light_energy=.67 if after else .0
	cart.visible=shot=="post"
	cart.position=Vector3(8.42,.017,10.38-t*4.83)
	book.wave(t)
	match shot:
		"post":
			if t<1.891:
				var p:=post.board.position
				var a:=smoothstep(.0,1.891,t) if movement else .5
				frame(p+Vector3(-2.41,1.524,-.881)+Vector3(-.35,.043,-.633)*a,p+Vector3(.0,1.45,.303),43.,.79,1.65)
			else:
				var a:=smoothstep(1.891,4.6,t) if movement else .5
				frame(Vector3(5.716,1.672,11.67)+Vector3(-.446,.018,-2.765)*a,Vector3(3.33,1.401,5.39),49.,1.41,1.6)
		"ribbon":
			if t<2.1:
				frame(Vector3(2.922,2.052,5.812)+Vector3(-.197,.028,.147)*ease,Tape,32.,.37,2.5)
			elif t<5.481:
				frame(Vector3(3.155,1.674,5.735)+Vector3(-.34,.0,-.069)*ease,Vector3(2.434,1.589,6.504),37.3,.46,3.13)
			else:
				frame(Vector3(3.631,1.891,6.532)+Vector3(-.271,-.061,-.19)*ease,Vector3(2.446,1.595,5.479),46.,.47,2.83)
		"trowel":
			if t<1.36:
				frame(Vector3(3.442,.988,6.595),Vector3(3.18,.674,5.637),44.,.55,3.)
			elif t<3.12:
				frame(Vector3(3.656,1.88,6.57)+Vector3(-.114,.032,.0)*ease,Vector3(2.807,1.609,5.41),33.,.53,2.51)
			else:
				var a:=smoothstep(3.12,5.93,t) if movement else .52
				frame(Vector3(3.565,1.536,6.83)+Vector3(-.014,.016,-.027)*a,Vector3(2.978,1.39,5.974)+Vector3(.176,.0,.144)*a,44.,.58,2.96)
		"windows":
			for patch in beams:patch.visible=t<4.96
			if t<4.96 or not party:
				if party:party.hide()
				frame(Vector3(7.424,1.66,-3.3)+Vector3(-.221,.371,-1.131)*ease,Vector3(1.526,2.304,-4.334),36.,.89,1.63)
			else:
				var a:=smoothstep(4.96,8.5,t) if movement else .41
				party.show()
				party.permit=not car.ramp_blocked()
				party.sample(t-4.96)
				frame(Vector3(6.191,1.581,10.15)+Vector3(-.57,.14,-.26)*a,Vector3(3.911,1.05,5.8)+Vector3(-1.78,.44,.0)*a,41.,.87,1.93)
	if not after:_meet(shot,t)
	lens.look_at_from_position(eye,subject,U)
	lens.fov=field
