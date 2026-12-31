extends Node3D
## Вид от первого лица. Камера инструмента не меняет ни положение, ни угол
## обзора камеры мира. Момент физического удара задаёт игровой контроллер.

const Outfit = preload("res://hands/outfit.gd")
const HandTools = preload("res://hands/hand_tools.gd")
const Machines = preload("res://hands/machines.gd")
const Kit = preload("res://hands/accessories.gd")
const Finish = preload("res://hands/finish.gdshader")
const Discharge = preload("res://hands/discharge.gdshader")
const Grain = preload("res://hands/baked/grain.res")
const Weave = preload("res://hands/baked/weave.res")
const Wear = preload("res://hands/baked/wear.res")
const Catalog=preload("res://core/catalog.gd")
# Участок, на котором оседает срезанный снег, от обоймы до самой кромки.
const EDGE_BAND=[
	Vector2(.175,.356),Vector2(.146,.271),Vector2(.525,.804),Vector2(.286,.356),Vector2(.465,.57),
	Vector2(.147,.239),Vector2(.163,.358),Vector2(.414,.633),Vector2(.36,.66),Vector2(.183,.417)
]

const LEFT_GRIP := [
	Vector3.ZERO,Vector3.ZERO,Vector3(0,0.299,0),Vector3.ZERO,Vector3(0,0.330,0),
	Vector3(-0.248,0.072,0),Vector3(-0.242,0.183,0),Vector3(-0.217,0.250,0),
	Vector3(-0.226,0.189,0),Vector3(-0.289,0.132,0),
]
const PIVOT := [
	Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,
	Vector3(-0.124,0.447,0),Vector3(-0.121,0.344,0),Vector3(-0.106,0.654,0),
	Vector3(-0.115,0.673,0),Vector3(-0.145,0.557,0),
]
# Координаты центра хвата, направление, разворот вокруг оси.
const REST := [
	[Vector3(0.192,-0.126,-0.456),Vector3(-0.068,0.765,-0.642),-0.090],
	[Vector3(0.159,-0.116,-0.431),Vector3(-0.16,0.65,-0.75),0.12],
	[Vector3(0.147,-0.162,-0.438),Vector3(-0.59,0.137,-0.796),-0.50],
	[Vector3(0.185,-0.126,-0.454),Vector3(0.079,0.762,-0.646),-0.67],
	[Vector3(0.150,-0.168,-0.445),Vector3(-0.623,0.174,-0.762),-0.58],
	[Vector3(0.202,-0.148,-0.469),Vector3(-0.435,0.104,-0.894),0.099],
	[Vector3(0.205,-0.158,-0.472),Vector3(-0.501,0.126,-0.855),0.021],
	[Vector3(0.186,-0.152,-0.449),Vector3(-0.412,0.116,-0.901),0.12],
	[Vector3(0.197,-0.156,-0.469),Vector3(-0.464,0.092,-0.876),0.058],
	[Vector3(0.219,-0.178,-0.483),Vector3(-0.470,0.065,-0.881),0.053],
]
# Наконечник в локальных координатах, положение и глубина удара в кадре.
const CONTACT := [
	[Vector3(0,0.363,0.010),Vector3(-0.248,0.250,-0.94),-0.02,0.925],
	[Vector3(0,0.274,0.0),Vector3(-0.35,0.277,-0.914),0.0,0.860],
	[Vector3(0,0.816,0),Vector3(-0.138,0.131,-0.991),0.05,1.380],
	[Vector3(-0.216,0.304,0),Vector3(-0.073,0.794,-0.599),-0.94,0.961],
	[Vector3(-0.327,0.569,0),Vector3(-0.102,0.603,-0.790),-1.13,1.163],
	[Vector3(-0.124,0.700,0),Vector3(-0.228,0.243,-0.945),0.067,1.205],
	[Vector3(-0.121,0.834,0),Vector3(-0.214,0.222,-0.952),0.041,1.368],
	[Vector3(-0.106,0.654,0),Vector3(-0.140,0.151,-0.979),0.059,1.164],
	[Vector3(-0.115,0.673,0),Vector3(-0.173,0.183,-0.969),0.0,1.202],
	[Vector3(-0.218,0.639,0.072),Vector3(-0.153,0.18,-0.974),0.0,1.210],
]

var _vp: SubViewport
var _panel: TextureRect
var _camera: Camera3D
var _material := ShaderMaterial.new()
var _discharge:=ShaderMaterial.new()
var _held := Node3D.new()
var _body := MeshInstance3D.new()
var _gloves := [MeshInstance3D.new(), MeshInstance3D.new()]
var _sleeves := [MeshInstance3D.new(), MeshInstance3D.new()]
var _rotor := MeshInstance3D.new()
var _spin := 0.0
var _pressure:=0.
var _strap_lag:=Vector3.ZERO
var _cache := {}
var _current := -1
var _pending := 0
var _switch := 1.0
var _fast_draw:=false
var _interrupt:=false
var _stow_pose:=Transform3D.IDENTITY
# На узком экране камера берёт больший угол по вертикали. У каждого
# комплекта свой ход до выхода самой высокой точки за нижнюю кромку.
const STOW:=[.47,.35,.39,.53,.535,.44,.41,.37,.40,.38]
const DEPTH:=[.76,.66,1.17,.77,1.07,1.06,1.11,.98,1.,1.02]
var _phase := 1.0
var _duration := 0.4
var _alternate := false
var _sweep:=false
var _clock := 0.0
var _step := 0.0
var _sway := Vector2.ZERO
var _walk := 0.0
var _run := 0.0
var _air := 0.0
var _day := 1.0
var _inside:=0.
var _lamp:=0.
var _powered:=0.
var _response:=1.
var _snow:=.145
var _debris:Dictionary={}
var _wetness:=.0
var _dry_rate:=.0
var _visible := true
var inspect_item:=false
var clear_sight:=false
var work_style:=""
var sight_cut:=false
var _side_cut:=.0
var _side_rest:=.0
var _carry_low:=.0
var _mods:=Vector4i.ZERO
var _aim_on:=false
var _fittings:Array[MeshInstance3D]=[null,null,null,null,null,null]
var _fit_keys:=["","","","","",""]

