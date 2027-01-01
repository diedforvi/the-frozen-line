extends Node3D
## Тот же аппарат на капоте. Время определяется положением ручки,
## включая снег, положение рук, протёртый след и свет в составе.
## Сцена живёт только в отдельном мире проектора.
const Camp=preload("res://story/crossing/camp.gd")
const Film=preload("res://story/crossing/film.gd")
const Man=preload("res://story/crossing/witness.gd")
const P=preload("res://story/crossing/press.gd")
const SKY=preload("res://story/crossing/sky.gdshader")
const X=P.X
const Y=P.Y
const Z=P.Z
const EYE=Vector3(-.035,1.129,-.248)
const REEL:=[.0,1.81,3.54,4.52,5.51,6.45,7.23,8.17,9.5]
const SECONDS=9.5
var place:=Camp.new()
var film:=Film.new()
var actor:=Man.new()
var face:=preload("res://story/reels/portrait.gd").new()
var legs:Array[Node3D]=[]
var snow:Array[MeshInstance3D]=[]
var crumbs:Array[MeshInstance3D]=[]
var window_light:OmniLight3D
var windows:Array[MeshInstance3D]=[]
var glow:Array[MeshInstance3D]=[]
var backdrop:=Node3D.new()
var view:Camera3D
var control:Node3D
var scarf:MeshInstance3D
var last_frame:=-1.

func prepare(lens:Camera3D)->void:
	view=lens
	view.current=true
	view.fov=31.5
	view.near=.057
	view.far=96.
	view.look_at_from_position(EYE,Vector3(.68,1.607,-4.18),Y)
	var env:=Environment.new()
	var world:=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky:=ShaderMaterial.new()
	sky.shader=SKY
	sky.set_shader_parameter("luna",Vector3(.238,.088,-.966))
	sky.set_shader_parameter("radius",.043)
	env.sky.sky_material=sky
	env.sky.process_mode=Sky.PROCESS_MODE_QUALITY
	env.sky.radiance_size=Sky.RADIANCE_SIZE_128
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.background_energy_multiplier=.845
	env.ambient_light_color=Color("92abc8")
	env.ambient_light_energy=.344
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=4.
	env.tonemap_exposure=.997
	env.adjustment_enabled=true
	env.adjustment_contrast=1.02
	env.adjustment_saturation=.85
	env.fog_enabled=true
	env.fog_light_color=Color("7896b3")
	env.fog_light_energy=.34
	env.fog_sky_affect=.0
	env.fog_density=.039
	var key:=DirectionalLight3D.new()
	add_child(key)
	key.look_at_from_position(Vector3(.24,.451,-.8),Vector3.ZERO)
	key.light_color=Color("b8d2ee")
	key.light_energy=.72
	key.shadow_enabled=true
	key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	key.shadow_normal_bias=.391
	key.shadow_bias=.015
	key.directional_shadow_max_distance=7.
	add_child(film)
	film.prepare()
	film.wide_snow.visible=false
	film.stock.set_shader_parameter("focus",4.08)
	film.stock.set_shader_parameter("aperture",1.68)
	film.stock.set_shader_parameter("finder",.0)
	add_child(place)
	place.prepare()
	control=P.group(self,"У таблички",Camp.SIGN*Vector3(1.,.0,1.))
	control.rotation.y=place.marker.rotation.y
	control.add_child(actor)
	actor.prepare()
	actor.pad.visible=false
	actor.right.visible=false
	actor.palm.visible=true
	_hat()
	_wardrobe()
	_powder()
	_layer()
	var fill:=Camp.light(control,Vector3(-.99,1.57,2.38),Color("ffbb78"),1.42,3.64)
	fill.light_specular=.41
	var rim:=Camp.light(control,Vector3(-2.39,2.27,-.32),Color("9fcaff"),1.72,2.6)
	rim.light_specular=.31
	window_light=Camp.light(control,Vector3(-.83,2.14,-1.92),Color("ffb454"),.0,5.35)
	_show(.0)

