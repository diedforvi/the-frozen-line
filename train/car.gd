extends Node3D
## Один вагон. Источник состояния — словарь партии, в узлах живут только сетки,
## коллизии и переходные анимации. Дальняя копия не создаёт физическое тело.

const L = preload("res://train/layout.gd")
const Ramp = preload("res://train/ramp.gd")
const LAMP_LAYER := 1 << 14
const COAT = preload("res://train/paint.gdshader")
const GLASS = preload("res://train/window.gdshader")
const RIME = preload("res://train/rime.res")

const TEMPLATES = preload("res://train/templates.gd")
static var _paints := {}
static var _boxes := {}
static var _glass: ShaderMaterial
static var _shine: QuadMesh
static var _haloes:Array[QuadMesh]=[]

var car_id: int
var kind: int
var details: bool
var state: Dictionary

var _powered:=false
var _switched:=false
var _breaker_lever:MeshInstance3D
var _motor:MeshInstance3D
var _switch_motion:Tween
var _rpm:=.0
var _rolling_angle:=.0
var _suspended:Node3D
var _headlights:Node3D
var starter:MeshInstance3D
var _car_meshes:Array[MeshInstance3D]=[]
var _fixtures:Array[OmniLight3D]=[]
var _coach:MeshInstance3D
var _enamel: ShaderMaterial
var _door: Node3D
var _step: Node3D
var _ramp: StaticBody3D
var _ramp_owner: int
var _ramp_blocked := false
var _restoring_ramp := false
var _step_move: Tween
var _waiting_for_ice: WeakRef
var _ramp_ice: WeakRef
var _hit_index := -1
var _obstacle := Vector3.ZERO
var _leaves: Array[Node3D] = []
var _latch: StaticBody3D
var _loot: StaticBody3D
var _bonus: StaticBody3D
var _open := false
var _secret := false
var _door_move: Tween
var _panel_move: Tween

func setup(index: int, type: int, saved: Dictionary, detail: bool):
	set_process(false)
	car_id = index
	kind = type
	state = saved
	details = detail
	_enamel = _color(type, index)
	_coach = _instance(self, ("coach" if detail else "far") + str(type))
	if not detail:
		_service(true)
		return
	var cabin := _instance(self, "cabin%d" % type)
	cabin.visibility_range_end = 36.0
	cabin.visibility_range_end_margin = 3.0
	_small_details()
	var body := _body("")
	for part: MeshInstance3D in [_coach, cabin]:
		var bounds: PackedVector3Array = part.mesh.get_meta("bounds")
		for i in range(0, bounds.size(), 2):
			_box(body, bounds[i], bounds[i + 1])
	add_child(body)
	_plate()
	_illumination()
	if kind==L.ENGINE: _projectors()
	_build_door()
	_build_secret()
	_build_service(true)
	_loot = _pickup(kind, "loot", L.PICKS[kind])
	_bonus = _pickup(8, "bonus", L.bonus(kind))
	if L.direction(kind) > 0.0:
		_bonus.rotation.y = PI
	if type == L.ENGINE:
		var button := _body("ignition")
		button.position = L.IGNITION
		_box(button, Vector3.ZERO, Vector3(0.351, 0.347, 0.198))
		add_child(button)
		_starter(button)
	_sync(true)

func _starter(button:StaticBody3D):
	var geometry=preload("res://world/geometry.gd")
	var base=geometry.new()
	var brass:=Color("#daa866")
	var iron:=Color("#262328")
	var bright:=Color("#ffdb91")
	base.tube(Vector3.BACK*.049,Vector3.BACK*.059,.076,.073,iron,32)
	base.tube(Vector3.BACK*.059,Vector3.BACK*.065,.067,.067,brass,28)
	base.tube(Vector3.BACK*.065,Vector3.BACK*.066,.048,.048,iron,26)
	for k in range(-4,5):
		var rad:=float(k)*.26
		base.box(Vector3(sin(rad)*.091,cos(rad)*.091,.055),Vector3(.007,.012,.008),bright,Basis(Vector3.FORWARD,rad))
	var part=base.node(button)
	part.layers|=LAMP_LAYER
	part.visibility_range_end=9.
	var key=geometry.new()
	key.tube(Vector3.ZERO,Vector3.BACK*.019,.035,.031,brass,20)
	key.box(Vector3.BACK*.024,Vector3(.038,.125,.032),iron)
	key.box(Vector3.BACK*.041,Vector3(.023,.096,.006),Color("#785936"))
	key.box(Vector3(0.,.042,.046),Vector3(.009,.025,.004),bright)
	for s in [-1,1]:
		key.tube(Vector3(0.,s*.063,.024),Vector3(0.,s*.071,.024),.023,.022,brass,12)
	starter=key.node(button)
	starter.layers|=LAMP_LAYER
	starter.position.z=.068
	starter.rotation.z=.935
	starter.visibility_range_end=9.

