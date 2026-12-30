extends Node3D
## Один управляемый объект на секцию. Активный узел отвечает только за
## движение механики, никаких таймеров или ссылок в общем мире не остаётся.

const G = preload("res://world/geometry.gd")
const Local = preload("res://landmarks/workshops.gd")
const Line = preload("res://landmarks/lineworks.gd")
const StationSignal = preload("res://landmarks/iney_signal.gd")
const BEAM = preload("res://landmarks/beam.gdshader")
const WARM := Color("ffc06a")
const ACQUA := Color("8bebff")
const ORIGINAL := ["semaphore","woodshed","gondola","","pithead","","vent","beacon"]
const OLD := ["dispatch_closed","old_mill","","","","weather_closed","","closed_lens"]

static var _models: Dictionary = {}
static var _mist: ArrayMesh
static var _halo: Dictionary = {}

var zone := -1
var active := false
var previous: Node3D
var display: Node3D
var moving: Node3D
var linked: Node3D
var time := 0.
var _opening := false
var signal_post: StationSignal

func setup(key: int, parent: Node3D) -> void:
	zone = key
	if zone==0 and parent.get_meta("iney",false):
		# Вокзал и мастерская стоят на своих фундаментах. В этой секции
		# район сам обновляет семафор вместе с остальными объектами.
		signal_post = StationSignal.new()
		signal_post.install(self)
		set_process(false)
		return
	if not ORIGINAL[zone].is_empty():
		previous = parent.get_node_or_null("Ориентиры/"+ORIGINAL[zone])
	# Основания остаются на месте во время ремонта, поэтому замена
	# не может создать новое препятствие под ногами игрока.
	if zone==0:
		_base(Local.POST+Vector3.UP*1.868,Vector3(4.106,3.792,4.672))
	elif zone==5:
		for s: int in [-1,1]:
			for t: int in [-1,1]:
				_base(Vector3(s*1.591,2.127,t*1.743),Vector3(.613,4.288,.632))
		_base(Vector3.UP*5.194,Vector3(4.153,2.287,4.517))

func _base(p: Vector3,size: Vector3) -> void:
	var foundation := G.collider(self,p,size)
	foundation.collision_mask = 0

func set_active(enabled: bool) -> void:
	if display!=null and enabled==active:
		return
	_opening = display!=null and enabled
	if signal_post:
		active = enabled
		time = 0.
		display = signal_post.shell
		moving = signal_post.arm
		linked = signal_post.link
		signal_post.set_level(1. if active and not _opening else 0.)
		return
	if display!=null:
		display.free()
	linked = null
	moving = null
	active = enabled
	time = 0.
	display = Node3D.new()
	display.name = "В работе" if enabled else "До ремонта"
	add_child(display)
	if is_instance_valid(previous):
		previous.visible = not enabled or zone==7
		if zone==7:
			for glass in previous.get_children():
				if glass is MeshInstance3D and glass.mesh is QuadMesh:
					glass.visible = enabled
	set_process(enabled)
	if not enabled:
		if not OLD[zone].is_empty():
			_piece(OLD[zone])
		return
	match zone:
		0: _dispatch()
		1: _mill()
		2: _cableway()
		3: _bridge()
		4: _pit()
		5: _weather()
		6: _vent()
		7: _lighthouse()
	_pose(0.)

func _piece(id: String,p := Vector3.ZERO) -> MeshInstance3D:
	if not _models.has(id):
		var builder = Local.new() if zone in [0,1,5] else Line.new()
		builder.call(id)
		_models[id] = builder.finish()
	var mesh := G.instance(display,_models[id],p)
	mesh.name = id
	return mesh