func _hat()->void:
	# Фигура на заднем плане во вступлении снята в профиль. Теперь
	# переход на лицевую сторону требует видимых глаз и движения рта.
	for node in actor.head.get_children():node.visible=false
	actor.head.add_child(face)
	face.rotation.y=PI
	face.scale=Vector3(1.09,1.08,1.12)
	face.position=Vector3(.0,-.116,-.014)
	face.sculpt(false)
	var m:=P.new()
	m.ellipsoid(Y*.092,Vector3(.126,.106,.129),Man.HAT,P.LEATHER,P.B,26,14)
	m.ellipsoid(Vector3(.0,.103,-.081),Vector3(.121,.063,.071),Man.FUR,P.FELT)
	m.ellipsoid(Vector3(.0,.04,.092),Vector3(.114,.129,.072),Man.FUR,P.FELT)
	for s:float in [-1.,1.]:
		m.ellipsoid(Vector3(.102*s,.016,.018),Vector3(.038,.107,.079),Man.HAT,P.LEATHER,Basis(X,-.147))
		m.ellipsoid(Vector3(.095*s,.003,.0),Vector3(.041,.107,.073),Man.FUR,P.FELT)
		m.pipe([Vector3(.108*s,-.067,-.037),Vector3(.096*s,-.082,-.049),Vector3(.063*s,-.111,-.061)],.005,0x2d2926,P.LEATHER)
		m.ellipsoid(Vector3(.022*s,-.066,-.113),Vector3(.026,.008,.009),Man.HAIR,P.FELT,Basis(Z,-s*.134))
	var rng:=RandomNumberGenerator.new()
	rng.seed=341
	for i in 124:
		var az:=rng.randf_range(.0,TAU)
		var dy:=rng.randf_range(-.71,.66)
		var d:=Vector3(cos(az)*cos(dy),sin(dy),sin(az)*cos(dy))
		var p:=Vector3(.0,.103,-.081)+d*Vector3(.121,.063,.071)
		m.rod(p-d*.002,p+d*rng.randf_range(.001,.006),.0014,Man.HAIR if i%4==0 else Man.FUR,P.FELT,5)
	m.place(actor.head,"Старый мех")

func _wardrobe()->void:
	for s:float in [-1.,1.]:
		var m:=P.new()
		m.ellipsoid(Y*.427,Vector3(.119,.493,.122),0x212932,P.WOOL)
		m.cylinder(Y*.259,Y,.115,.415,0x211d1e,P.LEATHER,16,.108)
		m.cylinder(Y*.45,Y,.121,.043,0x4c3a31,P.LEATHER)
		m.ellipsoid(Vector3(.0,.08,-.053),Vector3(.114,.089,.192),0x201e1e,P.LEATHER)
		m.ellipsoid(Vector3(.0,.028,-.053),Vector3(.117,.033,.195),P.BLACK)
		legs.append(m.place(actor,"Сапог"))
	var fabric:=P.new()
	fabric.box(Vector3(.0,-.139,.034),Vector3(.109,.277,.021),0x9d4432,P.KNIT,.008,Basis(X,-.23))
	for i in 12:
		var x:=float(i)*.009-.05
		fabric.rod(Vector3(x,-.269,.063),Vector3(x,-.315-.008*cos(4.1*i),.082),.003,0xa45638,P.KNIT,5)
	scarf=fabric.place(actor.body,"Шарф")
	scarf.position=Vector3(.069,.09,.19)

func _powder()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=190914
	for j in 17:
		var m:=P.new()
		var dx:float=-.58+float(j)*.067
		var length:=clampi(int(6.5+2.6*cos(j*.6)+1.2*sin(4.32*j)),2,11)
		for row in length:
			var size:=rng.randf_range(.018,.047)
			var py:float=.163-row*.034+.026*cos(dx*9.)+rng.randf_range(-.023,.023)
			m.ellipsoid(Vector3(rng.randf_range(-.035,.035),py,.009*(length-row)),Vector3(.035+size,size,.032),P.COLD,P.POWDER,P.B,9,6)
		snow.append(m.place(place.marker,"Иней на буквах"))
		snow[j].position=Vector3(dx,.022,.053)
		var flakes:=P.new()
		for f in 11:
			flakes.ellipsoid(Vector3(rng.randf_range(-.079,.077),rng.randf_range(-.126,.04),rng.randf_range(-.03,.024)),Vector3(.012,.009,.009)*rng.randf_range(.42,1.37),P.COLD,P.POWDER,P.B,6,4)
		crumbs.append(flakes.place(place.marker,"Крошка",false))

