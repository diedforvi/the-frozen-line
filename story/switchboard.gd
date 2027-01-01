extends Node3D
## Почтовый вагон № 001. Единственное время постановки передаётся извне.
## Клеймо, механика, освещение, руки и камера поддерживают произвольный
## переход в кадр, в том числе из конца в начало и обратно.
const Coach=preload("res://train/car.gd")
const L=preload("res://train/layout.gd")
const Grove=preload("res://landmarks/grove.gd")
const G=preload("res://world/geometry.gd")
const Parts=preload("res://story/switchboard/fittings.gd")
const Arms=preload("res://story/switchboard/forearms.gd")
const Actor=preload("res://story/switchboard/performer.gd")
const Strip=preload("res://story/switchboard/dispatch.gd")
const Traces=preload("res://story/switchboard/traces.gd")
const DURATION={"lid":3.5,"pull":1.7,"lamp":6.2,"meter":2.4,"tape":7.,"give":4.25}
const HIT=Vector3(-.264,3.166,2.913)
const FLOOR=.916
var daylight:=1.
const BOLT=Vector3(.0,.0,.111)
const RACK=Basis(Vector3(0.,0.,1.),Vector3.UP,Vector3.LEFT)
var atlas_before:=-1
var lens:Camera3D
var car:Coach
var crew:Node3D
var timur:Actor
var vera:Actor
var strip:Strip
var hands:Arms
var sparks:Traces
var rim:OmniLight3D
var step_fill:OmniLight3D
var parts:Parts
var panel:Node3D
var air:Environment
var source:OmniLight3D
var lamp:OmniLight3D
var window:OmniLight3D
var work:OmniLight3D
var cold:SpotLight3D
var bounce:SpotLight3D
var overhead:SpotLight3D
var motion:=true
var current:=""
var bright:=.0
var fraction:=.0
var shot_time:=.0
var frame_name:=""
var illuminance:=.0

## Подготовить отдельный SubViewport с собственным миром и переданной камерой.
func install(camera:Camera3D) -> void:
	lens=camera
	lens.current=true
	lens.near=.023
	lens.far=64.
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	if car:
		sample("lid",.0,true)
		return
	_build_air()
	car=Coach.new()
	add_child(car)
	car.setup(0,L.MAIL,{"open":true,"loot":true,"switched":false,"powered":false},true)
	car._breaker_lever.visible=false
	parts=Parts.new()
	add_child(parts)
	panel=Parts.pivot(self,L.BOARD)
	panel.basis=RACK
	parts.make_panel(panel)
	# Используем оригинальную вилку рубильника. Удлинение рукояти
	# держат две ладони с обеих сторон от рабочего вала.
	var fork:=MeshInstance3D.new()
	fork.mesh=car._breaker_lever.mesh
	fork.material_override=car._breaker_lever.get_surface_override_material(0)
	parts.lever.add_child(fork)
	parts.make_meter(self)
	parts.make_lamp(self)
	parts.make_bag(self)
	hands=Arms.new()
	panel.add_child(hands)
	crew=Parts.pivot(self)
	timur=Actor.new()
	crew.add_child(timur)
	timur.make("timur")
	vera=Actor.new()
	add_child(vera)
	vera.make("vera")
	strip=Strip.new()
	add_child(strip)
	sparks=Traces.new()
	add_child(sparks)
	_lights()
	sample("lid",.0,true)