func refresh():
	if _door:
		_sync(false)
	else:
		_service(false)

func ramp_blocked() -> bool:
	return details and _open and _ramp_blocked

func get_ramp_obstacle() -> Vector3:
	if not ramp_blocked() or _ramp_ice == null or _waiting_for_ice != null:
		return Vector3.ZERO
	if _obstacle == Vector3.ZERO:
		_obstacle = Ramp.obstacle(_ramp_ice.get_ref(), global_position, _hit_index)
	return _obstacle

func update_ramp(ice):
	if not details or not _open:
		return
	# Объём льда меняется сразу, а большая замена видимой сетки и коллизии
	# может завершиться позже. Дожидаемся публикации обеих частей.
	if is_instance_valid(ice) and ice.is_rebuilding():
		_waiting_for_ice = weakref(ice)
		set_process(true)
		return
	_waiting_for_ice = null
	set_process(false)
	_hit_index = Ramp.first_hit(ice, global_position)
	var blocked := _hit_index >= 0
	if blocked != _ramp_blocked:
		if blocked:
			_stow()
		else:
			_extend()
	_ramp_ice = weakref(ice) if blocked else null
	_obstacle = Vector3.ZERO
	_restoring_ramp = false

func _process(_dt: float):
	if _waiting_for_ice == null:
		set_process(false)
		return
	var ice = _waiting_for_ice.get_ref()
	if not is_instance_valid(ice):
		set_process(false)
		_waiting_for_ice = null
	elif not ice.is_rebuilding():
		update_ramp(ice)

func handle_pos() -> Vector3:
	return to_global(L.HANDLE + Vector3.BACK * (L.LEAF if _open else 0.0))

func loot_pos() -> Vector3:
	return to_global(L.PICKS[kind])

func secret_pos() -> Vector3:
	return to_global(L.latch(kind))

func bonus_pos() -> Vector3:
	return to_global(L.bonus(kind))

func ignition_pos() -> Vector3:
	return to_global(L.IGNITION)

func _sync(initial: bool):
	_service(initial)
	var open := bool(state.get("open", false))
	var secret := bool(state.get("secret", false))
	if initial or open != _open:
		_open = open
		_slide(initial)
	if initial or secret != _secret:
		_secret = secret
		_reveal(initial)
	_active(_loot, not state.get("loot", false))
	_active(_bonus, secret and not state.get("bonus", false))

func _build_door():
	_door = Node3D.new()
	_door.name = "Створка"
	_door.position = L.DOOR
	add_child(_door)
	_instance(_door, "leaf")
	var barrier := _body("")
	_box(barrier, Vector3.ZERO, Vector3(0.084, 2.427, 1.545))
	_door.add_child(barrier)
	var handle := _body("door")
	for a: float in [-1, 1]:
		_box(handle, Vector3(0.078 * a, -0.24, 0.0), Vector3(0.082, 0.383, 0.661))
	_door.add_child(handle)
	_step = _instance(self, "stairs")
	_step.name = "Ступени"
	_step.position = Vector3(Ramp.HOME, 0, Ramp.Z)
	# Пол игрока идёт по скату без отдельных порогов лестницы.
	var rise := Ramp.RISE
	var run := Ramp.RUN
	var slope := Basis(Vector3.BACK, -atan2(rise, run))
	var middle := Vector3(Ramp.THRESHOLD + run * 0.5, rise * 0.5, Ramp.Z)
	_ramp = _body("")
	_ramp.name = "Уклон"
	_ramp_owner = _box(_ramp, middle - slope.y * Ramp.DEPTH * 0.5,
		Vector3(Vector2(run, rise).length(), Ramp.DEPTH, Ramp.WIDTH), slope)
	_stow()
	add_child(_ramp)