func _ready() -> void:
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.handle_input_locally = false
	_vp.gui_disable_input = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_camera = Camera3D.new()
	_camera.fov = 58.0
	_camera.near = 0.025
	_camera.far = 3.5
	_vp.add_child(_camera)
	_vp.add_child(_held)
	var overlay := CanvasLayer.new()
	overlay.layer = 1
	add_child(overlay)
	_panel = TextureRect.new()
	_panel.texture = _vp.get_texture()
	# SubViewport уже умножил цвет факела и края MSAA на прозрачность.
	var compositing:=CanvasItemMaterial.new()
	compositing.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_panel.material=compositing
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(_resize)
	_resize()
	_material.shader = Finish
	_material.set_shader_parameter("hide_tex",Grain)
	_material.set_shader_parameter("weave_tex",Weave)
	_material.set_shader_parameter("wear_tex",Wear)
	_discharge.shader=Discharge
	_discharge.set_shader_parameter("noise_tex",Wear)
	_material.set_shader_parameter("daylight",_day)
	_add_part(_held,_body)
	_add_part(_held,_rotor)
	var glove := _baked("glove")
	var sleeve := _baked("sleeve")
	if glove == null:
		glove = Outfit.new().glove()
	if sleeve == null:
		sleeve = Outfit.new().sleeve()
	for i in 2:
		_add_part(_held,_gloves[i])
		_add_part(_vp,_sleeves[i])
		_gloves[i].mesh = glove
		_sleeves[i].mesh = sleeve
	equip(_pending,true)
	show_hands(_visible)

func _resize() -> void:
	var size := get_viewport().get_visible_rect().size
	if size.x > 0 and size.y > 0:
		_vp.size = Vector2i((size*minf(1.0,1080.0/size.y)).round())
		var fit := clampf(1.43*size.y/size.x,1.0,1.70)
		_camera.fov = rad_to_deg(2.0*atan(tan(deg_to_rad(29))*fit))

func _add_part(parent: Node, part: MeshInstance3D) -> void:
	parent.add_child(part)
	part.material_override = _material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Накамерная часть лебёдки и её наконечник в мире получают свет из одной
# системы координат. Выход каната остаётся на направляющей при смене FOV.
func winch_part(key:String,parent:Node=null) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=_baked("winch_"+key)
	_add_part(parent if parent!=null else _vp,part)
	return part

func winch_socket(local:Vector3,camera:Camera3D) -> Vector3:
	var d:=.376/maxf(.05,-local.z)
	var k:=d*tan(deg_to_rad(camera.fov*.5))/tan(deg_to_rad(_camera.fov*.5))
	return camera.global_transform*Vector3(local.x*k,local.y*k,local.z*d)

func equip(id: int, instant := false) -> void:
	_pending = clampi(id,0,9)
	if not is_inside_tree() or not is_instance_valid(_vp):
		return
	if _current==_pending and not instant:
		# При быстром возврате в прежнюю ячейку продолжаем с той же высоты.
		if _switch<.5:
			_switch=1.-_switch
			_interrupt=false
		return
	_fast_draw=false
	if _current<0 or instant:
		_phase=1.
		_interrupt=false
		_switch=1.
		_mount(_pending)
		pose(.0,.0,false,Vector2.ZERO,true)
	else:
		if _switch>=1.:
			_interrupt=_phase<.99
			_stow_pose=_held.transform
		_phase=1.
		_switch=minf(_switch,1.-_switch)

func _baked(key: String) -> ArrayMesh:
	var file := "res://hands/baked/"+key+".res"
	return load(file) as ArrayMesh if ResourceLoader.exists(file) else null

# Радиусы сняты с реальных мест обхвата в метрах. Справа и слева могут
# стоять разные накладки. У кирки правая ладонь попадает на витки кожи.
const SECTIONS := [
	Vector4(.01644,.01644,.0,.0),Vector4(.01932,.01852,.0,.0),
	Vector4(.0203,.0203,.01887,.01887),Vector4(.01964,.01948,.0,.0),
	Vector4(.02304,.02143,.01891,.01721),
	Vector4(.0189,.0189,.0189,.0189),Vector4(.0189,.0189,.0189,.0189),
	Vector4(.0189,.0189,.0189,.0189),Vector4(.0189,.0189,.0189,.0189),
	Vector4(.0189,.0189,.0189,.0189),
]
const PRESSURE:=[.18,.27,.39,.33,.41,.42,.38,.28,.33,.45]