func _build_air() -> void:
	var space:=WorldEnvironment.new()
	air=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#152038").lerp(Color("#b2ccdb"),daylight)
	air.background_energy_multiplier=1.28
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#bdd8f1")
	air.ambient_light_energy=.256
	air.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	air.tonemap_exposure=1.035
	air.tonemap_white=4.
	air.adjustment_enabled=true
	air.adjustment_contrast=1.106
	air.adjustment_saturation=1.067
	air.fog_enabled=true
	air.fog_light_color=Color("#23334c").lerp(Color("#b4cada"),daylight)
	air.fog_density=.008
	air.fog_height=1.37
	air.fog_height_density=.0
	air.fog_light_energy=1.
	space.environment=air
	add_child(space)
	var outside:=Parts.pivot(self)
	var land:=G.new()
	land.box(Vector3(.0,-.077,.0),Vector3(70.,.151,92.),Color("#eaf5fb"))
	land.node(outside,null,false)
	var trees:=[]
	for s:float in [-1,1]:
		for i in 7:
			var p:=Vector3(s*(8.3+fposmod(i*2.9,6.41)),.0,5.*i-13.)
			trees.append(Transform3D(Basis(Vector3.UP,i*1.61)*(.86+.29*cos(i*2.84)),p))
	Grove.batch(outside,trees,0,124)
	var drifts:=G.new()
	for i in 12:
		var step:=float(i)
		for edge:float in [-1,1]:
			var p:=Vector3(edge*(8.61+2.47*sin(step*2.7)),-.495,step*2.986-17.67)
			drifts.ellipsoid(p,Vector3(3.55,1.08+.322*sin(step*1.41),4.21),Color("#eaf5fb"),16,9)
	drifts.node(outside,null,false)
	for child in outside.get_children():
		if child is VisualInstance3D:child.layers=1<<12
	var white:=DirectionalLight3D.new()
	add_child(white)
	white.rotation=Vector3(-.821,.433,.0)
	white.light_cull_mask=1<<12
	white.light_color=Color("#b2d8fa")
	white.light_energy=lerpf(.13,1.936,daylight)

func _source(point:Vector3,color:Color,power:float,span:float,fall:float) -> OmniLight3D:
	var glow:=OmniLight3D.new()
	glow.position=point
	glow.light_color=color
	glow.light_energy=power
	glow.light_specular=.54
	glow.omni_range=span
	glow.omni_attenuation=fall
	add_child(glow)
	return glow

func _beam(from:Vector3,target:Vector3,tint:Color,angle:float) -> SpotLight3D:
	var glow:=SpotLight3D.new()
	add_child(glow)
	glow.position=from
	glow.look_at(target,Vector3.UP)
	glow.light_color=tint
	glow.light_specular=.54
	glow.spot_angle=angle
	glow.spot_attenuation=1.71
	glow.spot_angle_attenuation=.771
	glow.spot_range=4.26
	glow.shadow_enabled=true
	glow.shadow_bias=.046
	glow.shadow_normal_bias=.838
	glow.shadow_blur=1.35
	glow.shadow_opacity=.82
	return glow

func _lights() -> void:
	var view:=get_viewport()
	if view is SubViewport:
		atlas_before=view.positional_shadow_atlas_size
		view.positional_shadow_atlas_size=2048
	cold=_beam(Vector3(.655,2.77,5.723),Vector3(1.158,2.258,6.812),Color("#98d0ff"),54.)
	bounce=_beam(Vector3(.52,2.738,4.234),Vector3(-.25,2.12,2.62),Color("#abd9ff"),58.)
	overhead=_beam(Vector3(-.228,3.012,3.18),Vector3(-.061,1.87,2.554),Color("#ffd093"),63.)
	step_fill=_source(Vector3(-.245,1.406,3.346),Color("#aedcff"),.556,1.97,1.882)
	rim=_source(Vector3(.744,1.941,7.719),Color("#ffce93"),.623,1.69,1.603)
	window=_source(Vector3(1.16,2.51,5.99),Color("#96cdfd"),1.25,4.92,1.32)
	source=_source(Vector3(.344,2.813,6.56),Color("#ffc586"),.48,2.83,1.27)
	work=_source(Vector3(-.847,2.041,2.81),Color("#ffc071"),.0,2.84,1.21)
	lamp=_source(Vector3(-.063,3.038,2.817),Color("#ffc57b"),.0,3.31,1.13)
	_source(Vector3(-1.026,2.471,3.365),Color("#83bdee"),.45,3.86,1.37)
	_source(Vector3(.956,2.564,1.312),Color("#80b7ef"),.458,4.1,1.22)
	_source(Vector3(-.688,2.585,5.157),Color("#eab47d"),.399,2.28,1.52)
	_source(Vector3(.041,2.37,4.1),Color("#b2c6e7"),.319,2.75,1.31)

func _exit_tree() -> void:
	var view:=get_viewport()
	if view is SubViewport and atlas_before>=0:view.positional_shadow_atlas_size=atlas_before

