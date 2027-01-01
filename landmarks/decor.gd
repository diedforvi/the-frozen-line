extends RefCounted
## Декорации шестидесятиметрового участка. Каждый участок можно выгрузить
## целиком вместе с его коллизиями. Координаты объектов заданы относительно него.

const G = preload("res://world/geometry.gd")
const C = preload("res://core/catalog.gd")
const Kit = preload("res://landmarks/kit.gd")
const Project = preload("res://landmarks/restoration.gd")
const Weather = preload("res://landmarks/weather.gd")
const SIGNALS := [0, 24, 53, 81, 103, 128, 158, 174, 210, 232, 254, 283, 319, 381, 413, 459] # За № 500 работает выходной светофор.
const SMALL := ["parcels","gauge","fishing","warning","chevron","joint"]
const SHADOWLESS := ["cascade","ravine","pressure_ridge","joint"]
const SOLID := {
	"trolley": [Vector3(0,.66,0),Vector3(1.22,1.31,1.96)],
	"parcels": [Vector3(0,.425,0),Vector3(1.196,.86,1.967)],
	"fence": [Vector3(0,.622,0),Vector3(.229,1.344,5.841)],
	"water_tower": [Vector3(0,3.403,0),Vector3(3.876,6.825,3.876)],
	"semaphore": [Vector3(.044,2.164,-.192),Vector3(.632,4.378,1.093)],
	"pithead": [Vector3(0,1.753,1.776),Vector3(4.1,3.549,7.406)],
	"ore_cart": [Vector3(0,.701,0),Vector3(1.263,1.416,1.89)],
	"relay": [Vector3(-.052,1.238,0), Vector3(.634,2.569,1.398)],
	"wind_cone": [Vector3(0,2.016,0), Vector3(.195,4.1,.195)],
	"gauge": [Vector3(0,1.47,0), Vector3(.158,2.978,.176)],
	"logs": [Vector3(0,.548,0),Vector3(2.162,1.148,4.11)],
	"woodshed": [Vector3(0,1.21,0),Vector3(2.029,2.439,3.52)],
	"barrier": [Vector3(.374,1.43,0),Vector3(1.64,3.165,6.032)],
	"warning": [Vector3(0,1.164,0),Vector3(.23,2.353,.22)],
	"hut": [Vector3(.064,1.467,0),Vector3(3.056,2.98,3.887)],
	"boat": [Vector3(0,.264,0),Vector3(1.113,.624,3.627)],
	"beacon": [Vector3(0,4.099,0),Vector3(3.34,8.209,3.34)]
}
static var _shape_cache: Dictionary = {}
static var _halo: QuadMesh
var _poses: Dictionary = {}
var _occupied: Array[Rect2] = []
var _banks: Array[Vector3] = []
var _body: StaticBody3D
var _root: Node3D
var _key: int
var _iney := false
var _yard_z := INF
var _zone: int
var effects := Weather.new()

func weather(daylight: float,wind: float,snowfall: bool) -> void:
	effects.weather(daylight,wind,snowfall)

func lamp(parent: Node3D,tip: Vector3,always := false,glass: MeshInstance3D = null) -> OmniLight3D:
	return effects.lamp(parent,tip,always,glass)

func porch(parent: Node3D,house: Vector3) -> OmniLight3D:
	return effects.porch(parent,house)

func beam(parent: Node3D,tip: Vector3,direction: Vector3,length_m := 20.,radius := 3.1,
		tint := Color("ffe0a6"),always := false) -> Node3D:
	return effects.beam(parent,tip,direction,length_m,radius,tint,always)

func dress(parent: Node3D, key: int) -> void:
	if key < -1 or key > 166 or parent.has_node("Ориентиры"):
		return
	_key = key
	_iney = key==0 and parent.get_meta("iney",false)
	_yard_z = parent.get_meta("yard_z",INF)-parent.position.z
	_zone = C.zone(key*3+1)
	_poses.clear()
	_occupied.clear()
	_banks.clear()
	_root = Node3D.new()
	_root.name = "Ориентиры"
	parent.add_child(_root)
	_body = StaticBody3D.new()
	_body.name = "Опоры"
	_body.collision_mask = 0
	_survey(parent)
	if _yard_z!=INF:
		# Участок может захватывать только край двора соседней секции.
		# Неподвижные основания ремонта ставятся на штатные места через _put.
		_reserve(25.,_yard_z,14.4,23.5)
	if key == -1:
		_put("fence",Vector3(14.8,0,-20.4))
		_put("fence",Vector3(14.8,0,-14.7))
		_put("gauge",Vector3(13.974,0,-23.69))
		_scatter("logs",-14.16,-18.48,1.26,2.15)
	else:
		_route()
		match _zone:
			0: _station()
			1: _forest()
			2: _valley()
			3: _put("ravine",Vector3.ZERO)
			4: _yards()
			5: _avalanche()
			7: _lake()
	_publish()
	_body = null
	_root = null