static func grip_form(id:int,side:int) -> Vector4:
	if side==0:
		match id:
			0:return Vector4(-.0112,-.0112,.0,.0)
			2:return Vector4(-.0119,-.0119,.0,.0)
	return Vector4.ZERO

# Оба запястья находятся в системе координат инструмента даже в момент
# отдачи. Подушечки приминаются волной от замаха к контакту и расправляются
# после инерционного участка. Механический привод держим нажатым дольше.
func _squeeze(phase:float) -> void:
	var profile:Vector4=SECTIONS[_current]
	var hold:float=WINDUP[_current][3] if _current>=5 else .41
	var load_up:=smoothstep(.0,.33,phase)*(1.-smoothstep(hold,.94,phase))
	var buckle:=smoothstep(.24,.4,phase)*(1.-smoothstep(.4,.60,phase))
	var rest:float=PRESSURE[_current]
	var pickup:=.18*smoothstep(.57,.72,_switch)*(1.-smoothstep(.72,1.,_switch))
	var force:=lerpf(rest,1.,clampf(.75*load_up+.25*buckle+pickup,.0,1.))
	Outfit.fit(_gloves[0],profile.x,.0,force,profile.y)
	if _gloves[1].visible:
		var brace:=lerpf(rest*.8,.97,.56*load_up+.44*buckle)
		Outfit.fit(_gloves[1],profile.z,.0,brace,profile.w)

func _forearm(i:int,relative:Transform3D) -> void:
	var hand:Transform3D=relative*_gloves[i].transform
	var wrist:=hand*Outfit.WRIST
	# Локоть уходит в сторону от оси черенка. В противном случае при
	# перекате тяжёлой кирки её пятка может оказаться внутри манжеты.
	var radial:=hand.basis*Vector3(Outfit.WRIST.x,.0,Outfit.WRIST.z).normalized()
	var elbow:=Vector3(.504 if i==0 else -.486,minf(-.393,wrist.y-.089),-.135)
	var down:=(elbow-wrist).normalized()
	var along:=down.slide(radial)
	# У ледоруба выступает боковое стальное кольцо темляка.
	var limit:=.23 if _current in [0,1] else (.59 if _current==3 else .49)
	if down.dot(radial)<limit:
		if along.length_squared()<.0001:along=-hand.basis.y
		down=along.normalized()*sqrt(1.-limit*limit)+radial*limit
	var top:=Vector3(.0,1.,.6).slide(down)
	if top.length_squared()<.0001:top=hand.basis.x.slide(down)
	var z:=top.normalized()
	var cuff:=Basis(down.cross(z),down,z)
	# Поперечник манжеты меньше обхвата ладони. При вытянутой руке
	# не растягиваем резинку и пряжку вместе с расстоянием до локтя.
	cuff.x*=.84
	cuff.z*=.84
	cuff.y*=clampf(wrist.distance_to(elbow)/.39,.84,1.08)
	_sleeves[i].transform=Transform3D(cuff,wrist)

func _mount(id: int) -> void:
	if not _cache.has(id):
		var body := _baked("body%d"%id)
		var rotor := _baked("motion%d"%id) if id>=5 else null
		if body == null:
			body = HandTools.new().build(id) if id<5 else Machines.new().machine(id,LEFT_GRIP[id],PIVOT[id])
		if id >= 5 and rotor == null:
			rotor = Machines.new().motion(id)
		_cache[id] = [body,rotor]
	_current = id
	_material.set_shader_parameter("edge_band",EDGE_BAND[id])
	_body.mesh = _cache[id][0]
	_rotor.mesh = _cache[id][1]
	_rotor.material_override=_discharge if id in [7,8] else _material
	_discharge.set_shader_parameter("acoustic",id==8)
	_rotor.position = PIVOT[id]
	_spin = 0.0
	_pressure=0.
	_gloves[1].visible=LEFT_GRIP[id]!=Vector3.ZERO
	_sleeves[1].visible=_gloves[1].visible
	# Угол разворота кисти относительно рукоятки. У передней левой
	# опоры большой палец с другой стороны, но ось ручки та же.
	var angles:=[
		[.17,.0],[.30,.0],[.90,-.47],[.85,.0],[.87,-.42],
		[.26,-.53],[.39,-.88],[.17,-.98],[.27,-.82],[.36,-.68],
	]
	for i in 2:
		var frame:=grip_frame(id,i)
		var turn:=Basis(Vector3.UP,angles[id][i])
		if i==1:turn=turn*Basis.FLIP_X
		var axis:=turn.transposed()*Vector3.RIGHT
		_gloves[i].transform=frame*Transform3D(turn,Vector3.ZERO)
		_gloves[i].set_instance_shader_parameter(&"palm_axis",Vector2(axis.x,axis.z))
		_gloves[i].set_instance_shader_parameter(&"palm_form",grip_form(id,i))
		_material.set_shader_parameter("primary_axis" if i==0 else "second_axis",frame.basis.y)
		_material.set_shader_parameter("primary_grip" if i==0 else "second_grip",frame.origin if _gloves[i].visible else Vector3(.0,9.,.0))
	_sync_fittings()

