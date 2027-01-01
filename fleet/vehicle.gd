extends Node3D
## Визуальная модель. Цели, положение игрока, физическую коллизию на стоянке
## и начисление ресурсов задаёт единый контроллер транспорта.
const F = preload("res://fleet/layout.gd")
const Templates = preload("res://fleet/templates.gd")
const Drive = preload("res://fleet/running_gear.gd")
const Arm = preload("res://fleet/arm.gd")
const Conductor = preload("res://fleet/conductor.gd")
const Pusher = preload("res://fleet/pusher.gd")
const Spray = preload("res://fleet/spray.gd")
const Coat = preload("res://train/paint.gdshader")
const Glass = preload("res://fleet/windshield.gdshader")
const Outfit = preload("res://hands/outfit.gd")
const Finish = preload("res://hands/finish.gdshader")
const Glove = preload("res://hands/baked/glove.res")
const Sleeve = preload("res://hands/baked/sleeve.res")
const Steam = preload("res://works/steam.gdshader")

static var _paints := {}
static var _glass: ShaderMaterial
static var _smoke: ArrayMesh
var kind := 0
var _root: Node3D
var _gear: Drive
var _arm: Arm
var _body: MeshInstance3D
var _cargo: MeshInstance3D
var _indicator: MeshInstance3D
var _needle: MeshInstance3D
var _pressure: MeshInstance3D
var _rotating: MeshInstance3D
var _steam: MeshInstance3D
var _steam_mat: ShaderMaterial
var _meter: Label3D
var _driver: Node3D
var _palms: Array[MeshInstance3D] = []
var _cuffs: Array[MeshInstance3D] = []
var _effort := 0.0
var _light: SpotLight3D
var _clothes: ShaderMaterial
var _paint: ShaderMaterial
var _elapsed := 0.0
var _engaged := 0.0
var _fill := -1.0
var _speed := -1
var _manual_driver := false
var _occupied := false
var _day := 1.0
var _bounce := 0.0
var _aim := Vector3.ZERO
var _impact := Vector3.ZERO
var _mass := 0.0
var _spray:Spray
var _pusher:Pusher
var guide:Conductor
var _dial_end := 180.

func eye() -> Vector3:
	return F.EYE[kind]

func size_box() -> Vector3:
	return F.BODY_SIZE[kind]

func setup(id: int):
	if is_instance_valid(_pusher):
		_pusher.free()
		_pusher=null
	if is_instance_valid(_root):
		_root.free()
		_gear = null
		_arm = null
		guide = null
		_dial_end = 180.
		_spray=null
		_steam = null
		_rotating = null
		_indicator = null
		_needle = null
		_pressure = null
		_meter = null
		_driver = null
		_light = null
		_fill = -1
		_speed = -1
		_engaged = 0
		_aim=Vector3.ZERO
		_impact=Vector3.ZERO
		_mass=.0
		_bounce = 0
		_manual_driver = false
		_occupied = false
	kind = clampi(id, 0, 5)
	_root = Node3D.new()
	add_child(_root)
	_paint = _livery()
	_body = _part("hull%d" % kind)
	_cargo = _part("pile")
	_cargo.position = F.ORIGIN_BIN[kind]
	_cargo.visibility_range_end = 81.0
	if kind != F.SLED:
		_gear = Drive.new()
		_root.add_child(_gear)
		_gear.setup(kind, _paint)
		_meter_panel()
	if kind >= F.LYNX:
		_arm = Arm.new()
		_root.add_child(_arm)
		_arm.setup(kind, _paint)
		_spray=Spray.new()
		_root.add_child(_spray)
		_rotating = _part("beacon")
		_rotating.position = eye() + Vector3(-0.364, 0.654, 0.519)
	if kind == F.BOREAL:
		_plume()
	tick(0, 0, false, 0.0)

func set_driver(active: bool, daylight := 1.0):
	_manual_driver = true
	_driver_state(active, daylight)