func _illumination(power:float,switched:float) -> void:
	bright=clampf(power,.0,1.)
	illuminance=power
	var settings:=Vector4(bright,switched,.0,.0)
	for obj in car._car_meshes:obj.set_instance_shader_parameter(&"machinery",settings)
	for i in car._fixtures.size():
		var fixture:OmniLight3D=car._fixtures[i]
		fixture.visible=bright>.01 and i!=4
		fixture.light_energy=.369*bright
	lamp.light_energy=power*.906
	step_fill.visible=current=="lamp" and shot_time<1.193
	rim.visible=current=="give" and shot_time>=1.15 and shot_time<2.1
	work.light_energy=bright*.861
	source.light_energy=.273+bright*.662
	window.light_energy=(.539-.136*bright)*lerpf(.32,1.,daylight)
	cold.visible=current in ["lid","pull","give"]
	bounce.visible=current in ["lamp","tape"]
	overhead.visible=bounce.visible and power>.001
	cold.light_energy=(2.65-.395*bright)*lerpf(.67,1.,daylight)
	bounce.light_energy=2.34-1.42*bright
	overhead.light_energy=.974*power
	parts.glass.emission_energy_multiplier=.012+power*2.76
	parts.glass.albedo_color=Color("#79a2b9").lerp(Color("#fff4d8"),bright)
	air.ambient_light_color=Color("#a1c9f1").lerp(Color("#ffe5cf"),bright*.64)
	air.ambient_light_energy=lerpf(.126,.199,daylight)+.022*bright

func _view(name_tag:String,base:Node3D,eye:Vector3,target:Vector3,fov:float,truck:=Vector3.ZERO,lead:=Vector3.ZERO,zoom:=.0) -> void:
	frame_name=name_tag
	if motion:
		eye+=truck
		target+=lead
		fov+=zoom
	lens.global_transform=Transform3D(Basis.IDENTITY,base.to_global(eye)).looking_at(base.to_global(target),base.global_basis.y)
	lens.fov=fov

static func _peak(t:float,begin:float,peak:float,end:float) -> float:
	return smoothstep(begin,peak,t)*(1.-smoothstep(peak,end,t))

static func _keys(t:float,keys:Array) -> float:
	for j in range(1,keys.size()):
		if t<=keys[j][0]:
			return lerpf(keys[j-1][1],keys[j][1],smoothstep(keys[j-1][0],keys[j][0],t))
	return keys[-1][1]

static func _track(t:float,keys:Array) -> Vector3:
	for j in range(1,keys.size()):
		if t<=keys[j][0]:
			return keys[j-1][1].lerp(keys[j][1],smoothstep(keys[j-1][0],keys[j][0],t))
	return keys[-1][1]

## Поставить план по имени и нормированному времени 0…1. При movement=false
## камера неподвижна на каждом ракурсе. Действия и монтаж остаются.
func sample(shot:String,u:float,movement:bool) -> void:
	if not lens or not DURATION.has(shot):return
	current=shot
	fraction=clampf(u,.0,1.)
	shot_time=fraction*DURATION[shot]
	var t:=shot_time
	motion=movement
	crew.transform=panel.transform if shot=="give" else Transform3D.IDENTITY
	timur.visible=shot in ["lamp","give"]
	parts.bag.visible=shot=="lamp"
	parts.seat.visible=shot=="tape"
	vera.visible=shot=="tape"
	strip.visible=vera.visible
	hands.visible=shot in ["lid","pull","give"]
	hands.enabled(0,hands.visible and shot!="give")
	hands.enabled(1,hands.visible)
	hands.thigh.visible=false
	sparks.visible=shot in ["lamp","give"]
	hands.toy.visible=true
	hands.toy.transform=Transform3D(Basis.IDENTITY,Parts.REST)
	parts.lid.rotation.x=-Parts.OPEN
	parts.stay.rotation.x=.0
	parts.lever.rotation.x=.851 if shot=="lid" else -.851
	parts.wheel.rotation.x=Parts.ROLL if shot in ["tape","give"] else .0
	parts.flag.rotation.z=-.49 if shot in ["tape","give"] else .515
	parts.cap.rotation=Vector3.ZERO
	var power:=1. if shot in ["meter","tape","give"] else .0
	var switched:=1. if shot in ["lamp","meter","tape","give"] else .0
	var damp:=.28
	match shot:
		"lid":_lid(t)
		"pull":
			_pull(t)
			switched=smoothstep(1.34,1.365,t)
		"lamp":power=_lamp(t)
		"meter":_meter(t)
		"tape":_tape(t)
		"give":
			_give(t)
			damp=lerpf(.28,.023,smoothstep(1.31,1.93,t))
	_illumination(power,switched)
	hands.light(bright,damp)

