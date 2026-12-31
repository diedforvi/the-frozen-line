extends Node3D
## Съёмный комплект «Проводника». Здесь только геометрия, освещение
## и движение. Расход места в кузове проверяется до скола в контроллере.
const F = preload("res://fleet/layout.gd")
const Parts = preload("res://fleet/templates.gd")
const Arm = preload("res://fleet/arm.gd")
const CONTROL := 1
const CRUISE := 2
const SCAN := 4
const LAMP := 8
const LIGHT := 16
const SNOW := 32
const SEATED := 64
const AUTO := 128
const CUT := 256
const SHIELD := .754
var kind:int
var skin:Material
var panel:MeshInstance3D
var bearing:MeshInstance3D
var display:Label3D
var dial:MeshInstance3D
var sensor:MeshInstance3D
var mount:MeshInstance3D
var pod:MeshInstance3D
var lamp:SpotLight3D
var shovel:MeshInstance3D
var bar:MeshInstance3D
var deployed := .0
var _mask := -1
var _number := -2
var _eye:Vector3

func _mesh(key:String, p:Vector3, parent:Node3D = self, range_end:float = 33.) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Parts.MESHES[key]
	m.material_override = skin
	m.position = p
	m.visibility_range_end = range_end
	m.visibility_range_end_margin = 1.8
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func setup(id:int,paint:Material):
	kind = id
	skin = paint
	_eye = F.EYE[id]
	var heavy := kind >= F.LYNX
	var seat := _eye+Vector3(-.277,.305,-.731) if heavy else _eye+Vector3(0,-.16,-.791)
	panel = _mesh("guide",seat,self,8.)
	panel.rotation = Vector3(.174,.183,.0) if heavy else Vector3(-.184,.0,.0)
	if heavy: panel.scale = Vector3.ONE*.875
	bearing = _mesh("compass",Vector3(-.09,.0,.061),panel,7.)
	display = Label3D.new()
	display.position = Vector3(.039,-.002,.058)
	display.font_size = 56
	display.outline_size = 0
	display.pixel_size = .00083
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	display.visibility_range_end = 5.
	panel.add_child(display)

func _build_lamp():
	var spot := _eye+Vector3(.229,.708,-.549)
	if kind < F.LYNX: spot = _eye+Vector3(.339,-.199,-.91)
	mount = _mesh("mount",spot)
	pod = _mesh("spot",spot)
	lamp = SpotLight3D.new()
	lamp.light_color = Color("fff3db")
	lamp.light_energy = 7.3
	lamp.spot_range = 68.
	lamp.spot_angle = 24.7
	lamp.spot_angle_attenuation = 1.37
	lamp.spot_attenuation = 1.13
	lamp.position.z = -.137
	lamp.shadow_enabled = false
	pod.add_child(lamp)

func _fit(mask:int,number:int):
	visible = mask & CONTROL != 0
	_mask = mask
	_number = number
	if not visible: return
	var automatic := mask & AUTO != 0
	panel.set_instance_shader_parameter(&"machinery",Vector4(float(automatic),float(mask&LIGHT!=0),.0,.0))
	display.text = "%03d"%(number+1) if automatic else "РУЧ"
	display.modulate = Color("fff0a0") if mask & CUT else (Color("95ffe5") if automatic else Color("add2d5"))
	display.visible = mask & SEATED != 0
	if mask & CRUISE and kind != F.SLED and not dial:
		dial = _mesh("cruise", F.meter(kind)+Vector3(-.079,-.024,.0698), self, 6.)
	if dial: dial.visible = mask & CRUISE != 0
	if mask & SCAN and not sensor:
		var bracket := Vector3(-.229,.633,-.762) if kind >= F.LYNX else Vector3(-.228,-.21,-.831)
		sensor = _mesh("optics",_eye+bracket)
	if sensor: sensor.visible = mask & SCAN != 0
	if mask & LAMP and not lamp: _build_lamp()
	if lamp:
		mount.visible = mask & LAMP != 0
		pod.visible = mount.visible
		lamp.visible = mask & LIGHT != 0
		pod.set_instance_shader_parameter(&"machinery",Vector4(float(lamp.visible),.0,.0,.0))
	if mask & SNOW and not shovel:
		shovel = _mesh("plow",Vector3.ZERO,self,54.)
		bar = _mesh("piston",Vector3.ZERO,self,54.)

func tick(dt:float,mask:int,number:int,speed:float,aim:Vector3,edge:float):
	if mask != _mask or number != _number: _fit(mask,number)
	if not visible: return
	var facing := global_basis.z.z
	bearing.rotation.z = atan2(global_basis.z.x,facing)
	if lamp and lamp.visible:
		# Прицельная точка общая для оптики и прожектора. Ближний свет
		# головных фар по-прежнему следует направлению корпуса.
		var to := aim-pod.global_position
		if to.length_squared()>.04 and absf(to.normalized().y)<.99999:
			pod.look_at(aim,Vector3.UP)
	if not shovel: return
	var use := (mask & SNOW) and (mask & SEATED) and absf(speed)>.08
	deployed = move_toward(deployed,1. if use else .0,dt*4.97)
	shovel.visible = deployed>.003
	bar.visible = shovel.visible
	if not shovel.visible: return
	var inward := -signf(global_position.x*facing)
	var z := _eye.z-SHIELD
	var t := smoothstep(.0,1.,deployed)
	var start := Vector3(inward*.946,.713,z+.48)
	var reach := maxf(1.63,absf(global_position.x)-edge)
	var tip := Vector3(inward*lerpf(1.024,reach,t),.418+.361*(1.-t),z)
	shovel.position = tip
	shovel.rotation = Vector3(.063,inward*.279,inward*(1.-t)*1.417)
	Arm._link(bar,start,tip+shovel.basis.z*.134)