func sync_pilot(dt:float,mask:int,number:int,speed:float,aim:Vector3,edge:float):
	if mask == 0 and not guide: return
	if not guide:
		guide = Conductor.new()
		_root.add_child(guide)
		guide.setup(kind,_paint)
	_dial_end = 270. if mask & Conductor.CRUISE else 180.
	guide.tick(dt,mask,number,speed,aim,edge)

func portal(span:Vector2):
	if _arm: _arm.portal(span)

## Отдельная выдвижная тяга для рукояти на путевой раме.
func push_plate(point:Vector3,reach:float)->void:
	if kind<F.BOREAL:return
	if not _pusher:
		_pusher=Pusher.new()
		add_child(_pusher)
	_pusher.touch(point,reach)

## Упреждающее наведение на текущий кадр. При отсутствии луча стрела убирается.
func aim_at(point:Vector3):
	if _arm and point.is_finite() and point.length_squared()<15.*15.:
		_aim=point

## Только для обработанной выемки. Модель не меняет ни поле, ни награду.
func cut_at(point:Vector3,amount:float):
	if _arm and amount>.00001 and point.is_finite():
		_impact=point
		_mass=amount

func tick(dt: float, speed: float, working: bool, load_ratio: float, target := Vector3.ZERO):
	if not _manual_driver and is_inside_tree():
		var camera := get_viewport().get_camera_3d()
		if camera:
			_driver_state(camera.global_position.distance_squared_to(to_global(eye())) < 0.25, 1.0)
	var pushing:bool=is_instance_valid(_pusher) and _pusher._seen
	if _pusher:_pusher.tick(dt,_occupied)
	var ratio := clampf(load_ratio, 0.0, 1.0)
	if ratio != _fill:
		_fill = ratio
		_cargo.visible = ratio > 0.00001
		var size: Vector3 = F.BIN[kind]
		_cargo.scale = size * Vector3(1, maxf(0.004, pow(ratio, 0.74) * 1.17), 1)
		if _indicator:
			_indicator.visible = ratio > 0.001
			_indicator.scale.x = 0.135 * maxf(0.001, ratio)
	var active := absf(speed) > 0.025 or working or _occupied
	if working or not _aim.is_zero_approx() or _mass>.0:
		_engaged = 2.0
	if _arm and (_engaged > 0 or working):
		if _mass>.0:
			_arm.mark(_impact)
			var impact:=to_global(_impact)
			var direction:=Vector3.RIGHT*signf(global_position.x)
			# У портала центр выемки на крыше, струя мелкой крошки выходит
			# также из вертикальной гребёнки перед боковым окном водителя.
			var gantry := _arm._portal.x>.0 and absf(impact.x)<.12
			if gantry:
				impact.x = direction.x*_arm._portal.x
				impact.y = clampf(_arm._portal.y*.52,1.8,4.)
			_spray.trigger(impact,direction,_mass,kind==F.VORTEX or gantry,.019+.09*(1.-_arm._spread))
			_mass=.0
		_arm.tick(dt, working, target,_aim,speed,pushing)
		_aim=Vector3.ZERO
		_spray.tick(dt)
		_engaged = maxf(0.0, _engaged - dt)
	if _gear and absf(speed) > 0.001:
		_gear.tick(speed * dt)
	if _needle:
		_needle.rotation.z = lerpf(PI * 0.73, -PI * 0.73, minf(1.0, absf(speed) * 3.6 / _dial_end))
		var kmh := roundi(absf(speed) * 3.6)
		if kmh != _speed:
			_speed = kmh
			_meter.text = "%03d" % kmh
	if active or _engaged > 0 or (_steam and ratio > 0.001):
		_elapsed += dt
	var motion := clampf(absf(speed) / 17.0, 0.0, 1.0)
	_bounce = move_toward(_bounce, motion if kind == F.SLED else maxf(motion, 0.18 if active else 0.0), 4.0 * dt)
	var wave := sin(_elapsed * 10.77) * 0.005 + sin(_elapsed * 23.1) * 0.002 + sin(_elapsed * 51.08) * 0.0014
	_root.position.y = wave * _bounce
	_root.rotation.z = _bounce * (0.0027 * sin(_elapsed * 5.639))
	if _occupied:
		_drive_hands(dt, speed, working)
	if _rotating:
		_rotating.visible = active or _engaged > 0.01
		_rotating.rotation.y = _elapsed * 7.61
	if _steam:
		var heat := clampf(ratio * 0.59 + _engaged * 0.18 + (0.046 if _occupied else 0.), 0, 1)
		_pressure.rotation.z = lerpf(PI * 0.667, -PI * 0.667, heat)
		_steam.visible = active or _engaged > 0.01 or ratio > 0.001
		if _steam.visible:
			_steam_mat.set_shader_parameter("elapsed", _elapsed)
			_steam_mat.set_shader_parameter("intensity", clampf(0.21 + ratio * 0.62 + _engaged * 0.24, 0.0, 1.0))