func _lid(t:float) -> void:
	var lift:=_keys(t,[[.0,.62],[.45,1.255],[.53,1.274],[.78,.169],[.891,.326],[1.113,.216],[1.31,.242],[1.995,1.576],[2.774,1.558],[2.91,Parts.OPEN],[2.968,1.471],[3.07,Parts.OPEN]])
	parts.lid.rotation.x=-lift
	parts.stay.rotation.x=1.38*(1.-smoothstep(1.556,1.946,t))
	var handle:Vector3=parts.lid.transform*Parts.HANDLE
	var slip:=smoothstep(.473,.651,t)*(1.-smoothstep(.957,1.256,t))
	var loose:=smoothstep(3.087,3.456,t)
	var slip_open:=smoothstep(.396,.488,t)*(1.-smoothstep(1.214,1.362,t))
	var way:=Vector3(-.292,.01,.838).lerp(Vector3(-.17,-.204,.825),smoothstep(2.5,2.96,t))
	var p:=hands.enter(0,handle,Vector3.RIGHT,Vector3(.0,-.0532,.96),way,maxf(slip,loose))
	hands.cross_handle(0,p,.17,.015,maxf(slip_open,smoothstep(3.008,3.121,t)))
	var glove:=_track(t,[[.0,Vector3(.087,-.137,.501)],[.39,Vector3(.09,-.133,.327)],[.687,Vector3(.077,-.232,.373)],[.78,Vector3(.073,-.26,.381)],[.973,Vector3(.174,-.196,.749)],[1.188,Vector3(.299,-.298,.757)],[1.61,Vector3(.476,-.63,.917)]])
	if t<1.612:
		hands.toy.visible=false
		hands.cross_handle(1,glove,.03,.023,.47-.37*_peak(t,.154,.418,.732)+.36*smoothstep(.82,1.15,t))
	else:
		var carry:=_track(t,[[1.612,Vector3(.481,-.773,.918)],[2.013,Vector3(.267,-.318,.779)],[2.373,Vector3(.21,-.076,.619)],[2.545,Vector3(.228,-.028,.511)],[2.64,Parts.REST]])
		var pitch:=_keys(t,[[1.612,-.236],[2.211,-.113],[2.642,.0]])
		var roll:=_keys(t,[[1.612,.431],[2.219,.118],[2.64,.0]])
		var attitude:=Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll)
		hands.grasp(carry,attitude,.0,.133)
		var let_go:=smoothstep(2.943,3.5,t)
		if let_go>.0:
			var away:=smoothstep(.168,.94,let_go)
			var pos:=hands.enter(1,carry,Vector3.UP,Vector3.RIGHT,Vector3(.496,-.148,.568),away)
			var turn:=smoothstep(.62,1.,let_go)
			pos=pos.lerp(Vector3(.171,-.196,.774),turn)
			var axis:=Vector3.UP.rotated(Vector3.BACK,turn*PI*.5)
			hands.hold(1,pos,axis,Vector3.RIGHT.lerp(Vector3.BACK,turn),Vector3(.42,-.33,1.04),.0164,smoothstep(.0,.215,let_go),.19)
	if t<.539:
		_view("Петля",panel,Vector3(.126,-.094,1.357),Vector3(-.011,-.043,.493),43.,
			Vector3(.038,.013,-.064)*smoothstep(.0,.54,t))
	elif t<1.272:
		var shock:=_peak(t,.767,.811,1.047)
		_view("Пальцы",panel,Vector3(.692,-.374,.673),Vector3(.055,-.211,.44),33.,
			Vector3(.0,.031,-.052)*smoothstep(.53,1.24,t),Vector3(.014,-.038,.029)*shock)
	else:
		var dolly:=smoothstep(1.272,3.5,t)
		_view("Упор",panel,Vector3(.099,-.129,1.57),Vector3(.032,.032,.466),43.,
			Vector3(.137,.015,-.069)*dolly,Vector3(.058,.024,.01)*dolly,-2.*dolly)