func _survey(parent: Node3D) -> void:
	# Учитываем уже размещённые дома, опоры, стволы и высоту сугробов.
	for part in parent.get_children():
		if part is StaticBody3D:
			for node in part.get_children():
				if not node is CollisionShape3D:
					continue
				var p: Vector3 = part.transform * node.position
				var shape: Shape3D = node.shape
				if shape is CylinderShape3D:
					_reserve(p.x,p.z,.87,.87)
				elif shape is BoxShape3D:
					if shape.size.is_equal_approx(Vector3(.8,10.,2.7)):
						# Стрела крана шире его опор. Здесь могут стоять высокие копры.
						_reserve(p.x-2.9,p.z,7.26,1.634)
					else:
						_reserve(p.x,p.z,.5*shape.size.x,.5*shape.size.z)
		elif part is MultiMeshInstance3D:
			var mm: MultiMesh = part.multimesh
			if mm == null or mm.mesh == null or mm.mesh.get_surface_count() == 0:
				continue
			if not mm.mesh.surface_get_material(0) is ShaderMaterial:
				continue
			for i in mm.instance_count:
				var t := mm.get_instance_transform(i)
				if t.origin.y < -.21:
					_banks.append(Vector3(t.origin.x,t.origin.z,t.basis.y.length()))

func _reserve(x: float, z: float, half_x: float, half_z: float) -> void:
	_occupied.append(Rect2(x-half_x,z-half_z,2.*half_x,2.*half_z))

func _score(x: float, z: float, hx: float, hz: float) -> float:
	var footprint := Rect2(x-hx,z-hz,2.*hx,2.*hz)
	for other in _occupied:
		if footprint.intersects(other):
			return INF
	var penalty := 0.
	for bank in _banks:
		var dx := maxf(absf(x-bank.x)-hx,0.)
		var dz := maxf(absf(z-bank.y)-hz,0.)
		penalty += maxf(0.,2.74-dx*dx*.52-dz*dz*.86)*bank.z
	return penalty

func _scatter(id: String, x: float, z: float, hx: float, hz: float, yaw: float = 0.) -> void:
	# Не переносим лишний предмет на место старого свободного прохода.
	if x>0. and absf(z-_yard_z)<23.5+hz:return
	var best := INF
	var site := Vector3.ZERO
	var shift := signf(x)*1.84 if id == "pithead" else 0.
	for side_step: float in [0.,1.95,4.21]:
		var px := x+signf(x)*side_step
		for offset: float in [0.,4.67,-4.67,9.742,-9.742,14.61,-14.61]:
			var pz := z+offset
			if absf(pz+shift)+hz>29.7:
				continue
			var score := _score(px,pz+shift,hx,hz)+.11*absf(offset)+.28*side_step
			if score < best:
				best = score
				site = Vector3(px,0,pz)
			if best < .01:
				break
		if best < .01:
			break
	if best < INF:
		_put(id,site,(PI if x<0 else 0.)+yaw)