func _build_secret():
	var panel := Node3D.new()
	panel.position.z = L.PANEL * L.direction(kind)
	if L.direction(kind) > 0:
		panel.rotation.y = PI
	add_child(panel)
	for i in 2:
		var door := Node3D.new()
		panel.add_child(door)
		_instance(door, "left" if i == 0 else "right")
		var barrier := _body("")
		_box(barrier, Vector3(-0.351 if i == 0 else 0.351, 2.122, 0), Vector3(0.702, 2.437, 0.149))
		door.add_child(barrier)
		_leaves.append(door)
	_latch = _body("secret")
	_box(_latch, Vector3(-0.26, 1.95, 0.128), Vector3(0.36, 0.363, 0.126))
	_leaves[0].add_child(_latch)

func _pickup(id: int, action: String, p: Vector3) -> StaticBody3D:
	var b := _body(action)
	b.position = p
	var pickup := _instance(b, "loot%d" % id)
	var aabb := pickup.mesh.get_aabb().grow(0.029)
	_box(b, aabb.get_center(), aabb.size)
	if not _shine:
		_shine = QuadMesh.new()
		_shine.size = Vector2(0.162, 0.217)
		var sheen := ShaderMaterial.new()
		sheen.shader = preload("res://train/glint.gdshader")
		_shine.material = sheen
	var fleck := MeshInstance3D.new()
	fleck.mesh = _shine
	fleck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fleck.position = Vector3(0, aabb.end.y + 0.012, 0)
	fleck.visibility_range_end = 10.0
	b.add_child(fleck)
	add_child(b)
	return b

func _slide(initial: bool):
	if _door_move and _door_move.is_valid():
		_door_move.kill()
	var z := L.DOOR.z + (L.LEAF if _open else 0.0)
	# Открытие двери само по себе не даёт разрешения на движение ступеней.
	_restoring_ramp = initial and _open
	if not initial:
		_stow()
	if initial:
		_door.position.z = z
		return
	_door_move = create_tween()
	_door_move.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_door_move.tween_property(_door, "position:z", z, 0.61)

func _stow():
	_waiting_for_ice = null
	_ramp_ice = null
	_obstacle = Vector3.ZERO
	set_process(false)
	if _step_move and _step_move.is_valid():
		_step_move.kill()
	_step_move = null
	_ramp_blocked = true
	_step.hide()
	_step.position.x = Ramp.HOME
	_active(_ramp, false)
	_ramp.shape_owner_set_disabled(_ramp_owner, true)

func _extend():
	_ramp_blocked = false
	_step.show()
	if _restoring_ramp:
		_arrive()
		return
	_step_move = create_tween()
	_step_move.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_step_move.tween_property(_step, "position:x", Ramp.END, 0.40)
	_step_move.tween_callback(_arrive)

func _arrive():
	_step.position.x = Ramp.END
	_ramp.shape_owner_set_disabled(_ramp_owner, false)
	_active(_ramp, true)

## На время рейса двигаем только модель створки и лестницы. Физический
## трап отключён до восстановления сохранённой двери и повторной проверки.
func on_departure(seconds:float):
	if starter:starter.rotation.z=lerpf(.935,-.935,smoothstep(.0,.25,seconds))
	if not _door or not _open:return
	if seconds==.0:
		if _door_move and _door_move.is_valid():_door_move.kill()
		_stow()
	_step.position.x=lerpf(Ramp.END,Ramp.HOME,smoothstep(.03,.54,seconds))
	_step.visible=seconds<.54
	_door.position.z=L.DOOR.z+L.LEAF*(1.-smoothstep(.31,1.08,seconds))

func after_arrival(ice):
	if starter:starter.rotation.z=.935
	set_travel(.0,.0)
	if _door and _open:
		_stow()
		_slide(true)
		update_ramp(ice)

func _reveal(initial: bool):
	_active(_latch, not _secret)
	if _panel_move and _panel_move.is_valid():
		_panel_move.kill()
	if not initial:
		_panel_move = create_tween().set_parallel(true)
		_panel_move.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	for i in 2:
		var x := (-0.697 if i == 0 else 0.697) if _secret else 0.0
		var z := -0.162 if _secret else 0.0
		if initial:
			_leaves[i].position = Vector3(x, 0, z)
		else:
			_panel_move.tween_property(_leaves[i], "position:z", z, 0.14).set_delay(0.0 if _secret else 0.59)
			_panel_move.tween_property(_leaves[i], "position:x", x, 0.62).set_delay(0.12 if _secret else 0.0)