func _pull(t:float) -> void:
	var force:=_keys(t,[[.0,.0],[.213,.0],[.443,.132],[.707,.2],[1.011,.434],[1.201,.585],[1.36,1.023],[1.422,.98],[1.53,1.]])
	var strain:=_peak(t,.246,1.16,1.36)
	var angle:=lerpf(.851,-.851,force)+.0146*strain*sin(68.*t)
	parts.lever.rotation.x=angle
	var center:Vector3=parts.lever.transform*BOLT
	for i in 2:
		var sign_x:=float(2*i-1)
		var target:=center+Vector3.RIGHT*.063*sign_x
		var start:=Vector3(.171*sign_x,-.196,.774).lerp(Vector3(sign_x*.071,-.042,.537),smoothstep(.39,1.,t))
		var apart:=1.-smoothstep(.0,.171,t)+smoothstep(1.582,1.72,t)
		var point:=hands.enter(i,target,Vector3.LEFT*sign_x,Vector3(.0,-.077+strain*.14,.96),start,apart)
		var open:=1.-smoothstep(.161,.227,t)+smoothstep(1.501,1.586,t)
		hands.cross_handle(i,point,strain,.023,open)
	var rise:=smoothstep(.0,1.53,t)
	_view("Вилка",panel,Vector3(-.036,.049,1.033),Vector3(.012,-.021,.312),39.,
		Vector3(.035,-.054,-.082)*rise,Vector3(.0,.045,.0)*(force-.5),-1.42*rise)

func _lamp(t:float) -> float:
	var climb:=smoothstep(.268,1.017,t)
	var support:=_peak(t,.256,.531,.689)+.8*_peak(t,.873,1.065,1.288)
	parts.bag.scale.y=1.-.091*support-.064*climb
	var effective:=.254*parts.bag.scale.y
	var effort:=_peak(t,.177,.507,.942)
	var one:=_peak(t,1.596,1.82,2.095)
	var two:=_peak(t,2.752,3.04,3.39)
	var strike:=one+two
	var live:=smoothstep(1.28,1.57,t)*(1.-smoothstep(3.37,4.234,t))
	var speech:=smoothstep(3.58,3.74,t)*(1.-smoothstep(5.77,5.935,t))
	var grin:=_peak(t,3.713,4.63,5.674)
	var lean:=Vector3(-.182*effort+.027*live-.061*grin,-.182+.052*strike,.023-.024*live+.041*strike+.046*grin)
	timur.play(t,Vector3(.076,FLOOR,2.506),PI+.029,HIT,lean,speech,true)
	var left:=Vector3(-.097,.099+effective*smoothstep(.04,.39,t)+.087*_peak(t,.086,.36,.522),.424*(1.-smoothstep(.049,.502,t))-.017)
	var right:=Vector3(.104,.099+effective*smoothstep(.51,.912,t)+.087*_peak(t,.511,.921,1.07),.472*(1.-smoothstep(.42,1.05,t))+.024)
	timur.feet(.807+effective*climb+.098*smoothstep(.93,1.13,t)-.028*effort-.024*support,left,right)
	var boost:=smoothstep(.614,1.537,t)*(1.-smoothstep(3.37,4.32,t))
	var direction:=Vector3(-.18,.346,.937).lerp(Vector3(-.37,.924,.07),boost).normalized()
	var tip:=HIT+Vector3(.0,-.173,.085)*(1.-strike)
	var grip:=Vector3(-.158,1.965+effective*climb+.107*grin,2.971).lerp(tip-.213*direction,boost)
	grip.x-=.064*sin(t*5.)*(1.-boost)
	timur.reach(1,grip,Vector3(-.164,-1.,-.038).lerp(Vector3(-.728,-.222,.206),boost),-.25)
	timur.spanner(1,direction,Vector3.BACK)
	var ease:=smoothstep(3.39,4.71,t)
	timur.reach(0,Vector3(.469-.084*ease,1.919+effective*climb-.18*ease,2.827-.152*ease),Vector3(.234,-.498,-.171),.8)
	var shake:=.0
	for hit:float in [1.82,3.04]:
		var d:=t-hit
		if d>.0:shake+=.03*exp(-16.*d)*sin(d*73.)
	parts.cap.rotation.z=shake
	if t<1.193:
		_view("Мешок",self,Vector3(.293,1.312,3.673),Vector3(.052,1.184,2.526),38.,
			Vector3(-.133,.094,-.218)*climb,Vector3(.0,.099,.0)*climb)
	elif t<3.49:
		var drift:=smoothstep(1.19,3.494,t)
		_view("Два удара",self,Vector3(.643,2.573,3.717),Vector3(-.082,2.956,2.774),42.,
			Vector3(-.147,.031,-.018)*drift,Vector3(-.025,.022,.029)*strike,-1.*drift)
	else:
		var dolly:=smoothstep(3.49,6.2,t)
		_view("Механик",self,Vector3(-.331,2.673,3.795),Vector3(.031,2.783,2.565),30.,
			Vector3(.113,-.043,-.119)*dolly,Vector3(-.006,-.013,.013)*dolly)
	# После вспышки сначала уходит прищур, затем появляется улыбка.
	var guest:=to_local(lens.global_position) if t>=3.49 else Vector3(-.331,2.673,3.795)
	var face:=timur.sweep(HIT,guest,smoothstep(3.326,3.925,t))
	var glance:=timur.sweep(HIT,guest,smoothstep(3.238,3.657,t))
	var flinch:=Actor.blink_at(t,1.953)+Actor.blink_at(t,3.151)+Actor.blink_at(t,5.671)
	var relief:=Vector3(.063+.559*grin,.209*live+.587*strike,.871*grin+.078*speech)
	timur.focus(t,face,speech,glance,relief,Vector3(.022*grin,.0,-.045*grin),flinch)
	timur.speak("v30",t-3.615)
	var watt:=_keys(t,[[.0,.0],[1.818,.0],[1.849,1.28],[2.022,.134],[2.126,.71],[2.264,.0],[3.038,.0],[3.077,1.28],[3.247,1.]])
	sparks.shed(HIT,t-(1.82 if t<3.04 else 3.04),Vector3(-.042,.044,.171),clampf(watt,.0,1.),13 if t<3.04 else 8)
	return watt

