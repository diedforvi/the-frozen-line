extends Node3D
## Поезд уходит к Заречью. Система отсчёта привязана к локомотиву.
## Путевые секции движутся вдоль +Z, подножия гор уходят вдаль медленнее.
## Управление только через install, configure и tick. Связи с партией нет.
const AIR=preload("res://world/atmosphere.gd")
const Ridges=preload("res://landmarks/ridges.gd")
const Grove=preload("res://landmarks/grove.gd")
const G=preload("res://world/geometry.gd")
const Road=preload("res://world/journey/road.gd")
const Outpost=preload("res://world/journey/outpost.gd")
const Spindrift=preload("res://world/journey/spindrift.gd")
const Car=preload("res://train/car.gd")
const L=preload("res://train/layout.gd")
const DAWN=preload("res://world/journey/dawn.gdshader")
const CONSIST:=[L.ENGINE,L.MAIL,L.PASSENGER,L.PASSENGER,L.DINER,L.LUGGAGE,L.PASSENGER,L.FREIGHT,L.WORKSHOP,L.PASSENGER,L.MAIL]
const SECONDS:=24.
const LENGTH:=480.
const SPEED:=LENGTH/SECONDS
const SECTION:=60.
const ZONE:=1
var air:=AIR.new()
var view:Camera3D
var motion:=true
var quality:=1
var snow:=true
var elapsed:=.0
var distance:=.0
var _size:=Vector2.ZERO
var _road:=Road.new()
var _post:=Outpost.new()
var _powder:=Spindrift.new()
var _hills:Array[Node3D]=[]
var _cars:Array[Car]=[]
var _tail:MultiMeshInstance3D

func install(camera:Camera3D,opts:Dictionary)->void:
	view=camera
	view.far=496.
	view.current=true
	air.name="Зимнее утро"
	add_child(air)
	_illuminate()
	_road.name="Северная магистраль"
	add_child(_road)
	_road.prepare()
	for key in 8:
		var section:=Node3D.new()
		section.name="Перегон %02d"%key
		section.position.z=key*SECTION
		add_child(section)
		_hills.append(section)
		Ridges.slopes(section,ZONE,true)
		if DisplayServer.get_name()!="headless":
			Grove.populate(section,key,ZONE,true)
		_road.section(section,key)
		_post.place(section,key)
	_train()
	_powder.name="Позёмка"
	add_child(_powder)
	_powder.prepare(_cars[0]._suspended)
	configure(opts)
	_advance()

func _train()->void:
	var train:=Node3D.new()
	train.name="Полярная стрела"
	add_child(train)
	for k in CONSIST.size():
		var car:=Car.new()
		car.name="%03d • %s"%[500-k,L.SIGNS[CONSIST[k]]]
		car.position.z=k*20.
		train.add_child(car)
		if k<3:
			car.setup_display(499-k,CONSIST[k],k==0)
		else:
			car.setup(499-k,CONSIST[k],{"powered":true},false)
		_cars.append(car)
	# На панорамных экранах видно полотно до самого горизонта.
	# После 210 м вся оставшаяся видимая часть поезда занимает один вызов.
	if DisplayServer.get_name()!="headless":
		var poses:=[]
		for k in range(CONSIST.size(),24):
			poses.append(Transform3D(Basis.IDENTITY,Vector3.BACK*(20.*k)))
		var saloon:Car=_cars[3]
		_tail=G.batch(train,saloon._coach.mesh,poses,false)
		_tail.material_override=saloon._enamel
		_tail.name="Вагоны у горизонта"

func configure(opts:Dictionary)->void:
	motion=opts.get("motion",true)
	snow=opts.get("snow",true)
	quality=clampi(opts.get("quality",1),0,2)
	# Штатные частицы остались бы почти неподвижны в системе координат камеры.
	air.settings(quality,false)
	air.particles.emitting=false
	air.particles.visible=false
	air.sun.directional_shadow_max_distance=47. if quality<2 else 71.
	_powder.configure(quality,snow)
	_powder.update_position(elapsed/SECONDS)
	_road.configure(quality)
	_post.configure(quality)