static func grip_frame(id:int,side:int) -> Transform3D:
	if id>=5:return Machines.handle(id,LEFT_GRIP[id],side)
	return Transform3D(Basis.IDENTITY,LEFT_GRIP[id] if side==1 else Vector3.ZERO)

func sync_mods(sharp:int,gloves:int,aim:int,frost:int,aim_on:=true) -> void:
	var levels:=Vector4i(clampi(sharp,0,3),clampi(gloves,0,3),clampi(aim,0,1),clampi(frost,0,2))
	var on:bool=aim_on and levels.z>0
	if _mods==levels and on==_aim_on: return
	_mods=levels
	_aim_on=on
	if _current>=0 and is_instance_valid(_vp): _sync_fittings()

func _sync_fittings() -> void:
	_material.set_shader_parameter("sight",float(_aim_on))
	_material.set_shader_parameter("grip_enabled",float(_current<=5))
	_wetness=1. if _current==7 else (.39*_mods.w if _current in [1,2] else .0)
	_dry_rate=.24+_wetness*.87
	_material.set_shader_parameter("warmth",_wetness)
	_apply_debris(true)
	for i in _fittings.size():
		var slot:=Kit.BRACE if i==5 else i
		var tier:=_mods.y if slot==Kit.CLAMP else _mods[slot]
		if i==5 and not _gloves[1].visible: tier=0
		var key:=Kit.key(slot,_current,tier)
		if _fit_keys[i]==key: continue
		var fitting:=_fittings[i]
		if key.is_empty():
			if is_instance_valid(fitting):
				fitting.visible=false
				fitting.mesh=null
		else:
			if not _cache.has(key):
				var part:=_baked(key)
				if not part: part=Kit.new().construct(slot,_current,tier)
				_cache[key]=part
			if not is_instance_valid(fitting):
				fitting=MeshInstance3D.new()
				var holder:Node=_held
				if slot==Kit.BRACE: holder=_sleeves[1 if i==5 else 0]
				_add_part(holder,fitting)
				_fittings[i]=fitting
			if slot==Kit.CLAMP:fitting.transform=grip_frame(_current,0)
			fitting.mesh=_cache[key]
			fitting.visible=true
		_fit_keys[i]=key

func show_hands(value: bool) -> void:
	var returning:=value and not _visible
	_visible = value
	if returning and _current>=0 and is_instance_valid(_vp):
		# При посадке и в меню игрок отменяет удар. Не доигрываем
		# незавершённый ход в воздухе и не показываем старую кисть
		# после выбора другой модели в магазине.
		_phase=1.
		_switch=1.
		_fast_draw=false
		_interrupt=false
		if _current!=_pending:_mount(_pending)
		pose(.0,.0,false,Vector2.ZERO,true)
	if value and _vp and get_viewport():
		_vp.msaa_3d=Viewport.MSAA_4X if get_viewport().msaa_3d>=Viewport.MSAA_4X else Viewport.MSAA_2X
	if is_instance_valid(_panel):
		_panel.visible = value
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if value else SubViewport.UPDATE_DISABLED

func _to_view() -> Basis:
	var node:=get_parent() as Node3D
	return node.global_basis.orthonormalized().transposed() if node else Basis.IDENTITY

func set_light(daylight: float, air=null, inside:=false, lamp:=false, powered:=false) -> void:
	_day = clampf(daylight,0.0,1.0)
	if _material.shader==null: return
	_material.set_shader_parameter("daylight",_day)
	_inside=lerpf(_inside,1. if inside else 0.,_response)
	_lamp=lerpf(_lamp,1. if lamp else 0.,minf(1.,_response*3.1))
	_powered=lerpf(_powered,1. if inside and powered else 0.,_response)
	_material.set_shader_parameter("indoors",_inside)
	_material.set_shader_parameter("lantern",_lamp)
	_material.set_shader_parameter("car_light",_powered)
	if air!=null:
		var sky:=_to_view()
		var sun:Color=air.sun.light_color.srgb_to_linear()*float(air.sun.light_energy)
		var ambient:Color=air.env.ambient_light_color.srgb_to_linear()*float(air.env.ambient_light_energy)
		_material.set_shader_parameter("zenith",sky.y)
		_material.set_shader_parameter("sunlight",sky*air.sun.global_basis.z)
		_material.set_shader_parameter("direct_energy",Vector3(sun.r,sun.g,sun.b))
		_material.set_shader_parameter("ambient_energy",Vector3(ambient.r,ambient.g,ambient.b))
		_material.set_shader_parameter("snow",clampf(_snow+air.wind*.24,0.,.86))
	else:
		_material.set_shader_parameter("direct_energy",Vector3(.17,.24,.42).lerp(Vector3(1.38,1.18,.92),_day))
		_material.set_shader_parameter("ambient_energy",Vector3(.07,.12,.27).lerp(Vector3(.38,.57,.80),_day))

func strike(seconds: float, alternate := false, along_ramp:=false) -> void:
	_alternate = alternate
	if _switch<1.:
		# Быстрый первый удар сохраняет темп и приподнимает новый комплект
		# из-за кромки кадра. Зубило и руки появляются одновременно.
		_fast_draw=true
		_interrupt=false
		if _pending!=_current:
			_mount(_pending)
			_switch=.5
			pose(.0,.0,false,Vector2.ZERO,true)
	_sweep=along_ramp and _alternate and _current==0
	_duration = maxf(0.04,seconds)
	_phase = 0.0