func _meter(t:float) -> void:
	var click:=_keys(t,[[.0,.0],[.89,.0],[1.015,-.043],[1.216,1.038],[1.37,1.]])
	parts.wheel.rotation.x=Parts.ROLL*click
	parts.flag.rotation.z=lerpf(.515,-.49,smoothstep(.967,1.131,t))
	var push:=smoothstep(.0,1.96,t)
	_view("Счётчик",parts.meter,Vector3(.069,.082,.934),Vector3(.0,.026,.23),37.,
		Vector3(-.039,-.021,-.085)*push)

## Центр номера перемещается вместе с листом. Берём оттиск из
## dispatch.gd и учитываем ту же деформацию, что в paper.gdshader.
func _digits(second:bool,curl:float,fold:float)->Vector3:
	var seal:=Vector2(1119.,217.) if second else Vector2(405.,215.)
	seal+=Vector2(.0,90.).rotated(deg_to_rad(3. if second else -5.))
	var x:=seal.x/768.-1.
	var y:=seal.y/216.-1.
	var arch:=1.-x*x
	var crease:=exp(-17.*absf(x-.074))
	var z:=(.004+.018*curl)*arch+(.002+.009*fold)*crease
	z+=(.0045*fold+.0011)*sin(9.4*x+1.723*y)
	z+=.006*arch*sin(1.81*y+.12*x)+.016*curl*sin(4.05*x+.46*y)
	var low:=curl*.031*arch+.016*fold*pow(absf(x),9.)
	return Vector3(Strip.WIDTH*.5*x,-Strip.HIGH*.5*y-low,z)