func tick(dt:float)->void:
	if not motion or dt<=.0:
		if view.get_viewport().get_visible_rect().size!=_size:
			_frame(elapsed/SECONDS)
			air.follow(view.position,.0,6.,0,true,-distance)
		return
	elapsed=fposmod(elapsed+dt,SECONDS)
	if SECONDS-elapsed<.00000001 or elapsed<.00000001:elapsed=.0
	_advance()

func _advance()->void:
	var phase:=elapsed/SECONDS
	distance=phase*LENGTH
	_frame(phase)
	air.follow(view.position,.0,6.,0,true,-distance)
	for k in _hills.size():
		var z:=fposmod(SECTION*k+distance+150.,LENGTH)-150.
		_hills[k].position.z=z
		_hills[k].visible=z>=-115. and z<=312.
	for car in _cars:
		car.set_loop_travel(phase,LENGTH,SECONDS,.76)
	if _tail:
		_tail.set_instance_shader_parameter(&"machinery",Vector4(1.,1.,_cars[0]._rolling_angle,.0))
	_road.update_position(distance)
	_powder.update_position(phase)

func _frame(phase:float)->void:
	# Высота и азимут меняются медленно. Центр лобовой части остаётся
	# правее заголовка как на узком, так и на широком экране.
	_size=view.get_viewport().get_visible_rect().size
	var aspect:=_size.x/maxf(1.,_size.y)
	var t:=phase*TAU
	var eye:=Vector3(5.37+1.52*sin(t),1.69-.345*sin(t+.48),-16.38+.645*sin(t-.11))
	eye+=Vector3(.048*sin(t*4.),.023*sin(t*5.),.068*cos(t*3.))
	var span:=40.7+1.1*cos(t-.64)+maxf(.0,1.44-aspect)*12.
	var focus:=Vector3(.0,2.117+.081*cos(t*2.),-9.61)
	var offset:=.235+.008*cos(t)
	var azimuth:=atan2(eye.x,focus.z-eye.z)-atan(2.*offset*tan(deg_to_rad(span*.5))*aspect)
	var tilt:=atan2(focus.y-eye.y,Vector2(eye.x,focus.z-eye.z).length())
	view.fov=span
	view.look_at_from_position(eye,eye+Vector3(-sin(azimuth),tan(tilt),cos(azimuth)),Vector3.UP)

func _illuminate()->void:
	air.mountains.scale.y=.804
	air.sky_mat.shader=DAWN
	air.env.sky.process_mode=Sky.PROCESS_MODE_QUALITY
	air.env.sky.radiance_size=Sky.RADIANCE_SIZE_128
	air.env.ambient_light_color=Color("88b9fc")
	air.env.ambient_light_energy=.454
	air.env.background_energy_multiplier=.56
	air.env.adjustment_saturation=1.081
	air.env.adjustment_contrast=1.079
	air.env.fog_density=.00579
	air.env.fog_light_color=Color("658ab2")
	air.env.fog_light_energy=.73
	air.env.fog_sky_affect=.027
	air.env.fog_sun_scatter=.046
	air.sun.look_at_from_position(Vector3(.439,.381,-.784),Vector3.ZERO,Vector3.UP)
	air.sun.light_color=Color("adcafd")
	air.sun.light_energy=.773
	air.sun.shadow_normal_bias=.87
	air.sun.shadow_bias=.046
	air.sun.directional_shadow_fade_start=.76
	# Низкий тёплый луч над кромкой перевала подхватывает латунь и эмаль.
	var rim:=DirectionalLight3D.new()
	add_child(rim)
	rim.name="Свет из-за гребня"
	rim.look_at_from_position(Vector3(.582,.187,-.863),Vector3.ZERO,Vector3.UP)
	rim.light_color=Color("ffb563")
	rim.light_cull_mask=Car.LAMP_LAYER
	rim.light_energy=.689
	rim.light_specular=.38