func _dispatch() -> void:
	_piece("dispatch")
	moving = _piece("semaphore_arm",Local.WING)
	G.caption(display,"ПОСТ  01",Local.POST+Vector3(-2.659,4.291,0.),.339,-PI*.5)
	var green := Color("56ff97")
	var p := Vector3(-.199,3.831,0.)
	_light(display,p+Vector3.LEFT*.412,green,1.35,3.2)
	for s: int in [-1,1]:
		_glow(display,p+Vector3.BACK*(s*.301),green,1.681)
	_light(display,Local.POST+Vector3(-2.713,2.873,.746),WARM,2.67,6.32)
	_steam(Local.POST+Vector3(.988,6.13,-1.135))

func _mill() -> void:
	_piece("mill")
	moving = _piece("flywheel",Local.DRIVE)
	linked = _piece("feed",Local.CARRIAGE)
	G.caption(display,"ЛЕСОПИЛКА",Vector3(-2.268,3.628,0.),.356,-PI*.5)
	_light(display,Vector3(-2.94,2.184,-1.3),WARM,2.1,5.25)
	_steam(Vector3(.975,7.049,-1.23))

func _cableway() -> void:
	_piece("cableway")
	moving = _piece("coach")
	linked = _piece("carrier")
	_light(moving,Vector3(0,-3.49,0),WARM,1.52,5.04)
	_glow(moving,Vector3(1.18,-3.228,.132),WARM,1.589)
	_glow(moving,Vector3(-1.18,-3.228,.132),WARM,1.589)

func _bridge() -> void:
	_piece("bridge_lights")
	moving = _piece("basket",Line.TROLLEY)
	_light(moving,Vector3.DOWN*2.33,ACQUA,4.8,11.76)
	for s: int in [-1,1]:
		_light(display,Vector3(11.02*s,7.771,0.),WARM,3.9,10.2)
		for j in range(-2,3):
			var p := Vector3(11.93*s,7.911,6.34*j)
			_glow(display,p,WARM if j%2==0 else ACQUA,2.81)

func _pit() -> void:
	_piece("mine")
	moving = _piece("cage")
	linked = _piece("pulley",Line.HOIST)
	G.caption(display,"ПОДЪЁМ",Vector3(-1.918,10.697,0.),.413,-PI*.5)
	_light(moving,Vector3(-1.03,1.26,.0),ACQUA,1.89,4.46)
	_light(display,Vector3(-2.97,2.366,2.899),WARM,2.48,6.6)

func _weather() -> void:
	_piece("weather")
	moving = _piece("dish",Local.RADAR)
	linked = _piece("anemometer",Local.GAUGE)
	_light(display,Vector3(-2.148,5.877,-.731),WARM,2.42,6.3)
	_glow(display,Vector3(1.747,10.249,1.943),Color("ff693b"),1.31)

func _vent() -> void:
	_piece("ventilation")
	moving = _piece("impeller",Line.FAN)
	_light(display,Vector3(-2.305,.437,0.),ACQUA,3.93,8.7)
	_glow(display,Vector3(-.99,.0,.0),WARM,1.466)

func _lighthouse() -> void:
	_piece("lighthouse")
	moving = _piece("optics",Line.LAMP)
	_light(display,Line.LAMP,WARM,5.4,8.9)
	if _mist==null:
		var shell := G.new()
		for s: int in [-1,1]:
			shell.tube(Vector3(0.,-.162,1.56*s),Vector3(0.,-11.373,61.*s),.467,6.23,Color.WHITE,36,false)
		var material := ShaderMaterial.new()
		material.shader = BEAM
		_mist = shell.finish(material)
	G.instance(moving,_mist,Vector3.ZERO,false)
	for s: int in [-1,1]:
		var projection := SpotLight3D.new()
		projection.position = Vector3.BACK*s*1.563
		projection.rotation = Vector3(-.204,PI if s>0 else 0.,0.)
		projection.light_color = Color("ffe4a3")
		projection.light_energy = 11.6
		projection.spot_angle = 7.1
		projection.spot_range = 63.8
		projection.spot_attenuation = .71
		projection.distance_fade_enabled = true
		projection.distance_fade_begin = 86.
		projection.distance_fade_length = 18.
		moving.add_child(projection)