func _layer()->void:
	# За переездом появляется только освещённая полоса поезда.
	add_child(backdrop)
	backdrop.position=Vector3(-.1,.0,-8.92)
	var m:=P.new()
	m.box(Vector3(.0,2.26,.0),Vector3(27.,3.2,2.95),0x193739,P.LACQUER,.14)
	m.box(Vector3(.0,3.88,.0),Vector3(27.,.31,2.94),P.COLD,P.POWDER,.14)
	m.box(Vector3(.0,1.34,1.499),Vector3(26.77,.091,.058),P.RIM,P.STEEL,.012)
	m.box(Vector3(.0,3.36,1.499),Vector3(26.77,.044,.058),P.RIM,P.STEEL,.012)
	m.box(Vector3(.0,1.83,1.5),Vector3(26.77,.102,.049),0xc48142,P.BRASS,.008)
	for j in range(13):
		var x:=float(j-7)*1.41
		var point:=Vector3(x,2.49,1.518)
		m.box(point+X*.689,Vector3(.053,2.7,.105),0x212733,P.STEEL,.008)
		m.box(point,Vector3(1.11,1.19,.114),0x132428,P.STEEL,.036)
		m.box(point+Z*.048,Vector3(1.,1.08,.087),0x233541,P.GLASS,.029)
		m.box(point+Z*.13,Vector3(.039,1.128,.054),P.BLACK,P.STEEL)
		m.box(point+Z*.13+Y*.29,Vector3(1.07,.062,.047),P.BLACK,P.STEEL)
		var panes:=P.new()
		panes.box(point+Z*.102,Vector3(1.,1.068,.022),0xdb9955 if j%3!=1 else 0xa65722,P.BULB,.024)
		for s:float in [-1.,1.]:
			panes.box(point+Vector3(.427*s,.0,.145),Vector3(.135,1.054,.05),0x753e1c,P.BULB,.024)
		windows.append(panes.place(backdrop,"Свет",false))
		glow.append(Camp.halo(backdrop,point+Z*.181,2.49,Color("ffb35d"),.31))
	for j in 17:
		var px:float=1.288*float(j-8)
		m.box(Vector3(px,.56,.45),Vector3(1.15,.571,1.97),P.BLACK,P.STEEL,.068)
		if j%4<2:m.cylinder(Vector3(px,.428,1.11),Z,.481,.224,0x22252c,P.STEEL,18)
	m.place(backdrop,"Мелькнувшие окна")

func frame(pos:float,sign_only:bool=false)->void:
	var sec:float=REEL[0]
	if not sign_only:
		var lo:=clampi(floori(pos),0,7)
		sec=lerpf(REEL[lo],REEL[lo+1],clampf(pos-lo,.0,1.))
	_show(sec)

func _show(sec:float)->void:
	var t:=clampf(sec,0.,SECONDS)
	if is_equal_approx(t,last_frame):return
	last_frame=t
	film.ground.set_shader_parameter("t",8.3+t)
	var lit:=smoothstep(4.9,5.36,t)
	backdrop.visible=t>=4.96
	backdrop.position.x= -.1+.164*maxf(.0,t-4.9)
	for j in windows.size():
		var on:bool=t>=4.96+.114*(13-j)
		windows[j].visible=on
		glow[j].visible=on
	window_light.light_energy=lit*(3.92+.19*cos(t*5.7))
	for j in snow.size():
		var age:=t-1.42-.042*j
		snow[j].visible=age<.073
		snow[j].scale=Vector3.ONE*(1.-.997*smoothstep(.0,.073,age))
		crumbs[j].visible=age>.0 and age<.64
		if crumbs[j].visible:
			crumbs[j].position=snow[j].position+Vector3(.39*age,.29*age-4.92*age*age,.114+.417*age)
			crumbs[j].rotation=Vector3(age*8.,float(j),age*1.7)
	_pose(t)