func _tape(t:float) -> void:
	var lift:=smoothstep(3.127,4.264,t)
	var unfold:=smoothstep(.0,.659,t)
	var shake:=.0026*sin(5.41*t)
	strip.position=Vector3(-.105,1.546,3.124).lerp(Vector3(-.271,2.012,3.141),lift)
	strip.position.y+=shake
	strip.rotation=Vector3(-1.111+.967*lift,-.06-.178*lift,.072+.106*(1.-unfold)-.121*lift+.014*sin(3.86*t))
	var curl:=.552*(1.-unfold)+.731*_peak(t,3.129,3.687,4.256)+.039
	var fold:=1.-.849*unfold
	strip.bend(curl,fold,lift)
	var speech:=_peak(t,.679,1.319,2.374)+_peak(t,4.586,5.864,6.602)
	var lean:=Vector3(-.098*(1.-lift),-.091-.142*lift,.016*sin(t*2.7))
	vera.play(t,Vector3(-.156,FLOOR,2.763),PI+.142,strip.position,lean,speech,true)
	vera.feet(.516,Vector3(-.117,.102,-.442),Vector3(.171,.102,-.477))
	for j in 2:
		var side:=float(1-j*2)
		var adjust:=.052*(1.-unfold)
		var point:Vector3=strip.transform*Vector3((.258-adjust*.41)*side,-.035,-.054)
		vera.reach(j,point,Vector3(side*.82,-.77,.16),.36*side)
	if t<1.791:
		_view("На колене",self,Vector3(.029,2.112,3.422),Vector3(-.149,1.542,3.129),36.5,
			Vector3(.077,-.063,.1)*unfold)
	elif t<4.181:
		_view("Дежурная",self,Vector3(.182,1.788,3.949),Vector3(-.309,2.047,2.898),36.5,
			Vector3(-.144,.063,-.051)*lift,Vector3(.021,.017,.024)*lift)
	else:
		var close:=smoothstep(4.181,6.732,t)
		_view("Два оттиска",self,Vector3(-.401,2.111,3.672),Vector3(-.272,2.042,3.145),39.,
			Vector3(.04,-.012,-.029)*close,Vector3(.011,.0,.0)*(close-.5),-.479*close)

	# Два разных оттиска. Сначала читается левый, на вопрос Вера
	# вскидывает взгляд и возвращается уже к правому.
	var next:=smoothstep(2.566,3.157,t)
	var mark:=strip.transform*_digits(false,curl,fold).lerp(_digits(true,curl,fold),next)
	var guest:=to_local(lens.global_position) if t>=1.791 and t<4.181 else Vector3(.186,1.87,3.917)
	var glance:=smoothstep(2.228,2.583,t)*(1.-smoothstep(2.982,3.324,t))+smoothstep(5.908,6.362,t)
	var turn:=smoothstep(2.314,2.801,t)*(1.-smoothstep(3.027,3.429,t))+smoothstep(6.036,6.632,t)
	var frown:=.416*(1.-unfold)+.61*_peak(t,3.11,4.102,5.366)
	var feeling:=Vector3(-.067+.668*turn-.128*frown,.162+frown,-.082-.154*frown)
	var blink:=Actor.blink_at(t,2.337)+Actor.blink_at(t,5.969)
	# Она опускает глаза глубже, чем голову. Козырёк
	# остаётся над очками при чтении опущенной ленты.
	var chin:=.178*(1.-turn)*(1.-smoothstep(.334,.994,lift))
	vera.focus(t,vera.sweep(mark,guest,turn),speech,vera.sweep(mark,guest,glance),
		feeling,Vector3(chin,.0,.051*turn-.037*frown),blink)
	if t<4.:vera.speak("v22",t-.56)
	else:vera.speak("v23",t-4.61)