func _obstacle(p: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	if not _shape_cache.has(size):
		var shape := BoxShape3D.new()
		shape.size = size
		_shape_cache[size] = shape
	var owner := _body.create_shape_owner(_body)
	_body.shape_owner_set_transform(owner,Transform3D(basis,p))
	_body.shape_owner_add_shape(owner,_shape_cache[size])
	var half := (basis.x.abs()*size.x + basis.z.abs()*size.z)*.5
	_reserve(p.x,p.z,half.x+.19,half.z+.19)

func _put(id: String, at: Vector3, yaw: float = 0.) -> void:
	var turn := Basis(Vector3.UP,yaw)
	if not _poses.has(id):
		_poses[id] = []
	_poses[id].append(Transform3D(turn,at))
	if SOLID.has(id):
		var shape: Array = SOLID[id]
		if _key==21 and id=="woodshed":
			# Засыпанное основание и восстановленный цех имеют один габарит.
			shape = [Vector3(0.,1.61,0.),Vector3(4.21,3.26,4.81)]
		_obstacle(at+turn*Vector3(shape[0]),shape[1],turn)
	if id == "gondola":
		for s: int in [-1,1]:
			_obstacle(at+Vector3(s*22.363,4.568,0),Vector3(.49,9.171,4.224))

func _publish() -> void:
	if _body.get_shape_owners().is_empty():
		_body.free()
	else:
		_root.add_child(_body)
	for id: String in _poses:
		var poses: Array = _poses[id]
		var mesh := Kit.obtain(id)
		var shadow := id not in SHADOWLESS
		var node: GeometryInstance3D
		if poses.size() == 1:
			node = G.instance(_root,mesh,Vector3.ZERO,shadow)
			node.transform = poses[0]
		else:
			node = G.batch(_root,mesh,poses,shadow)
		node.name = id
		if id in SMALL:
			node.visibility_range_end = 122.0
			node.visibility_range_end_margin = 8.0
		if id in ["beacon","hut"] and poses.size()==1:
			_light(node,id == "beacon")
		if id == "wind_cone" and poses.size()==1 and node.is_inside_tree():
			var base := node.rotation.y
			var breeze := node.create_tween().set_loops()
			breeze.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
			breeze.tween_property(node,"rotation:y",base+.118,2.21)
			breeze.tween_property(node,"rotation:y",base-.155,2.81)

func _light(model: Node3D, beacon: bool) -> void:
	# Небольшой фонарь у входа. За пределами площадки источник не нужен.
	var source := OmniLight3D.new()
	source.position = Vector3(-2.324,2.81,1.022) if beacon else Vector3(-2.139,2.24,.931)
	source.light_color = Color("ffc169")
	source.light_energy = 1.65
	source.omni_range = 6.35
	source.omni_attenuation = 1.37
	source.distance_fade_enabled = true
	source.distance_fade_begin = 36.
	source.distance_fade_length = 9.
	model.add_child(source)
	if not beacon:
		return
	if _halo == null:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.,.31,.69,1.])
		grad.colors = PackedColorArray([Color(1.,.806,.426,.74),Color(1.,.731,.346,.37),
			Color(1.,.648,.31,.069),Color(1.,.614,.283,0.)])
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(.5,.5)
		tex.fill_to = Vector2(1.,.5)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.albedo_texture = tex
		_halo = QuadMesh.new()
		_halo.size = Vector2.ONE*7.26
		_halo.material = mat
	G.instance(model,_halo,Vector3.UP*12.448,false)

func _route() -> void:
	for local in 3:
		var i := _key*3+local
		if i >= C.COUNT:
			continue
		var z := 20.-local*20.
		if i==Project.SPOTS[0]:
			if not _iney:
				_put("semaphore",Project.ANCHORS[0])
		elif i in SIGNALS:
			_scatter("semaphore",12.727,z-8.5,.57,.971)
		if C.zone(i) == 3:
			for s: int in [-1,1]:
				var gate:=s>0 and z==_yard_z
				if not gate:_put("chevron",Vector3(s*11.483,.873,z+2.0))
				for j in 5:
					if gate and j in [1,2,3]:continue
					_put("joint",Vector3(s*11.804,2.9,z-8.+j*4.),PI if s<0 else 0.)
			if i % 8 == 0:
				_put("wind_cone",Vector3(12.,6.15,z),-.84)
		if C.zone(i) == 6:
			if i == 320:
				_put("portal",Vector3(0,0,z+9.86))
			if i == 379:
				_put("portal",Vector3(0,0,z-9.86),PI)
			if i % 3 == 0:
				_put("relay",Vector3(-12.407,0,z),PI)
			if i % 5 == 2:
				var side := 1 if i%2==0 else -1
				_put("vent",Vector3(side*12.964,5.636,z),0. if side==1 else PI)