func _light(parent: Node3D,p: Vector3,tone: Color,power: float,radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = p
	light.light_color = tone
	light.light_energy = power
	light.omni_range = radius
	light.omni_attenuation = 1.23
	light.distance_fade_enabled = true
	light.distance_fade_begin = 46.
	light.distance_fade_length = 14.
	parent.add_child(light)

func _glow(parent: Node3D,p: Vector3,tint: Color,width: float) -> void:
	if not _halo.has(tint):
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.,.24,.56,1.])
		grad.colors = PackedColorArray([Color(tint,.81),Color(tint,.344),Color(tint,.088),Color(tint,0.)])
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(.5,.5)
		tex.fill_to = Vector2(1.,.5)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.albedo_texture = tex
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		quad.material = mat
		_halo[tint] = quad
	var node := G.instance(parent,_halo[tint],p,false)
	node.scale = Vector3.ONE*width
	node.visibility_range_end = 122.
	node.visibility_range_end_margin = 8.

func _steam(p: Vector3) -> void:
	var steam := GPUParticles3D.new()
	steam.position = p
	steam.amount = 13
	steam.lifetime = 4.43
	steam.preprocess = 2.
	steam.visibility_aabb = AABB(Vector3(-2.,-1.,-2.),Vector3(10.,12.,6.))
	var mist := ParticleProcessMaterial.new()
	mist.gravity = Vector3(.289,.187,.041)
	mist.direction = Vector3.UP
	mist.spread = 9.
	mist.initial_velocity_min = 1.05
	mist.initial_velocity_max = 1.412
	mist.scale_min = .38
	mist.scale_max = 1.17
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1.,.971,.9,.42),Color(.728,.827,.94,.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = grad
	mist.color_ramp = ramp
	steam.process_material = mist
	var speck := SphereMesh.new()
	speck.radial_segments = 7
	speck.rings = 4
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	speck.material = mat
	steam.draw_pass_1 = speck
	display.add_child(steam)

func _process(delta: float) -> void:
	if signal_post:
		if _opening:
			time += delta
			var fraction := smoothstep(.157,StationSignal.TRAVEL,time)
			signal_post.set_level(fraction)
			_opening = fraction<1.
		return
	time += delta
	_pose(time)

static func cable_height(x: float) -> float:
	# Обе пары опорных роликов следуют отрезкам провисающего троса.
	var pitch := 2.*22.36/21.
	var a := -22.36+floorf((x+22.36)/pitch)*pitch
	var b := a+pitch
	return 16.23+.0049*lerpf(a*a,b*b,(x-a)/pitch)

func _pose(t: float) -> void:
	# Фаза задаётся временем. Подвеска, привод и груз остаются связанными
	# при любых паузах и частоте кадров.
	match zone:
		0:
			moving.rotation.z = lerpf(-.287,-.913,smoothstep(.03,1.24,t)) if _opening else -.913
		1:
			moving.rotation.x = -1.72*t
			linked.position.z = Local.CARRIAGE.z+.392*sin(.86*t)
		2:
			var x := Line.JOURNEY*sin(.176*t+.32)
			var left := cable_height(x-.432)
			var right := cable_height(x+.432)
			linked.position = Vector3(x,(left+right)*.5+.154,0.)
			linked.rotation.z = atan2(right-left,.864)
			moving.position = linked.position
			moving.rotation.z = -.043*sin(.176*t+.32)
		3:
			moving.position.x = 8.676*sin(.238*t+1.092)
		4:
			var lift := 2.667*(1.-cos(.713*t+1.113))
			moving.position.y = 3.11+lift
			linked.rotation.x = lift/1.161
		5:
			moving.rotation.y = .876*sin(.654*t+.47)
			linked.rotation.y = -2.812*t
		6:
			moving.rotation.x = -1.166*t
		7:
			moving.rotation.y = .278*t+.86
