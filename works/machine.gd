extends Node3D
## Визуальный узел оборудования. Положение, перенос груза и столкновения
## задаёт общий контроллер логистики.

const Station = preload("res://works/station.gd")
const Robots = preload("res://works/robots.gd")
const Coating = preload("res://works/coating.gdshader")
const Drive = preload("res://works/drive.gd")
const Steam = preload("res://works/steam.gdshader")
const Extra = preload("res://works/modules.gd")
const Foundry = preload("res://works/foundry/assembly.gd")
const Project = preload("res://core/projects.gd")
const Wear = preload("res://hands/baked/wear.res")
const CLEARANCE_GROUP=&"station_airspace"
const BOUNDS := [
	Vector3(2.40,3.15,1.96),Vector3(1.78,1.39,1.46),Vector3.ONE,
	Vector3(1.20,1.30,1.55),Vector3(1.46,1.55,1.25),Vector3(1.48,1.10,1.55),
]

static var _models := {}
static var _gear:Dictionary={}
static var _mist: ArrayMesh
var kind := 0
var _hull: MeshInstance3D
var _steam: MeshInstance3D
var _fire: OmniLight3D
var _body := ShaderMaterial.new()
var _plume := ShaderMaterial.new()
var _time := 0.0
var _drive := 0.0
var _power := 0.0
var _enabled := -1.0
var _level := -1.0
var _water := -1.0
var _drive_view
var _lift := 1.0
var _mod_levels:=Vector2i(-1,-1)
var _incoming:=false
var _extra_models:Array[MeshInstance3D]=[null,null]
var _valves:Array[MeshInstance3D]=[]
var _foundry_levels := Vector4i.ZERO
var _crystal := false
var _foundry

## Уровни базовых покупок общие для всех плавилен, а каскад котлов
## зависит от подключения каждой станции. Вызывать и в окне предпросмотра.
func sync_foundry(run) -> void:
	if kind!=0 or not _hull: return
	var kit:=Vector4i(run.tier("melt"),run.tier("tank"),run.tier("yield"),run.tier("auto"))
	var crystal:bool=run.d.mods.has("filter")
	if _foundry_levels==kit and _crystal==crystal: return
	_foundry_levels=kit
	_crystal=crystal
	if _foundry: _foundry.refit(kit,crystal,maxi(0,_mod_levels.x))

func sync_foundry_shape(body:StaticBody3D) -> void:
	if _foundry:
		_foundry.footprint.follow(body,_foundry,_foundry_levels,_crystal,maxi(0,_mod_levels.x))

func size_box() -> Vector3:
	var size:Vector3=BOUNDS[kind]
	if _foundry: size.y=_foundry.height
	if _mod_levels.x>0 or _mod_levels.y>0:
		size.y=maxf(size.y,Extra.height(kind,_mod_levels)+.008)
	return size

func sync_mods(furnace:int,buffer:int,link:int,pack:int,incoming:=false) -> void:
	if not _hull: return
	if incoming!=_incoming:
		_incoming=incoming
		_body.set_shader_parameter("incoming",_incoming)
	var levels:=Vector2i(clampi(link,0,2),clampi(pack,0,3))
	if kind==0: levels=Vector2i(clampi(furnace,0,2),0)
	if kind==1: levels=Vector2i(clampi(buffer,0,3),0)
	if _mod_levels==levels: return
	for slot in 2:
		if _mod_levels[slot]!=levels[slot]: _attach(slot,levels[slot])
	_mod_levels=levels
	_body.set_shader_parameter("module_level",levels.x)
	_body.set_shader_parameter("pack_level",levels.y)
	# Объём нижнего бункера при установке надстроек остаётся прежним.
	if kind==1:
		var marks:=Vector4.ONE
		for i in range(levels.x):
			marks[i]=Project.value("line_buffer",i)/Project.value("line_buffer",levels.x)
		_body.set_shader_parameter("fractions",marks)
	if kind==3:
		var limit:=Project.value("relay_pack",0)/Project.value("relay_pack",levels.y)
		_body.set_shader_parameter("fractions",Vector4(limit,1.,1.,1.))
	if kind==0:
		_relief_valves(levels.x)
		if _foundry and _foundry.grade!=Foundry.chassis(_foundry_levels,_crystal,levels.x):
			_foundry.refit(_foundry_levels,_crystal,levels.x)

