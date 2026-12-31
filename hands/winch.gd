extends MeshInstance3D
## Физическая точка на льду, вращающийся барабан и трос в координатах мира.
const Weave=preload("res://hands/rope.gdshader")
const SOCKET=Vector3(0.,.047,-.045)
var clock_s:=0.
var endpoint:=Vector3.ZERO
var origin:=Vector3.ZERO
var _frame:MeshInstance3D
var _drum:MeshInstance3D
var _ratchet:MeshInstance3D
var _claw:MeshInstance3D
var _shoe:MeshInstance3D
var _chisel:MeshInstance3D
var _guide:MeshInstance3D
var _skin:=ShaderMaterial.new()
var _last:=.0
var _wind:=.0
var _strike:=.0
var _side:=.0
var _bite:=false

func setup() -> void:
	name="Трос лебёдки"
	top_level=true
	visible=false
	var shape:=CylinderMesh.new()
	shape.top_radius=.0063
	shape.bottom_radius=.0063
	shape.height=1.
	shape.radial_segments=10
	shape.rings=52
	mesh=shape
	extra_cull_margin=50.
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_skin.shader=Weave
	material_override=_skin
	visibility_changed.connect(_refresh)

func _mount(hands) -> void:
	_frame=hands.winch_part("frame")
	_drum=hands.winch_part("drum",_frame)
	_ratchet=hands.winch_part("pawl",_frame)
	_claw=hands.winch_part("claw",self)
	_claw.top_level=true
	_shoe=hands.winch_part("shoe",_claw)
	_chisel=hands.winch_part("chisel",_claw)
	_guide=hands.winch_part("fairlead",self)
	_guide.top_level=true
	_refresh()

func retract() -> void:
	_last=.0
	_strike=.0
	_bite=false
	visible=false

func _refresh() -> void:
	if is_instance_valid(_frame):_frame.visible=is_visible_in_tree()

func _facing(heading:Vector3) -> Basis:
	if heading.length_squared()<.000001:return Basis.IDENTITY
	return Basis.looking_at(heading,Vector3.UP if absf(heading.y)<.98 else Vector3.RIGHT)

# Барабан крепится к левой плечевой лямке, руки держат инструмент.
# Собственная точка подвеса оставляет передней кисти место для замаха.
static func mount_frame(side:float,sway:float=.0,recoil:float=.0) -> Transform3D:
	var rot:=Basis.from_euler(Vector3(-.21-.24*recoil,.046,.054+sway*3.))
	var pos:=Vector3(-.292+sway-.044*side,-.13+.027*side-sway-recoil,-.548+.36*recoil)
	# Компактный барабан на груди ближе кисти даже в начале замаха.
	# Угол на экране и мировая линия до анкера от этого не зависят.
	const HARNESS=.46
	return Transform3D(rot.scaled(Vector3.ONE*HARNESS),pos*HARNESS)

func tick(player,tip:Vector3,normal:Vector3,flight:float,metal:bool,hanging:bool,dt:float) -> void:
	if not _frame:_mount(player.hands)
	clock_s+=dt
	var latched:=flight>=.999
	if latched and not _bite:_strike=1.
	_bite=latched
	_strike=move_toward(_strike,0.,dt*5.2)
	var running:=1. if latched and not hanging else .0
	var shake:float=running if player.prefs.opts.motion else .0
	var recoil:float=.026*(1.-flight)+.012*_strike
	var sway:float=.0016*shake*sin(clock_s*38.)
	# Широким инструментам оставляем место для левой перчатки.
	var double_grip:bool=player.run.d.tool==2 or player.run.d.tool>=4
	_side=move_toward(_side,1. if double_grip else .0,6.*dt)
	_frame.transform=mount_frame(smoothstep(.0,1.,_side),sway,recoil)
	_ratchet.visible=player.run.enabled("hook_brake")
	_ratchet.rotation.x=.0 if hanging else -.22
	origin=player.hands.winch_socket(_frame.transform*SOCKET,player.camera)
	var flight_dir:Vector3=origin.direction_to(tip)
	var aim:=_facing(-normal if latched else flight_dir)
	var base:=origin.lerp(tip,flight)
	var shift:=.0 if latched else .023*sin(flight*PI)
	_claw.global_transform=Transform3D(aim,base+aim.z*shift)
	_shoe.visible=metal
	_chisel.visible=player.run.enabled("hook_hammer")
	_chisel.position.z=.017*_strike
	_chisel.rotation.z=clock_s*17. if not latched else .0
	endpoint=_claw.global_transform*Vector3(.0,.0,.10)
	var diff:=endpoint-origin
	var length:=diff.length()
	visible=length>.034
	if not visible:return
	var orientation:=Basis(Quaternion(Vector3.UP,diff/length))
	global_transform=Transform3D(orientation,origin)
	_guide.global_transform=Transform3D(_facing(diff/length),endpoint)
	_skin.set_shader_parameter("down",orientation.inverse()*Vector3.DOWN)
	_skin.set_shader_parameter("span",length)
	_skin.set_shader_parameter("bow",minf(.30,length*(.006 if latched else .036)))
	_skin.set_shader_parameter("pulse",maxf(running,_strike))
	_skin.set_shader_parameter("clock_s",clock_s)
	# На большой скорости видим вращение барабана в пределах частоты кадров.
	if _last>.0:_wind+=clampf((length-_last)/.032,-1.2,1.2)
	_drum.rotation.x=_wind
	_last=length