func _pose(t:float)->void:
	var enter:=smoothstep(.0,1.42,t)
	var leave:=smoothstep(6.78,8.48,t)
	var lean:=smoothstep(.91,1.42,t)*(1.-smoothstep(2.07,2.52,t))
	var wipe:=clampf((t-1.42)/.674,.0,1.)
	var watch:=smoothstep(2.06,3.35,t)
	var across:=smoothstep(5.23,5.97,t)*(1.-smoothstep(6.18,6.87,t))
	var run_to_car:=smoothstep(6.49,7.56,t)
	var stride:=t*7.7+maxf(.0,t-6.64)*3.2
	var walk:=.77*(1.-smoothstep(.61,1.43,t))+(.43+wipe*.12)*sin(watch*PI)+leave
	var dx:=lerpf(-2.95,-.443,enter)+wipe*.466-1.188*watch-2.527*leave
	var dz:=lerpf(1.47,.582,enter)-.169*lean+.187*watch+2.557*leave
	var twist:= -.94-.17*(1.-enter)-2.08*watch-.48*across-1.10*run_to_car
	var lean_run:= -.19*run_to_car
	var neck:=Vector3(dx,1.491+.032*lean+.006*sin(2.6*t)-.058*walk*absf(sin(stride)),dz)
	actor.body.position=neck
	actor.body.basis=Basis(Y,twist)*Basis(X,lean_run-.033-.105*lean)*Basis(Z,.028*walk*cos(stride))
	actor.head.position=actor.body.transform*Vector3(.0,.181,-.053)
	actor.head.basis=Basis(Y,twist-.19*enter*(1.-watch)-.83*across-.064*sin(t*3.)+.253*watch)*Basis(X,-.026+.386*lean-.087*watch+.231*across+.033*sin(6.1*t))*Basis(Z,.04+.024*cos(3.42*t))
	face.act(t,Vector2(.33*cos(t*3.)+.52*across,-.32+lean),.87*smoothstep(2.81,3.32,t)*(1.-smoothstep(5.58,5.83,t)),.192+.47*across)
	scarf.rotation=Vector3(-.2*walk,.28*cos(3.76*t),.26*cos(t*4.29)+.5*walk)
	for j in 2:
		var s:=2.*j-1.
		var step:=sin(stride)*walk*s
		legs[j].position=Vector3(dx,.085*maxf(.0,step),dz)+Basis(Y,twist)*Vector3(.14*s,.0,.204*step)
		legs[j].basis=Basis(Y,twist-.115*s)*Basis(X,-.23*step)
	var hold:=smoothstep(1.01,1.398,t)*(1.-smoothstep(2.098,2.679,t))
	var high:=smoothstep(3.13,3.69,t)*(1.-smoothstep(4.66,5.08,t))
	var swing:=.27*sin(stride)*walk
	# Слева остаётся рукавица. У стекла рука разворачивается
	# ладонью к надписи. Крошка снимается под пальцами, слева направо.
	var idle:=actor.body.transform*Vector3(-.332+.058*watch,-.585+.136*walk,-.121+swing-.046*watch)
	idle=idle.lerp(actor.body.transform*Vector3(-.409,.049,-.369),high)
	var reach:=Vector3(-.675+1.093*wipe,1.769+.028*sin(PI*wipe),.141)
	var glove:=Basis(Y,twist)*Basis(Z,-PI*.52)*Basis(X,-.43)
	glove=glove.slerp(Basis(Z,1.27+.113*sin(t*9.))*Basis(X,-1.27),high)
	var clean:=Basis(Z,1.01+.165*wipe)*Basis(X,PI*.5)
	actor.left.basis=glove.slerp(clean,hold)
	actor.left.position=idle.lerp(reach,hold)
	actor.left.pose(.342-.266*hold-.233*high)
	_arm(0,actor.left.position,actor.left.basis.x)
	var rest:=actor.body.transform*Vector3(.302-.102*watch,-.529+.173*walk+.231*watch,-.124-swing-.134*watch)
	var direction:Vector3=actor.body.basis*Vector3(.075-.39*watch,-.872,-.25+.41*watch-swing)
	actor.palm.position=rest
	actor.palm.basis=Basis.looking_at(direction,actor.body.basis.z)
	_arm(1,rest,-actor.palm.basis.z)

func _arm(k:int,wrist:Vector3,forward:Vector3)->void:
	var s:=2.*k-1.
	var shoulder:Vector3=actor.body.transform*Vector3(.222*s,-.014,.0)
	var end:=wrist-forward*.027
	var reach:=end-shoulder
	var pole:=actor.body.basis*Vector3(.37*s,-1.34,.68)-.271*forward
	var plane:Vector3=(pole-pole.project(reach)).normalized()
	var elbow:=shoulder.lerp(end,.51)+plane*sqrt(maxf(.003,.358*.358-.25*reach.length_squared()))
	var points:=[shoulder,elbow,end]
	var pieces:=[actor.upper[k],actor.lower[k]]
	for i in 2:
		var a:Vector3=points[i]
		var b:Vector3=points[i+1]
		var axis:=(b-a).normalized()
		var up:=Y if absf(axis.y)<.98 else Z
		pieces[i].transform=Transform3D(Basis.looking_at(axis,up).scaled_local(Vector3(1.,1.,a.distance_to(b)/.34)),a)