func _give(t:float) -> void:
	var grasp:=smoothstep(.03,.319,t)
	var lift:=smoothstep(.263,.536,t)
	parts.lid.rotation.x=-lerpf(Parts.OPEN,1.592,lift)
	var raise:=_track(t,[[.0,Parts.REST],[.472,Parts.REST],[.602,Parts.REST+Vector3.UP*.021],[.847,Vector3(.23,-.063,.768)],[1.161,Vector3(.428,-.197,1.097)],[1.373,Vector3(.349,-.277,1.286)],[1.69,Vector3(.344,-.443,1.212)],[1.904,Vector3(.349,-.277,1.286)],[2.126,Vector3(.426,-.169,1.149)],[2.319,Vector3(.109,-.169,1.001)],[2.762,Vector3(-.22,-.167,.879)],[3.051,Vector3(-.246,-.172,.846)],[3.839,Vector3(-.065,-.145,1.022)],[4.249,Vector3(.013,-.179,1.097)]])
	var tilt:=_keys(t,[[.0,.0],[.651,.0],[1.012,-.52],[1.34,-.729],[1.92,-.692],[2.312,-.149],[2.781,.023],[3.111,.128],[3.851,-.206],[4.25,-.145]])
	var rotate:=_keys(t,[[.0,.0],[.651,.0],[1.153,-.048],[1.79,.084],[2.166,.074],[2.705,-.095],[3.113,-.18],[3.874,-.061],[4.25,.079]])
	var attitude:=Basis(Vector3.RIGHT,tilt)*Basis(Vector3.BACK,rotate)
	var wipe:=smoothstep(.965,1.338,t)*(1.-smoothstep(1.947,2.361,t))
	var axis:=Vector3(-.085,-.906,-.407).normalized()
	var back:=Vector3.RIGHT.slide(axis).normalized()
	var rubbing:=Basis(axis.cross(back),axis,back)
	attitude=attitude.slerp(rubbing,wipe)
	hands.grasp(raise,attitude,.0,.123+1.04*wipe,wipe)
	hands.thigh.visible=t>=1.15 and t<2.1
	sparks.shed(panel.to_global(Vector3(.329,-.591,1.128)),t-1.482,panel.global_basis*Vector3(.155,-.189,-.017),.379,18)
	var retreat:=1.-smoothstep(.0,.23,t)
	if t<.294:
		var right:=hands.enter(1,raise,attitude.y,Vector3.RIGHT,raise+Vector3(.271,-.113,.167),retreat)
		hands.hold(1,right,attitude.y,Vector3.RIGHT,Vector3(.554,-.377,1.26),.0164,1.-smoothstep(.206,.294,t),.45)
	var support:Vector3=parts.lid.transform*Vector3(-.256,-.404,-.028)
	var take:=raise+attitude*Vector3.UP*.119
	var gesture:=smoothstep(2.144,2.735,t)
	var nudge:=smoothstep(3.008,3.889,t)
	var decline:=_peak(t,2.966,3.123,3.247)-.771*_peak(t,3.247,3.397,3.561)+.206*_peak(t,3.562,3.707,3.834)
	var reply:=smoothstep(1.43,1.526,t)*(1.-smoothstep(3.89,4.07,t))
	timur.play(t,Vector3(-.581,-1.374,.565),-2.214,take,Vector3(-.038-.067*nudge,-.055+.079*nudge,.017*decline),reply,true)
	timur.reach(0,Vector3(-.348,.026,.964).lerp(support,grasp),Vector3(-.21,-.51,.22),-.617)
	var release:=smoothstep(3.759,4.247,t)
	var contact:=Vector3(-.578,-.522,.961).lerp(take,gesture)
	contact=contact.lerp(Vector3(-.514,-.206,1.018),release)
	timur.reach(1,contact,Vector3(-.141,-.683,-.295).lerp(Vector3(-.107,-.521,.176),gesture),-.21-.442*release)
	timur.close_on(1,attitude.y,18,1.-smoothstep(2.472,2.788,t)+smoothstep(3.683,3.892,t),Vector3(-.893,-.19,-.245))
	if t<1.15:
		_view("Подхват",panel,Vector3(.058,.034,1.686),Vector3(-.142,.105,.543),48.5,
			Vector3(-.032,.024,-.042)*lift)
	elif t<2.1:
		_view("Штанина",panel,Vector3(.986,-.293,1.072),Vector3(.292,-.563,1.181),46.,
			Vector3(.047,-.045,.0)*smoothstep(1.15,2.08,t))
	else:
		_view("Возврат",panel,Vector3(-.059,.208,1.761),Vector3(-.361,.027,.641),44.,
			Vector3(-.047,.042,-.067)*gesture+Vector3(.098,-.042,.057)*nudge,
			Vector3(-.032,-.012,.0)*gesture+Vector3(.106,-.009,.034)*nudge)
	# Даже при отрицательном покачивании головы взгляд удерживает Илью.
	var guest:=crew.to_local(lens.global_position)
	var glance:=timur.sweep(take,guest,smoothstep(2.568,2.911,t))
	var turn:=timur.sweep(take,guest,smoothstep(2.739,3.126,t))
	var friendly:=smoothstep(2.836,3.579,t)
	var mood:=Vector3(.442*friendly,.31*(1.-friendly),.546*friendly)
	timur.focus(t,turn,reply,glance,mood,Vector3(.0,.138*decline,.039*nudge),Actor.blink_at(t,2.758))
	timur.speak("v31",t-1.43)