func _attach(slot:int,level:int) -> void:
	var piece:=_extra_models[slot]
	if not level:
		if is_instance_valid(piece):
			piece.visible=false
			piece.mesh=null
		return
	var key:=Extra.key(kind,slot,level)
	if not _gear.has(key):
		var path:="res://works/baked/"+key+".res"
		_gear[key]=load(path) if ResourceLoader.exists(path) else Extra.new().construct(kind,slot,level)
	if not is_instance_valid(piece):
		piece=MeshInstance3D.new()
		piece.name="Оснащение" if slot==0 else "Грузовой подвес"
		_hull.add_child(piece)
		piece.material_override=_body
		piece.extra_cull_margin=.33
		_extra_models[slot]=piece
	piece.mesh=_gear[key]
	piece.visibility_range_end=108. if kind<2 else 55.
	piece.visible=true

func _relief_valves(count:int) -> void:
	while _valves.size()<count:
		var column:=MeshInstance3D.new()
		column.name="Клапан%d"%(_valves.size()+1)
		add_child(column)
		column.mesh=_vapour()
		column.material_override=_plume
		column.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		column.extra_cull_margin=1.6
		column.visibility_range_end=33.
		column.scale=Vector3.ONE*.46
		_valves.append(column)
	for j in _valves.size():
		_valves[j].visible=j<count and _power>.02
		if j<count: _valves[j].position=Extra.vessel(count,j)+Vector3.UP*.963

func setup(id: int) -> void:
	if _foundry:
		_foundry.retire()
		_foundry=null
	_mod_levels=Vector2i(-1,-1)
	_foundry_levels=Vector4i.ZERO
	_crystal=false
	_incoming=false
	_relief_valves(0)
	for slot in 2: _attach(slot,0)
	if is_instance_valid(_drive_view):
		_drive_view.queue_free()
		_drive_view = null
	kind = id
	# Только видимые станции текущего игрового мира задают высоту пролёта.
	if kind in [0,1] and not is_in_group(CLEARANCE_GROUP):
		add_to_group(CLEARANCE_GROUP)
	elif kind>=3 and is_in_group(CLEARANCE_GROUP):
		remove_from_group(CLEARANCE_GROUP)
	if kind!=0 and not _models.has(kind):
		var file := "res://works/baked/unit%d.res"%kind
		if ResourceLoader.exists(file):
			_models[kind] = load(file)
		else:
			var builder = Station.new() if kind<2 else Robots.new()
			_models[kind] = builder.construct(kind)
	if not is_instance_valid(_hull):
		_hull = MeshInstance3D.new()
		_hull.name = "Корпус"
		add_child(_hull)
		_hull.material_override = _body
	_body.shader = Foundry.SURFACE if kind==0 else Coating
	_body.set_shader_parameter("wear_tex",Wear)
	_hull.transform = Transform3D.IDENTITY
	_hull.mesh = Foundry.model("frame",0) if kind==0 else _models[kind]
	_lift = 1.0
	_body.set_shader_parameter("lift",_lift)
	if kind in [3,5]:
		_drive_view = Drive.new()
		add_child(_drive_view)
		_drive_view.setup(kind,_hull)
	_hull.extra_cull_margin = 0.25
	_hull.visibility_range_end = 145.0 if kind<2 else 84.0
	_hull.visibility_range_end_margin = 3.0
	_body.set_shader_parameter("model_id",kind)
	_body.set_shader_parameter("incoming",false)
	_body.set_shader_parameter("module_level",0)
	_body.set_shader_parameter("pack_level",0)
	_body.set_shader_parameter("fractions",Vector4.ONE)
	_time = fmod(float(get_instance_id()%1000)*0.073,6.1)
	_drive = 0.0
	_power = 0.0
	_enabled = -1.0
	_level = -1.0
	_water = -1.0
	if not is_instance_valid(_steam) and kind==0:
		_steam = MeshInstance3D.new()
		_steam.name = "Пар"
		add_child(_steam)
		_steam.mesh = _vapour()
		_plume.shader = Steam
		_steam.material_override = _plume
		_steam.position = Station.STACK+Vector3.UP*3.097
		_steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_steam.extra_cull_margin = 1.8
		_steam.visibility_range_end = 68.0
		_fire = OmniLight3D.new()
		_fire.name = "Свет топки"
		add_child(_fire)
		_fire.position = Vector3(-0.505,0.510,-0.985)
		_fire.light_color = Color("#ff9249")
		_fire.omni_range = 2.45
		_fire.omni_attenuation = 1.3
		_fire.distance_fade_enabled = true
		_fire.distance_fade_begin = 9.0
		_fire.distance_fade_length = 4.0
	if is_instance_valid(_steam):
		_steam.visible = kind==0
		_fire.visible = kind==0
	if kind==0: _foundry=Foundry.new(self)
	tick(0.0,true,0.0,false)