func impact(kg:float,hit_kind:int) -> void:
	# Остатки попадают на кромку после подтверждения фактического скола.
	# Промах лишь запускает движение руки. Убранный инструмент тоже высыхает.
	if kg<=.0001 or _current<0: return
	var index:=clampi(hit_kind,0,Catalog.TINT.size()-1)
	var fresh:=.24+minf(.30,.067*log(1.+kg))
	if index==1: fresh*=1.24
	var amount:=clampf(fresh+_coverage(),.0,.95)
	var hue:=Color.hex(Catalog.TINT[index]).srgb_to_linear()
	hue=Color(.81,.914,.98).lerp(hue,.43)
	_debris[_current]=[amount,_clock,Vector3(hue.r,hue.g,hue.b)]
	_snow=minf(.59,_snow+fresh*.41)
	_apply_debris(true)

func _coverage() -> float:
	if not _debris.has(_current): return 0.
	var stain:Array=_debris[_current]
	return stain[0]*exp(-_dry_rate*maxf(0.,_clock-stain[1]))

func _apply_debris(refresh:=false) -> void:
	var amount:=_coverage()
	if amount<.007:
		if _debris.erase(_current) or refresh: _material.set_shader_parameter("coverage",0.)
		return
	if refresh: _material.set_shader_parameter("ice_tint",_debris[_current][2])
	_material.set_shader_parameter("coverage",amount)

func _aim(direction: Vector3, roll: float) -> Basis:
	var axis := direction.normalized()
	var right := axis.cross(Vector3.UP).normalized()
	return Basis(right,axis,right.cross(axis)) * Basis(Vector3.UP,roll)

# Опорные точки замаха — смещение локтя, поворот в радианах,
# вершина замаха, конец рабочего хода, момент начала плавного возврата.
const WINDUP := [
	[Vector3(0.018,0.032,0.039),Vector3(0.24,-0.068,-0.046),0.18,0.40,0.48],
	[Vector3(-0.018,0.063,0.020),Vector3(0.060,-0.10,-0.16),0.13,0.42,0.63],
	[Vector3(0.018,-0.015,0.028),Vector3(-0.074,0.122,0.109),0.19,0.42,0.57],
	[Vector3(0.048,0.071,0.036),Vector3(0.43,-0.12,0.042),0.21,0.40,0.51],
	[Vector3(0.030,0.066,0.008),Vector3(0.42,-0.273,-0.057),0.205,0.40,0.56],
	[Vector3(-0.003,-0.014,0.019),Vector3(-0.02,-0.019,0.045),0.08,0.71,0.71],
	[Vector3(0.005,-0.011,0.014),Vector3(0.0,0.045,-0.12),0.105,0.62,0.66],
	[Vector3(0.012,0.009,0.004),Vector3(0.024,-0.056,0.070),0.10,0.67,0.67],
	[Vector3(0.010,0.013,0.026),Vector3(0.035,-0.079,-0.036),0.145,0.40,0.54],
	[Vector3(0.022,-0.018,0.018),Vector3(-0.091,0.021,0.049),0.155,0.61,0.67],
]

