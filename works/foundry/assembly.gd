extends RefCounted
## Стационарная плавильня. Состояние станка целиком выводится из партии,
## без собственных полей сохранения и без обработки товара.
const Frame=preload("res://works/foundry/frame.gd")
const Heater=preload("res://works/foundry/heater.gd")
const Intake=preload("res://works/foundry/intake.gd")
const Plumbing=preload("res://works/foundry/plumbing.gd")
const Footprint=preload("res://works/foundry/footprint.gd")
const Fire=preload("res://works/foundry/fire.gd")
const SURFACE=preload("res://works/foundry/surface.gdshader")
const FLAME=preload("res://works/foundry/fire.gdshader")
const LABEL := {"heater":"Печь","intake":"Приёмник","filters":"Колбы","pump":"Насос","crystal":"Кристалл"}
static var parts:Dictionary={}
static var fire_mesh:ArrayMesh
var unit
var grade:=-1
var height:=2.016
var revision:=0
var footprint:=Footprint.new()
var gear:Dictionary={}
var light:MeshInstance3D
var flame:=ShaderMaterial.new()
var stage:=0

static func model(name:String,level:int) -> ArrayMesh:
	var key:="%s_%d"%[name,level]
	if parts.has(key): return parts[key]
	var path:="res://works/baked/foundry_"+key+".res"
	if ResourceLoader.exists(path):
		parts[key]=load(path)
	else:
		match name:
			"frame": parts[key]=Frame.new().construct(level)
			"heater": parts[key]=Heater.new().construct(level)
			"intake": parts[key]=Intake.new().construct(level)
			"line": parts[key]=Plumbing.new().construct(level)
	return parts[key]

static func chassis(levels:Vector4i,crystal:bool,chain:int) -> int:
	var rank:=maxi(levels.x,maxi(levels.y,levels.z))
	if chain>0 or rank>=4: return 3
	if rank>=2 or levels.w>0: return 2
	if rank>0 or crystal: return 1
	return 0

func _init(machine):
	unit=machine
	light=MeshInstance3D.new()
	light.name="Живой огонь"
	if fire_mesh==null: fire_mesh=Fire.new().construct()
	light.mesh=fire_mesh
	flame.shader=FLAME
	light.material_override=flame
	light.extra_cull_margin=.74
	light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.visibility_range_end=35.
	light.visibility_range_end_margin=3.
	unit.add_child(light)
	refit(Vector4i.ZERO,false,0)

func _part(slot:String,level:int):
	var part:MeshInstance3D=gear.get(slot)
	if level<0:
		if part:
			part.visible=false
			part.mesh=null
		return
	if part==null:
		part=MeshInstance3D.new()
		part.name=LABEL[slot]
		gear[slot]=part
		unit._hull.add_child(part)
		part.material_override=unit._body
		part.visibility_range_end=122. if slot in ["heater","intake"] else 59.
		part.visibility_range_end_margin=3.
		part.extra_cull_margin=.06
	part.mesh=model("line" if slot in ["filters","crystal","pump"] else slot,level)
	part.visible=true

func refit(kit:Vector4i,crystal:bool,chain:int):
	grade=chassis(kit,crystal,chain)
	stage=kit.x
	unit._hull.mesh=model("frame",grade)
	_part("heater",stage)
	_part("intake",kit.y)
	_part("filters",kit.z if kit.z>0 else -1)
	_part("pump",6 if kit.w>0 else -1)
	_part("crystal",5 if crystal else -1)
	height=unit._hull.mesh.get_aabb().end.y+.01
	for node:MeshInstance3D in gear.values():
		if node.visible:
			height=maxf(height,node.mesh.get_aabb().end.y+.012)
	var center:Vector3=Vector3(.695,.492,.053) if kit.y==0 else Intake.FEED+Vector3.UP*Intake.FLOORS[kit.y]
	var taper:=1. if kit.y<2 else .644
	unit._body.set_shader_parameter("hopper",Vector4(center.x,center.z,center.y,taper))
	unit._body.set_shader_parameter("kettle",Vector4(Heater.WINDOWS[stage],Heater.POINTERS[stage],.207,.0))
	unit._body.set_shader_parameter("rake",Intake.rake(kit.y))
	unit._body.set_shader_parameter("draining",kit.w>0)
	if stage==0:
		light.position=Heater.COAL+Vector3.UP*.452
		light.scale=Vector3(1.09,1.,1.09)
		unit._steam.position=Heater.COAL+Vector3(-.106,1.204,.0)
		unit._steam.scale=Vector3.ONE*.726
		unit._fire.position=Heater.COAL+Vector3(.0,.633,-.268)
	else:
		light.position=Vector3(-.54,.438,-.819)
		light.scale=Vector3(.795,.704,.072)
		unit._steam.position=Heater.DUCT+Vector3.UP*(Heater.TOPS[stage]-.048)
		unit._steam.scale=Vector3.ONE*(.868+.041*stage)
		unit._fire.position=Vector3(-.54,.552,-.881)
	flame.set_shader_parameter("spark",1. if stage==0 else .0)
	revision+=1

func tick(working:bool,time:float,power:float):
	light.visible=working or power>.018
	if not light.visible: return
	flame.set_shader_parameter("elapsed",time)
	flame.set_shader_parameter("draft",power)
	var dance:=1.+.117*sin(time*8.46)+.071*sin(time*15.13)+.044*sin(time*19.455)
	if not working: dance*=power
	unit._fire.light_color=Color("#ff963a")
	unit._fire.light_energy=(1.74+1.23*power)*dance*(1. if stage==0 else .618)
	unit._fire.omni_range=2.562
	unit._plume.set_shader_parameter("intensity",.154+.354*power if stage==0 else .233+.684*power)

func retire():
	for part:MeshInstance3D in gear.values():
		part.visible=false
		part.queue_free()
	light.visible=false
	light.queue_free()