func _illumination():
	# Тёплые локальные источники ограничены слоем вагонов и затухают вдали.
	for j in 7:
		var z := -8.332 + j * 2.784
		if kind == L.TANK and z < 4.5:
			continue
		var light := OmniLight3D.new()
		light.position = Vector3(0, 3.08, z)
		light.light_cull_mask = LAMP_LAYER
		light.light_color = Color("ffc27a")
		light.light_energy = 1.47
		light.light_specular = 0.53
		light.omni_range = 3.33
		light.omni_attenuation = 1.36
		light.distance_fade_enabled = true
		light.distance_fade_begin = 9.0
		light.distance_fade_length = 5.0
		_fixtures.append(light)
		_mount(light)
	# Рассеянный свет над входом. Один мягкий источник без теней на снегу.
	var step_light:=OmniLight3D.new()
	step_light.position=Vector3(2.044,1.486,5.791)
	step_light.light_color=Color("ffb760")
	step_light.light_energy=.748
	step_light.light_specular=.19
	step_light.omni_range=3.176
	step_light.omni_attenuation=1.289
	step_light.distance_fade_enabled=true
	step_light.distance_fade_begin=12.
	step_light.distance_fade_length=8.
	step_light.light_cull_mask=1
	_fixtures.append(step_light)
	_mount(step_light)

func _mount(node:Node3D):
	if _suspended: _suspended.add_child(node)
	else: add_child(node)

func _projectors():
	_headlights=Node3D.new()
	_headlights.name="Буферные фонари и прожектор"
	_mount(_headlights)
	if _haloes.is_empty():
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://train/headlight.gdshader")
		for size:float in [1.73,1.12]:
			var glow:=QuadMesh.new()
			glow.size=Vector2.ONE*size
			glow.material=mat
			_haloes.append(glow)
	for i in 3:
		var p:Vector3=L.HEADLIGHTS[i]
		var glow:=MeshInstance3D.new()
		glow.mesh=_haloes[0 if i==0 else 1]
		glow.position=p+Vector3.FORWARD*.091
		glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.visibility_range_end=66.
		_headlights.add_child(glow)
		var lamp:=SpotLight3D.new()
		lamp.position=p+Vector3.FORWARD*.101
		lamp.rotation_degrees=Vector3(-15. if i==0 else -22.,-signf(p.x)*4.5,0.)
		lamp.light_color=Color("ffdaa0" if i==0 else "ffbc6c")
		lamp.light_energy=8.2 if i==0 else 3.12
		lamp.light_specular=.54
		lamp.spot_range=28. if i==0 else 14.
		lamp.spot_angle=19.5 if i==0 else 29.
		lamp.spot_attenuation=1.38
		lamp.spot_angle_attenuation=1.61
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=30.
		lamp.distance_fade_length=22.
		_headlights.add_child(lamp)
	# Часть отражённого снегом света попадает на буферы и номерной знак.
	var bounce:=OmniLight3D.new()
	bounce.position=Vector3(.0,1.29,-10.761)
	bounce.light_color=Color("ffcb8c")
	bounce.light_energy=.77
	bounce.light_specular=.47
	bounce.light_cull_mask=LAMP_LAYER
	bounce.omni_range=3.55
	bounce.distance_fade_enabled=true
	bounce.distance_fade_begin=18.
	bounce.distance_fade_length=12.
	_headlights.add_child(bounce)

func _plate():
	var n := Label3D.new()
	n.text = "%03d" % (car_id + 1)
	n.pixel_size = 0.00287
	n.font_size = 64
	n.outline_size = 0
	n.modulate = Color("fff3d3")
	n.double_sided = false
	n.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	n.rotation.y = PI * 0.5
	n.position = Vector3(1.603, 2.527, 4.472)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mount(n)