func _grip_pose(id: int) -> Transform3D:
	var rest: Array = REST[id]
	var base := Transform3D(_aim(rest[1],rest[2]),rest[0])
	if _phase >= 1.0:
		return base
	var contact: Array = CONTACT[id]
	var direction: Vector3 = contact[1]
	var roll: float = contact[2]
	var offset := Vector3.ZERO
	var tip: Vector3 = contact[0]
	var spec: Array = WINDUP[id]
	if _alternate:
		match id:
			0:
				direction = Vector3(-.44,.095,-.893) if _sweep else Vector3(-.39,.362,-.85)
				tip.x = -0.043
				roll = -1.23 if _sweep else -.48
				if _sweep: spec=[Vector3(.048,-.026,.018),Vector3(-.04,-.05,-.13),.154,.40,.65]
			1:
				roll = -1.32
			2:
				roll = -0.29
				direction = Vector3(-0.302,0.132,-0.94)
			3:
				direction = Vector3(-.082,.554,-.828)
				roll = -1.19
				spec=[Vector3(.044,.109,.012),Vector3(.48,-.17,.23),.187,.40,.62]
			4:
				direction = Vector3(-0.115,0.393,-0.912)
				roll = -0.664
			5:
				direction=Vector3(-.29,.307,-.906)
				roll = -.41
				spec=[Vector3(.011,.026,.037),Vector3(.04,-.045,.1),.124,.69,.69]
			6:
				direction=Vector3(-.21,.297,-.933)
				roll = -.29
				spec=[Vector3(-.041,.014,.025),Vector3(.03,.095,-.22),.16,.68,.71]
			7:
				roll = -0.17
			8:
				roll = 0.22
				if work_style=="echo":
					roll=-.067
					spec=[Vector3(.007,.032,.066),Vector3(-.052,.035,-.086),.18,.52,.62]
			9:
				roll = .27
				direction = Vector3(-.208,.195,-.959)
				spec=[Vector3(-.018,.032,.01),Vector3(-.07,.06,-.12),.154,.643,.68]
				if work_style=="rotor":
					roll=-.08
					direction=Vector3(-.135,.098,-.987)
					spec=[Vector3(.016,-.025,.054),Vector3(.067,.041,.09),.195,.634,.66]
	if id == 7:
		offset = Vector3(0.066,-0.070,0)
	if id == 8:
		offset = Vector3(0.040,-0.084,0)
	var orientation := _aim(direction,roll)
	var hit := Transform3D(orientation,offset+Vector3(0,0,-contact[3])-orientation*tip)
	if _phase <= 0.4:
		var pull := base
		pull.origin += spec[0]
		pull.basis = Basis.from_euler(spec[1])*pull.basis
		if _alternate:
			if id == 4:
				pull = Transform3D(_aim(Vector3(-0.809,-0.001,-0.581),-0.301),Vector3(0.09,-0.155,-0.424))
			elif id == 3:
				pull.basis=Basis(Vector3.FORWARD,-.19)*pull.basis
			elif id == 0:
				if _sweep: pull.basis=pull.basis*Basis(Vector3.UP,-.91)
				else: pull=base.interpolate_with(pull,.48)
			elif id == 1:
				pull.basis = pull.basis*Basis(Vector3.UP,-0.52)
			elif id == 9:
				pull.origin.y += .041
		if _phase < spec[2]:
			return base.interpolate_with(pull,smoothstep(0.0,spec[2],_phase))
		var t: float = (_phase-spec[2])/(0.4-spec[2])
		return pull.interpolate_with(hit,pow(t,1.66) if id<5 else smoothstep(0.0,1.0,t))
	var back := hit.interpolate_with(base,smoothstep(spec[4],1.0,_phase))
	var follow := smoothstep(spec[3],spec[4],_phase)*(1.0-smoothstep(spec[4],1.0,_phase)) if spec[4]>spec[3] else 0.0
	var recoil := sin(PI*clampf((_phase-0.4)/0.22,0.0,1.0))
	var buzz := smoothstep(0.4,0.44,_phase)*(1.0-smoothstep(spec[3],0.87,_phase))
	match id:
		0:
			if _sweep:
				# Кромка идёт по горизонтали вдоль порожка, затем запястье
				# выворачивается наружу и совок возвращается обычным хватом.
				back.origin+=Vector3(-.214,-.017,.041)*follow
				back.basis=Basis(Vector3.UP,.085*follow)*back.basis
			elif _alternate:
				back.origin+=Vector3(.031,-.018,.036)*recoil
				back.basis=back.basis*Basis(Vector3.UP,-.24*follow)
			else:
				back.origin += Vector3(0,.012,.026)*recoil
				back.basis = Basis(Vector3.RIGHT,.14*follow)*back.basis
		1:
			back.origin += (Vector3(.026,-.135,.045) if _alternate else Vector3(-.126,-.035,.053))*follow
			back.basis = Basis(Vector3.FORWARD,(.048 if _alternate else .19)*follow)*back.basis
		2:
			back.origin += (Vector3(.126,-.019,.032) if _alternate else Vector3(-.035,.066,.049))*follow
			var scoop:=Vector3(.01,-.032,-.034) if _alternate else Vector3(.149,.061,.247)
			back.basis=Basis.from_euler(scoop*follow)*back.basis
		3:
			if _alternate:
				back.origin+=Vector3(.024,-.116,.047)*follow+Vector3.BACK*(.018*recoil)
				back.basis=Basis(Vector3.RIGHT,-.097*follow)*back.basis
			else:
				back.origin += Vector3(-.025,-.018,.045)*recoil
				back.basis = Basis(Vector3.UP,.11*follow)*back.basis
		4:
			back.origin += (Vector3(-.112,.014,.024) if _alternate else Vector3(-.021,-.026,.017))*follow+Vector3.BACK*.042*recoil
			back.basis = Basis(Vector3.UP if _alternate else Vector3.RIGHT,(.12 if _alternate else -.126)*follow)*back.basis
		5:
			var rhythm:=(_phase-.4)*TAU*(5. if _alternate else 7.)
			if _alternate:
				var plant:=smoothstep(.4,.60,_phase)*(1.-smoothstep(.69,.85,_phase))
				back.origin+=Vector3(-.105,-.027,.023)*plant
				back.basis=Basis(Vector3.FORWARD,.35*plant)*back.basis
			back.origin+=Vector3(.004*sin(rhythm),.003*cos(rhythm),.017*absf(sin(.5*rhythm)))*buzz
		6:
			back.origin += Vector3.FORWARD*(.031 if _alternate else .071)*buzz
			if _alternate:
				var orbit:=(_phase-.4)*TAU*2.35
				back.origin+=Vector3(-sin(orbit)*.074,cos(orbit)*.049,0.)*buzz
				back.basis=Basis(Vector3.FORWARD,.19*sin(orbit)*buzz)*back.basis
			else:
				back.basis = Basis(Vector3.FORWARD,.081*buzz)*back.basis
		7:
			back.origin += Vector3(0,0.0015*sin(_clock*48.0),0.012)*buzz
			var slide:=smoothstep(.4,.58,_phase)*(1.-smoothstep(.69,.88,_phase))
			back.origin+=(Vector3(-.095,.015,.0) if _alternate else Vector3(.032,-.049,.0))*slide
		8:
			if _alternate and work_style=="echo":
				var rebound:=sin((_phase-.4)*TAU*7.7)
				back.origin+=Vector3(.011*rebound,.0,.108)*recoil
				back.basis=Basis(Vector3.FORWARD,.067*rebound*recoil)*back.basis
			else:
				back.origin += (Vector3(.045,.004,.079) if _alternate else Vector3(.006,.010,.063))*recoil
			back.basis = Basis(Vector3.RIGHT,.062*recoil)*back.basis
		9:
			var milling:=smoothstep(.4,.65,_phase)*(1.-smoothstep(.68,.92,_phase))
			back.origin+=Vector3(.006*sin(_clock*52.),.004*sin(_clock*57.),.012*absf(sin(_clock*93.)))*buzz
			if _alternate and work_style=="rotor":
				back.origin+=Vector3(.035,-.058,-.125)*milling
				back.basis=Basis(Vector3.RIGHT,-.074*milling)*back.basis
			elif _alternate:
				back.origin+=Vector3(-.059,.101,.027)*milling
				back.basis=Basis(Vector3.RIGHT,.146*milling)*back.basis
			else:
				back.origin+=Vector3(.116,-.013,.003)*milling
	return back