func _livery() -> ShaderMaterial:
	if _paints.has(kind):
		return _paints[kind]
	var shader := ShaderMaterial.new()
	shader.shader = Coat
	var colors: Array = F.COLORS[kind]
	for i in 3:
		shader.set_shader_parameter(["enamel", "apron", "stripe"][i], Color.hex((colors[i] << 8) | 255))
	shader.set_shader_parameter("patina", 0.283 * kind)
	_paints[kind] = shader
	return shader

func _part(id: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = Templates.MESHES[id]
	part.set_surface_override_material(0, _paint)
	if part.mesh.get_surface_count() > 1:
		if not _glass:
			_glass = ShaderMaterial.new()
			_glass.shader = Glass
			_glass.render_priority = 1
		part.set_surface_override_material(1, _glass)
	part.visibility_range_end = 151.0
	part.visibility_range_end_margin = 4.0
	_root.add_child(part)
	return part

func _meter_panel():
	var p := F.meter(kind)
	if kind == F.BOREAL:
		_pressure = _part("needle")
		_pressure.position = eye() + Vector3(0.498, -0.293, -0.747)
	_needle = _part("needle")
	_needle.position = p + Vector3(-0.079, -0.024, 0.074)
	_indicator = _part("level")
	_indicator.position = p + Vector3(0.0215, -0.09, 0.055)
	_meter = Label3D.new()
	_meter.font_size = 56
	_meter.pixel_size = 0.000963
	_meter.outline_size = 0
	_meter.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	_meter.double_sided = false
	_meter.modulate = Color("a9ffdf")
	_meter.position = p + Vector3(0.089, 0.005, 0.054)
	_meter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_meter.visibility_range_end = 4.0
	_root.add_child(_meter)

func _driver_state(active: bool, daylight: float):
	if active and not _driver:
		_build_driver()
	if not _driver:
		return
	if active!=_occupied:
		if active:
			_effort = .0
			_drive_hands(.0, .0, false)
		_body.set_instance_shader_parameter(&"machinery",Vector4(float(active),.0,.0,.0))
		if _rotating:
			_rotating.set_instance_shader_parameter(&"machinery",Vector4(float(active),.0,.0,.0))
	_occupied = active
	_driver.visible = active
	var light_level := clampf(daylight, 0, 1)
	if light_level != _day:
		_day = light_level
		_clothes.set_shader_parameter("daylight", _day)
		_clothes.set_shader_parameter("direct_energy",Vector3(1.19,1.08,.93)*_day)
		_clothes.set_shader_parameter("ambient_energy",Vector3(.126,.169,.261).lerp(Vector3(.348,.497,.634),_day))
		_clothes.set_shader_parameter("car_light",(1.-_day)*.72)
	if _light:
		_light.visible = active and _day < 0.91
		_light.light_energy = (1.0 - _day) * 4.32

func _build_driver():
	_driver = Node3D.new()
	_driver.name = "Водитель"
	_root.add_child(_driver)
	_clothes = ShaderMaterial.new()
	_clothes.shader = Finish
	_clothes.set_shader_parameter("hide_tex",preload("res://hands/baked/grain.res"))
	_clothes.set_shader_parameter("weave_tex",preload("res://hands/baked/weave.res"))
	_clothes.set_shader_parameter("wear_tex",preload("res://hands/baked/wear.res"))
	_clothes.set_shader_parameter("indoors",.37 if kind>=F.LYNX else .0)
	_day = -1
	for i in 2:
		_palms.append(_driver_part(Glove))
		_cuffs.append(_driver_part(Sleeve))
	if kind != F.SLED:
		_light = SpotLight3D.new()
		_light.position = eye() + Vector3(0, -0.314, -1.457)
		_light.rotation.x = -0.118
		_light.light_color = Color("fff0cb")
		_light.spot_range = 31.0
		_light.spot_angle = 33.0
		_light.spot_angle_attenuation = 1.39
		_driver.add_child(_light)

## Сами втулки жёстко соединены с корпусом. Кисть поворачивается вокруг
## оси хвата, а движение локтя гасит толчки от дороги и рабочего органа.
func _drive_hands(dt:float, speed:float, working:bool):
	var horizontal := kind < F.LYNX
	var thrust := clampf(absf(speed) / (5.0 if kind == F.SLED else 14.0), .0, 1.)
	_effort = move_toward(_effort, 1. if working else thrust * .66, dt * 4.65)
	for j in 2:
		var side := 2. * j - 1.
		var effort := _effort * (.76 if j == 0 and not horizontal else 1.)
		var grip := F.grip(kind, side)
		var orientation:Basis
		if horizontal:
			var roll := .44 + (.12 if kind == F.SLED else .06) * effort
			orientation = Basis(Vector3.RIGHT, roll) * Basis(Vector3.BACK, PI * .5)
		else:
			grip.y -= .012
			orientation = Basis(Vector3.UP, -.65 - .086 * effort)
		if side < 0:
			orientation = Basis.FLIP_X * orientation
		_palms[j].transform = Transform3D(orientation, grip)
		Outfit.fit(_palms[j], .020, .0, .39 + .55 * effort)
		var wrist:Vector3 = grip + orientation * Outfit.WRIST
		var elbow := eye() + Vector3((.271 + .021 * effort) * side,
			-.514 + .037 * effort - .68 * _root.position.y, .114 - .043 * effort)
		var arm := (elbow - wrist).normalized()
		var u := arm.cross(Vector3.UP).normalized()
		var cut := Basis(u, arm * (elbow.distance_to(wrist) / .682), u.cross(arm))
		_cuffs[j].transform = Transform3D(cut, wrist)

func _driver_part(model: ArrayMesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = model
	part.material_override = _clothes
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_driver.add_child(part)
	return part

func _plume():
	if not _smoke:
		var vertices := PackedVector3Array()
		var uv := PackedVector2Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		for j in 11:
			var first := vertices.size()
			for q in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
				vertices.append(Vector3(q.x * 2 - 1, q.y * 2 - 1, 0))
				uv.append(q)
				colors.append(Color(j / 11.0, fposmod(0.47 * j, 1.0), fposmod(0.397 * j, 1.0), 1))
			indices.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		_smoke = ArrayMesh.new()
		_smoke.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_steam_mat = ShaderMaterial.new()
	_steam_mat.shader = Steam
	_steam = MeshInstance3D.new()
	_steam.mesh = _smoke
	_steam.material_override = _steam_mat
	_steam.visibility_range_end = 67.0
	_steam.extra_cull_margin = 1.87
	_steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steam.position = Vector3(0.68, 2.872, 1.262)
	_root.add_child(_steam)
