extends RefCounted
## Погодные эффекты одного мира. В меню и на маршруте могут быть разные
## осадки и время суток. Общими у них остаются только неизменяемые сетки.
const G = preload("res://world/geometry.gd")
const SHAFT = preload("res://landmarks/shaft.gdshader")
const GLASS = preload("res://landmarks/glass.gdshader")
const HALO = preload("res://landmarks/halo.gdshader")
const FLURRY = preload("res://landmarks/flurry.gdshader")
const AMBER := Color("ffbe77")

static var _cone: ArrayMesh
static var _specks: ArrayMesh
static var _halo: QuadMesh
static var _enamel: ArrayMesh
static var _globe: ArrayMesh

var climate := Vector3(.0,.22,1.)
var sources: Dictionary = {}
var snow: Dictionary = {}
var materials: Dictionary = {}

func weather(daylight: float,wind: float,snowfall: bool) -> void:
	var level := 1.-smoothstep(.043,.963,daylight)
	var previous := climate
	climate = Vector3(level,clampf(wind,.0,1.),1. if snowfall else 0.)
	if previous.is_equal_approx(climate):
		return
	for material: ShaderMaterial in materials.values():
		material.set_shader_parameter("climate",climate)
	if previous.x!=climate.x:
		for node: Node3D in sources:
			_set_light(node,sources[node])
	if previous.z!=climate.z:
		for node: Node3D in snow:
			node.visible = snowfall

func material(shader: Shader,priority := 0) -> ShaderMaterial:
	if not materials.has(shader):
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.render_priority = priority
		mat.set_shader_parameter("climate",climate)
		materials[shader] = mat
	return materials[shader]

func lamp(parent: Node3D,tip: Vector3,always := false,glass: MeshInstance3D = null,
		tint := AMBER,power := 3.45,reach := 9.8) -> OmniLight3D:
	var source := OmniLight3D.new()
	source.name = "Фонарь"
	source.position = tip+Vector3.DOWN*.197
	source.light_color = tint
	source.light_energy = power
	source.omni_range = reach
	source.omni_attenuation = 1.5
	source.distance_fade_enabled = true
	source.distance_fade_begin = 42.
	source.distance_fade_length = 11.
	parent.add_child(source,true)
	if not always:
		_watch(source,power)
	if glass!=null:
		glass.material_override = material(GLASS)
		_tint(glass,tint,always)
	var height := clampf(tip.y,.67,5.43)
	_volume(source,Vector3.UP*.131,Vector3.DOWN,height,height*.576,tint,always,not always)
	return source

func porch(parent: Node3D,house: Vector3) -> OmniLight3D:
	# Небольшой железнодорожный фонарь на простенке между окном и входом.
	if _enamel==null:
		var g := G.new()
		var blue := Color("244454")
		var copper := Color("b26a38")
		g.box(Vector3(.414,.098,0.),Vector3(.094,.388,.246),blue)
		g.box(Vector3(.207,.287,0.),Vector3(.481,.068,.064),blue)
		g.rod(Vector3(.104,.279,0.),Vector3(.416,-.02,0.),.041,blue)
		g.drum(Vector3.UP*.243,.069,.079,copper,10,.041)
		g.drum(Vector3.UP*.149,.224,.134,blue,16,.077)
		g.drum(Vector3.UP*.079,.226,.018,copper,16)
		g.drum(Vector3.DOWN*.141,.098,.044,blue,12,.126)
		for i in 4:
			var angle := TAU*i/4.
			var at := Vector3(cos(angle),0.,sin(angle))
			g.rod(at*.112+Vector3.DOWN*.121,at*.168+Vector3.UP*.081,.014,blue)
		_enamel = g.finish()
		g = G.new()
		g.ellipsoid(Vector3.DOWN*.017,Vector3(.136,.161,.136),Color.WHITE,12,6)
		_globe = g.finish()
	var tip := house+Vector3(-3.468,2.447,1.252)
	G.instance(parent,_enamel,tip)
	var glass := G.instance(parent,_globe,tip,false)
	return lamp(parent,tip,false,glass,Color("ffc682"),2.73,6.52)

func beam(parent: Node3D,tip: Vector3,direction: Vector3,length_m: float,radius: float,
		tint: Color,always: bool) -> Node3D:
	var shaft := _volume(parent,tip,direction,maxf(.21,length_m),maxf(.1,radius),tint,always,true)
	if not always:
		_watch(shaft,.0)
	return shaft

func _volume(parent: Node3D,tip: Vector3,direction: Vector3,length_m: float,radius: float,
		tint: Color,always: bool,flurries: bool) -> Node3D:
	if _cone==null:
		_prepare()
	var axis := direction.normalized() if not direction.is_zero_approx() else Vector3.DOWN
	var side := (Vector3.UP if absf(axis.y)<.98 else Vector3.BACK).cross(axis).normalized()
	var orientation := Basis(side,axis.cross(side),axis)
	var volume := Node3D.new()
	volume.name = "Свет в воздухе"
	volume.transform = Transform3D(orientation,tip)
	parent.add_child(volume,true)
	var size := Vector3(radius,radius,length_m)
	var cone := G.instance(volume,_cone,Vector3.ZERO,false)
	cone.scale = size
	cone.material_override = material(SHAFT,4)
	cone.visibility_range_end = 69.
	_tint(cone,tint,always)
	var halo := G.instance(volume,_halo,Vector3.ZERO,false)
	halo.scale = Vector3.ONE*clampf(radius*.879,.79,4.27)
	halo.material_override = material(HALO,6)
	halo.visibility_range_end = 86.
	_tint(halo,tint,always)
	if flurries:
		var flakes := G.instance(volume,_specks,Vector3.ZERO,false)
		flakes.scale = size
		flakes.material_override = material(FLURRY,5)
		flakes.visibility_range_end = 47.
		flakes.custom_aabb = AABB(Vector3(-1.04,-1.04,-.04),Vector3(2.08,2.08,1.08))
		_tint(flakes,tint,always)
		track_snow(flakes)
	return volume

func _tint(node: GeometryInstance3D,tint: Color,always: bool) -> void:
	var rgb := tint.srgb_to_linear()
	node.set_instance_shader_parameter("emitter",Vector4(rgb.r,rgb.g,rgb.b,1. if always else 0.))

func _watch(node: Node3D,power: float) -> void:
	sources[node]=power
	node.tree_exiting.connect(_forget.bind(node),CONNECT_ONE_SHOT)
	_set_light(node,power)

func track_snow(node: Node3D) -> void:
	snow[node]=true
	node.tree_exiting.connect(_forget.bind(node),CONNECT_ONE_SHOT)
	node.visible=climate.z>.0

func _forget(node: Node3D) -> void:
	sources.erase(node)
	snow.erase(node)

func _set_light(node: Node3D,power: float) -> void:
	node.visible = climate.x>.003
	if node is Light3D:
		node.light_energy = power*climate.x

static func _prepare() -> void:
	var g := G.new()
	g.tube(Vector3.ZERO,Vector3.BACK,.077,1.,Color.WHITE,24,true)
	_cone = g.finish()
	_halo = QuadMesh.new()
	_halo.size = Vector2.ONE
	var points := SurfaceTool.new()
	points.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random := RandomNumberGenerator.new()
	random.seed = 738174
	for i in 188:
		var origin := Vector3(random.randf(),random.randf(),random.randf())
		points.set_color(Color(random.randf(),random.randf(),random.randf()))
		for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			points.set_uv(uv)
			points.add_vertex(origin)
	_specks = points.commit()