func _drive(delta: float) -> void:
	var id := _current
	var active := smoothstep(0.08,0.38,_phase)*(1.0-smoothstep(0.67,0.94,_phase))
	_material.set_shader_parameter("charge",active if id>=5 else 0.0)
	var spread:=smoothstep(.085,.295,_phase)*(1.-smoothstep(.735,.925,_phase))
	_material.set_shader_parameter("spread",spread if id>=5 and _alternate else .0)
	if _mods!=Vector4i.ZERO:
		_material.set_shader_parameter("impulse",active)
	if id==6: _material.set_shader_parameter("fan_angle",_spin*2.)
	if id==7:
		_pressure=lerpf(_pressure,active,1.-exp(-delta*(14. if active>_pressure else 4.9)))
		_material.set_shader_parameter("gauge",_pressure*(1.+.037*sin(_clock*68.)))
	if id==8: _material.set_shader_parameter("scope",fposmod(_clock*14.,TAU))
	_rotor.visible = id>=5
	if id<5:
		return
	var t := Transform3D(Basis.IDENTITY,PIVOT[id])
	match id:
		5:
			t.origin.y += (cos((_phase-.4)*TAU*(5. if _alternate else 7.))-1.)*(.023 if _alternate else .015)*active
		6:
			_spin = fmod(_spin+delta*(17. if _alternate else 25.)*active,TAU)
			t.basis = Basis(Vector3.UP,_spin)
		7,8:
			var start := 0.28 if id==7 else 0.27
			var finish := 0.74 if id==7 else 0.65
			_rotor.visible = _phase>start and _phase<finish
			if _rotor.visible:
				var u := clampf((_phase-start)/(finish-start),0.0,1.0)
				_discharge.set_shader_parameter("age",u)
				_discharge.set_shader_parameter("light",_day)
				_discharge.set_shader_parameter("time_in_shot",fposmod(_clock,128.))
				var target := Vector3(0,0,-2.36)
				if id==7:
					var sweep := clampf((_phase-0.4)*1.6,-0.12,0.38)
					target += (Vector3.LEFT if _alternate else Vector3.DOWN)*sweep
				var axis: Vector3 = _held.transform.affine_inverse()*target-PIVOT[id]
				var axial := _aim(axis,_clock*14.0)
				var energy := minf(1.0,u*6.0)*minf(1.0,(1.0-u)*7.0)
				if id==7:
					var width := energy*(0.89+0.12*sin(78.0*_clock))
					t.basis = axial.scaled_local(Vector3(width,axis.length()*energy,width))
				else:
					# К контакту кольцо долетает до прицела. Во время отдачи
					# оно расходится по поверхности независимо от корпуса.
					var travel := smoothstep(start,0.4,_phase)
					target.z -= 0.39*smoothstep(0.4,finish,_phase)
					var inverse := _held.transform.affine_inverse()
					t.origin = PIVOT[id].lerp(inverse*target,travel)
					var normal := (_held.basis*axis).normalized()
					var right := Vector3.RIGHT.slide(normal).normalized()
					var plane := Basis(right,normal,right.cross(normal))
					if _alternate and work_style!="echo":
						plane = plane.scaled_local(Vector3(1.70,1.0,0.39))
					t.basis = inverse.basis*plane*(0.45+u*2.15)
		9:
			var rate:=24. if work_style=="rotor" else (19. if _alternate else 14.)
			_spin = fmod(_spin-delta*rate*active,TAU)
			t.basis = Basis(Vector3.RIGHT,_spin)
	_rotor.transform = t