func aim_at(world_target: Vector3) -> void:
	if is_instance_valid(_drive_view):
		_drive_view.aim_at(world_target)

func tick(delta: float, active: bool, fill: float, working: bool, water_fraction := -1.0) -> void:
	var target := 1.0 if active and working else 0.0
	_power = move_toward(_power,target,delta*(2.5 if target>0 else 1.6))
	_time += delta*(1.0 if active or _power>0 else 0.0)
	_drive += delta*_power
	var value := clampf(fill,0.0,1.0)
	if _level != value:
		_level = value
		_body.set_shader_parameter("supply",value)
	if _enabled!=float(active):
		_enabled = float(active)
		_body.set_shader_parameter("enabled",_enabled)
	if kind==1:
		if _incoming or _level>=.84: _body.set_shader_parameter("elapsed",_time)
		return
	_body.set_shader_parameter("elapsed",_time)
	_body.set_shader_parameter("running",_power)
	_body.set_shader_parameter("shaft",_drive)
	if kind==4 and _lift!=_enabled:
		_lift = move_toward(_lift,_enabled,delta*1.72)
		_body.set_shader_parameter("lift",_lift)
	if is_instance_valid(_drive_view):
		_drive_view.tick(delta,_time)
	if kind==0 and is_instance_valid(_steam):
		for i in _valves.size():
			_valves[i].visible=i<_mod_levels.x and _power>.02
		var water := value if water_fraction<0 else clampf(water_fraction,0.0,1.0)
		if _water!=water:
			_water = water
			_body.set_shader_parameter("water_fraction",_water)
		_steam.visible = active or _power>0
		_fire.visible = active or _power>0
		_plume.set_shader_parameter("elapsed",_time)
		_foundry.tick(active,_time,_power)

static func _vapour() -> ArrayMesh:
	if _mist != null:
		return _mist
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	for j in 15:
		var first := v.size()
		for q in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			v.append(Vector3(q.x*2.0-1.0,q.y*2.0-1.0,0))
			u.append(q)
			c.append(Color(j/15.0,fposmod(0.61*j,1.0),fposmod(0.29*j,1.0),1.0))
		i.append_array(PackedInt32Array([first,first+1,first+2,first,first+2,first+3]))
	var channels := []
	channels.resize(Mesh.ARRAY_MAX)
	channels[Mesh.ARRAY_VERTEX] = v
	channels[Mesh.ARRAY_TEX_UV] = u
	channels[Mesh.ARRAY_COLOR] = c
	channels[Mesh.ARRAY_INDEX] = i
	_mist = ArrayMesh.new()
	_mist.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,channels)
	return _mist