func _small_details():
	var id:="story%d"%kind
	if not TEMPLATES.MESHES.has(id):return
	var props:=_instance(self,id)
	props.visibility_range_end=14.75
	props.visibility_range_end_margin=1.5
	props.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _instance(parent: Node3D, id: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = TEMPLATES.MESHES[id]
	if details:
		node.layers |= LAMP_LAYER
	node.set_surface_override_material(0, _enamel)
	if node.mesh.get_surface_count() > 1:
		if not _glass:
			_glass = ShaderMaterial.new()
			_glass.shader = GLASS
			_glass.set_shader_parameter(&"hoarfrost",RIME)
			_glass.render_priority = -3
		node.set_surface_override_material(1, _glass)
	if not details:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_car_meshes.append(node)
	if parent==self: _mount(node)
	else: parent.add_child(node)
	return node

func _color(type: int, index: int) -> ShaderMaterial:
	var alt := index > 0 and ((index * 73 + type * 17) % 31) < 11
	var key := type + (8 if alt else 0)
	if _paints.has(key):
		return _paints[key]
	var colors: Array = (L.ALTERNATES if alt else L.COLORS)[type]
	var mat := ShaderMaterial.new()
	mat.shader = COAT
	for i in 3:
		mat.set_shader_parameter(["enamel", "apron", "stripe"][i], Color.hex((colors[i] << 8) | 255))
	mat.set_shader_parameter("patina", float(key) * 0.387)
	_paints[key] = mat
	return mat

func _body(action: String) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	if not action.is_empty():
		b.set_meta("action", action)
		b.set_meta("car_id", car_id)
	return b

static func _active(b: StaticBody3D, on: bool):
	b.visible = on
	b.collision_layer = 1 if on else 0

static func _box(body: StaticBody3D, at: Vector3, size: Vector3, basis := Basis.IDENTITY) -> int:
	# Одинаковые формы и сетки переиспользуются всеми экземплярами.
	if not _boxes.has(size):
		var shape := BoxShape3D.new()
		shape.size = size
		_boxes[size] = shape
	var owner_id := body.create_shape_owner(body)
	body.shape_owner_set_transform(owner_id, Transform3D(basis, at))
	body.shape_owner_add_shape(owner_id, _boxes[size])
	return owner_id

func breaker_pos() -> Vector3:
	return to_global(L.BREAKER)

func _build_service(interactive: bool):
	var board:Node3D
	if interactive:
		var action := _body("breaker")
		_box(action, Vector3(.0,.028,.163), Vector3(.357,.629,.329))
		board = action
	else:
		board = Node3D.new()
	board.name = "Главный выключатель"
	board.position = L.BOARD
	board.rotation.y = -PI*.5
	_mount(board)
	var enclosure := _instance(board, "breaker")
	enclosure.visibility_range_end = 16.0
	_breaker_lever = _instance(board, "switch_lever")
	_breaker_lever.position = Vector3(0.,-.056,.206)
	_breaker_lever.visibility_range_end = 16.0
	var frame := Node3D.new()
	frame.name = L.MACHINE_NAMES[kind]
	frame.position = L.MACHINES[kind]
	frame.basis = L.machine_axes(kind)
	_mount(frame)
	var guard := _instance(frame,"fan_basket" if kind == L.MAIL else "machine%d"%kind)
	guard.visibility_range_end = 15.
	_motor = _instance(frame,"fan_rotor" if kind == L.MAIL else "rotor%d"%kind)
	_motor.visibility_range_end = 15.
	_motor.extra_cull_margin = .3
	_rpm = L.MACHINE_SPEEDS[kind]

func _service(initial: bool):
	var power:=bool(state.get("powered",false))
	var switched:=bool(state.get("switched",false))
	if not initial and power==_powered and switched==_switched:
		return
	_powered=power
	_switched=switched
	var settings:=Vector4(float(power), float(switched), _rolling_angle, .0)
	for node in _car_meshes:
		var value:=settings
		if node==_motor:
			value.w=_rpm
		if node!=_coach:
			value.z=.0
		node.set_instance_shader_parameter(&"machinery",value)
	for light in _fixtures:
		light.visible=power
	if _headlights: _headlights.visible=power
	if not _breaker_lever:
		return
	var angle:=-.851 if switched else .851
	if initial:
		_breaker_lever.rotation.x=angle
	elif not is_equal_approx(_breaker_lever.rotation.x,angle):
		if _switch_motion and _switch_motion.is_valid():
			_switch_motion.kill()
		_switch_motion=create_tween()
		_switch_motion.tween_property(_breaker_lever,"rotation:x",angle,.216).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func _hertz(rate:float,period:float)->float:
	# В замкнутом проезде выбираем целое число оборотов на круг.
	return rate if period<=0. else roundf(rate*period/TAU)*TAU/period

static func _rail_joints(at:float,period:=.0)->float:
	# Затухающие толчки от двух осей тележки плюс плавная неровность полотна.
	var gap:=16.3 if period<=.0 else period/maxf(1.,roundf(period/16.))
	var a:=fposmod(at+1.041,gap)
	var b:=fposmod(at-1.041,gap)
	return .0085*sin(at*_hertz(.757,period))+.004*sin(at*_hertz(1.728,period))+.011*(
			sin(a*3.94)*exp(-a*.87)+sin(b*3.94)*exp(-b*.87))

## Накопленное расстояние в метрах. Положительное направление вдоль −Z.
## Подвеска включена только у витрины, физика игрового состава неподвижна.
func set_travel(metres: float,sway:=1.):
	_move(metres,sway,.0,.0)

## У витринного поезда один счётчик времени для колёс, рессор, дворников и привода.
## Фаза в оборотах. При остановке заставки все детали замирают одновременно.
func set_loop_travel(phase:float,length:=480.,duration:=24.,sway:=1.):
	if length<=.0 or duration<=.0:return
	_move(fposmod(phase,1.)*length,sway,length,duration)

func _move(metres:float,sway:float,period:float,duration:float):
	_rolling_angle=fposmod(-metres*_hertz(1./L.WHEEL_RADIUS,period),TAU)
	if _coach:
		var state_vector:=Vector4(float(_powered),float(_switched),_rolling_angle,0.)
		_coach.set_instance_shader_parameter(&"machinery",state_vector)
	if _suspended:
		var scale_factor:=clampf(sway,.0,1.6)*(1. if period>.0 else smoothstep(.0,.63,absf(metres)))
		var distance:=metres+car_id*20.
		# В демонстрационной секции номера вагонов идут с конца. Толчок от
		# стыка наступает по координате колеса относительно видимого звена.
		if period>.0:distance=fposmod(metres-position.z,period)
		var front:=_rail_joints(distance+L.BOGIE_AXIS,period)*scale_factor
		var rear:=_rail_joints(distance-L.BOGIE_AXIS,period)*scale_factor
		var raise:=(front+rear)*.5
		var pitch:=atan2(front-rear,L.BOGIE_AXIS*2.)
		var roll:=(.0047*sin(distance*_hertz(.83,period))+.0017*sin(distance*_hertz(1.49,period)))*scale_factor
		var wiper:=.0
		if kind==L.ENGINE and _powered:
			wiper=.351*(1.-cos(metres*_hertz(TAU/27.,period)))
		_suspended.transform=Transform3D(Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll),Vector3.UP*raise)
		_coach.set_instance_shader_parameter(&"suspension",Vector4(pitch,raise,roll,wiper))
		if _motor:
			var spin:=_hertz(_rpm,duration)*metres*duration/period if period>.0 else .0
			_motor.set_instance_shader_parameter(&"machinery",Vector4(float(_powered),float(_switched),spin,_rpm))
			_motor.set_instance_shader_parameter(&"suspension",Vector4(.0,.0,.0,float(period>.0)))

## Витринная модель для главного меню. Нет игровой коллизии и узлов действий.
func setup_display(index: int, type: int, inside := false):
	set_process(false)
	car_id=index
	kind=type
	state={"powered": true,"switched": true}
	details=true
	_suspended=Node3D.new()
	_suspended.name="Кузов на рессорах"
	add_child(_suspended)
	_enamel=_color(type,index)
	_coach=_instance(self,"coach%d" % type)
	var door:=_instance(self,"leaf")
	door.position=L.DOOR
	_plate()
	if type==L.ENGINE: _projectors()
	if inside:
		var cabin:=_instance(self,"cabin%d" % type)
		cabin.visibility_range_end=36.
		_small_details()
		var panel := Node3D.new()
		panel.position.z = L.PANEL * L.direction(kind)
		if L.direction(kind)>0:
			panel.rotation.y=PI
		_mount(panel)
		_instance(panel,"left")
		_instance(panel,"right")
		_build_service(false)
		_illumination()
	_service(true)