func pose(delta: float, walk: float, run: bool, look: Vector2, grounded: bool) -> void:
	if _current<0 or not _visible:
		return
	_clock += delta
	_response=1.-exp(-delta*7.9) if delta>0. else 1.
	_snow=lerpf(_snow,.145,1.-exp(-delta*.31))
	_step += delta*(11.2 if run else 8.6)
	_walk = lerpf(_walk,walk if grounded else 0.0,1.0-exp(-12.0*delta))
	_run = lerpf(_run,walk if run and grounded else 0.0,1.0-exp(-9.0*delta))
	_air = lerpf(_air,0.0 if grounded else 1.0,1.0-exp(-11.0*delta))
	_sway = (_sway+Vector2(-look.x,look.y)*0.00024).limit_length(0.026)*exp(-9.0*delta)
	var next_phase := minf(1.0,_phase+delta/_duration)
	# Число вроде 0,16 / 0,40 округляется чуть ниже 0,4. Повторный захват
	# такой точки на следующем такте задержал бы рабочий ход на один кадр.
	if absf(next_phase-.4)<.0000001: next_phase=.4
	# Длительности редко кратны шагу физики. На такте Mining.contact
	# показываем точку касания, сохраняя исходный темп для остальных кадров.
	_phase = 0.4 if _phase<0.4 and next_phase>=0.4 else next_phase
	if _debris.has(_current): _apply_debris()
	if _switch<1.:
		var take:=minf(.32,_duration*.68) if _fast_draw else .32
		_switch=minf(1.,_switch+delta/take)
		if _fast_draw and _phase>=.4:_switch=1.
	if _pending!=_current and _switch>=.5:
		_mount(_pending)
		_interrupt=false
	var relative:=_grip_pose(_current)
	if _interrupt and _switch<.5:
		relative=_stow_pose.interpolate_with(relative,smoothstep(.0,.48,_switch))
	var lower:=pow(maxf(.0,sin(PI*_switch)),1.78)
	var control := smoothstep(0.0,0.23,absf(_phase-0.4))
	var bob := Vector3(0.010*sin(_step),-0.0065*cos(_step*2.0),0.004*cos(_step))*_walk
	var carry := Vector3(_sway.x+sin(1.19*_clock)*0.0016,_sway.y+sin(1.86*_clock)*0.0021-_air*0.016,0)
	relative.origin += control*(bob+carry+Vector3(0.022,-0.041,0.021)*_run)
	var tilt:=.4 if _current<4 else .27
	var margin:=maxf(.0,tan(deg_to_rad(_camera.fov*.5))-.554)
	var travel:float=STOW[_current]+DEPTH[_current]*margin+.054
	relative.origin+=Vector3(.034,-travel,.033)*lower
	relative.basis=Basis(Vector3.RIGHT,-.19*_run*control-tilt*lower)*relative.basis
	# Освобождаем обзор предмета на расстоянии вытянутой руки.
	# При ударе убираем поправку, чтобы точка касания совпала с прицелом.
	_carry_low=lerpf(_carry_low,1. if inspect_item else .0,1.-exp(-delta*10.4))
	var dip:float=_carry_low*control
	relative.origin+=Vector3(.028,-.138,.004)*dip
	relative.basis=Basis(Vector3.RIGHT,-.165*dip)*relative.basis
	# Отводим кисть от отмеченного выступа. На контакте с поверхностью
	# поправка исчезает вместе с покачиванием.
	_side_rest=lerpf(_side_rest,1. if clear_sight else .0,1.-exp(-delta*9.))
	var give_way:=Vector3(.178,-.161,.0) if _current==1 else Vector3(.118,-.105,.0)
	relative.origin+=give_way*(_side_rest*control)
	# На крыше раскрываем коридор обзора от края секции до кузова.
	_side_cut=lerpf(_side_cut,1. if sight_cut and _current==9 else .0,1.-exp(-delta*11.))
	if _current==9:
		var carry_cut:=_side_cut*control
		relative.origin+=Vector3(.159,-.103,.026)*carry_cut
		relative.basis=Basis(Vector3.RIGHT,-.093*carry_cut)*relative.basis
	_held.transform = relative
	_drive(delta)
	_squeeze(_phase)
	_phase = next_phase
	for i in 2:
		if _gloves[i].visible:_forearm(i,relative)
	if _current in [1,3]: _strap_motion(delta)

func _strap_motion(delta:float) -> void:
	# Упругий участок шнура движется с небольшой задержкой. Его концы всегда
	# закреплены на том же кольце рукоятки и на внешней скобе запястья.
	var socket:Vector3=HandTools.SOCKETS[_current]
	var link:Vector3=_held.transform.affine_inverse()*(_sleeves[0].transform*Vector3(.033,.0245,.048))
	var gravity:=_to_view()*Vector3.DOWN
	var sweep:=sin(TAU*_phase)*.047+sin(_step)*_walk*.014
	var offset:=gravity*.062+Vector3(-.011+sweep,.0,.029)+Vector3(_sway.x,_sway.y,.0)
	_strap_lag=_strap_lag.lerp(offset,1.-exp(-delta*14.)) if delta>0. else offset
	var sag:=_held.basis.transposed()*_strap_lag
	# Обе скобы выступают над тканью. Шнур сначала отходит от манжеты
	# по внешней нормали, даже когда рукоятка оказывается за запястьем.
	var outward:Vector3=_held.basis.transposed()*(_sleeves[0].basis*Vector3(.55,.0,.84)).normalized()
	var takeoff:=outward.dot(socket-link+4.*sag)
	if takeoff<.14: sag+=outward*(.14-takeoff)*.25
	var normal:=(link-socket).cross(sag).normalized()
	if normal.is_zero_approx(): normal=Vector3.UP
	_material.set_shader_parameter("cord_socket",socket)
	_material.set_shader_parameter("cord_clip",link)
	_material.set_shader_parameter("cord_sag",sag)
	_material.set_shader_parameter("cord_normal",normal)