func _station() -> void:
	if _key == 0:
		# У действующей станции свои меши и тела. Старые цельные
		# коллайдеры здесь перекрывали бы пломбы на ящиках.
		if not _iney:
			_put("trolley",Vector3(13.362,0,6.648+20.),-.139)
			_put("parcels",Vector3(13.51,0,13.43),.11)
			_put("water_tower",Vector3(15.441,0,-15.473))
		_scatter("fence",-12.611,1.63,.34,3.112)
		return
	_scatter("fence",13.23,9.71,.34,3.081)
	if _key%2==0:
		_scatter("logs",-14.891,-8.,1.292,2.38)
		_scatter("parcels",13.64,-12.1,.86,1.16,.11)
	else:
		_scatter("woodshed",-15.715,6.22,1.71,2.411)
	if _key==6:
		_scatter("wind_cone",13.979,-17.612,.39,.39,-.78)

func _forest() -> void:
	var side := 1 if _key%2 else -1
	if _key==21:
		_put("woodshed",Project.ANCHORS[1])
	elif _key%3==0:
		_scatter("woodshed",side*14.688,-9.967,1.756,2.48)
	else:
		_scatter("logs",side*13.72,-8.554,1.313,2.386,.053)
	if _key%4!=3:
		_scatter("fence",-side*12.953,8.173,.392,3.143)
	if _key%3==1:
		_scatter("gauge",12.742,18.55,.254,.245)

func _valley() -> void:
	var side := -1 if _key in [41,53] else 1
	if _key in [35,41,46,53,56]:
		_put("cascade",Vector3(33.41*side,.0,-3.22 if side>0 else 5.41),PI if side < 0 else 0.)
	if _key==49:
		_put("gondola",Project.ANCHORS[2])
	elif _key in [38,57]:
		var chosen := 0.
		for offset: float in [0.,6.,-6.,12.,-12.,18.,-18.]:
			if _score(22.36,offset,1.12,2.551)+_score(-22.36,offset,1.12,2.551)<INF:
				chosen = offset
				break
		_put("gondola",Vector3(0,0,chosen))
	if _key%4==0:
		_scatter("wind_cone",-12.611,2.748,.32,.467,-1.34)
	if _key%3==2:
		_scatter("barrier",-side*14.635,-3.284,1.63,3.22)
	_scatter("gauge",12.689,14.224,.226,.237)

func _yards() -> void:
	if _key in [70,73,78,82]:
		if _key==78:
			_put("pithead",Project.ANCHORS[4])
		else:
			_scatter("pithead",15.978,8.64,2.639,4.478)
		_scatter("ore_cart",13.833,-11.634,.84,2.136,.069)
	elif _key%3==1:
		_scatter("parcels",13.662,9.711,.887,1.219)
		_scatter("ore_cart",-13.422,6.128,.858,2.218,.29)
	else:
		_scatter("fence",13.141,-5.921,.419,3.186)
		_scatter("logs",-14.931,11.613,1.386,2.513,.133)
	if _key==76:
		_scatter("water_tower",16.152,-13.871,3.153,3.126)

func _avalanche() -> void:
	var side := 1 if _key%2 else -1
	if _key%4==1:
		_scatter("warning",side*13.01,12.8,.967,.316,.171)
	if _key in [86,94,101,105]:
		_put("cascade",Vector3(33.68*side,-.86,2.8),PI if side<0 else 0.)
		_scatter("barrier",side*14.66,-16.527,1.747,3.585)
	elif _key==93:
		_put("barrier",Vector3(14.66,0.,1.276))
	else:
		_scatter("barrier",side*14.66,-3.394,1.747,3.585)
	for j in 3:
		_scatter("gauge",-side*12.381,16.847-16.776*j,.218,.221)

func _lake() -> void:
	var side := 1 if _key%3 else -1
	if _key == 166:
		_put("beacon",Vector3(18.574,0,-11.674))
		_scatter("boat",14.124,7.789,1.44,2.42,.26)
	elif _key in [127,134,145,154,161]:
		_scatter("hut",side*16.689,7.491,2.364,2.864)
		_scatter("boat",side*14.115,-1.827,1.216,2.3,.15)
		_scatter("fishing",side*13.108,-10.318,1.165,1.227)
	elif _key%3==0:
		_scatter("fishing",side*13.511,-5.714,1.285,1.221)
	if _key%3!=1:
		_put("pressure_ridge",Vector3(-side*31.19,.04,10.155),.313)
		_put("pressure_ridge",Vector3(side*38.421,.034,-12.414),-.466)
	if _key%5==1:
		_scatter("wind_cone",13.178,16.468,.318,.316,-.9)
