extends Node3D
## Два пакета на сцену игрока. Разметка и крошка не участвуют
## в расчёте груза. Игровая масса проходит единожды, в момент контакта.
const C=preload("res://core/catalog.gd")
const F=preload("res://fleet/layout.gd")
const Shards=preload("res://ice/shards.gd")
const CUT_ICE=preload("res://hands/cut_ice.gdshader")
const SIGNAL=preload("res://hands/tool_signal.gdshader")
const PHASE=Color(.086,.905,.87)
const ARROW=Color(1.,.564,.081)
const COLD=Color(.40,.81,1.)
const MARKS=104
const CHIPS=248
const GRAVITY=18.

class Chip:
	var origin:Vector3
	var velocity:Vector3
	var spin:Vector3
	var size:Vector3
	var colour:Color
	var phase:Color
	var time:float
	var duration:float

var _camera:Camera3D
var _aim:Dictionary={}
var _marks:MultiMesh
var _used:int
var _chips:MultiMesh
var _flight:Array[Chip]=[]
var _bursts:Array[Dictionary]=[]
var _clock:=.0
var _rng:=RandomNumberGenerator.new()

func _packet(mesh:Mesh,count:int,coating:Material=null) -> MultiMesh:
	var packet:=MultiMesh.new()
	packet.transform_format=MultiMesh.TRANSFORM_3D
	packet.use_colors=true
	packet.use_custom_data=true
	packet.mesh=mesh
	packet.instance_count=count
	packet.visible_instance_count=0
	var batch:=MultiMeshInstance3D.new()
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.multimesh=packet
	batch.material_override=coating
	add_child(batch)
	return packet

func _ready() -> void:
	_camera=get_parent().camera
	var ink:=ShaderMaterial.new()
	ink.shader=SIGNAL
	ink.render_priority=11
	var film:=QuadMesh.new()
	film.material=ink
	_marks=_packet(film,MARKS)

func pouring() -> bool:
	return not _flight.is_empty()

func stop() -> void:
	_aim={}
	_bursts.clear()
	_flight.clear()
	_marks.visible_instance_count=0
	if _chips:_chips.visible_instance_count=0

func show_plan(tool_data:Dictionary) -> void:
	_aim=tool_data
	_draw_marks()

func launch(action:Dictionary) -> void:
	if action.mode=="rotor":_throw(action)
	_bursts.append({"mode":action.mode,"point":action.point,"sites":action.sites,"landing":action.get("bin",Vector3.ZERO),"time":.0})
	_draw_marks()

func advance(dt:float) -> void:
	if _flight.size()>0:_fly(dt)
	if _aim.is_empty() and _bursts.is_empty():return
	_clock=fmod(_clock+dt,40.)
	for i in range(_bursts.size()-1,-1,-1):
		_bursts[i].time+=dt
		if _bursts[i].time>(.98 if _bursts[i].mode=="echo" else 1.65):_bursts.remove_at(i)
	_draw_marks()

func _put(p:Vector3,basis:Basis,size:Vector2,colour:Color,style:float,alpha:float,t:=.0,noise:=.0) -> void:
	if _used>=MARKS or alpha<.01:return
	var form:=basis.scaled_local(Vector3(size.x,size.y,1.))
	_marks.set_instance_transform(_used,Transform3D(form,p))
	_marks.set_instance_color(_used,colour)
	_marks.set_instance_custom_data(_used,Color(style,t,alpha,noise))
	_used+=1

func _echo() -> void:
	var basis:=_camera.global_basis
	var eye:=_camera.global_position
	for i in _aim.sites.size():
		var p:Vector3=_aim.sites[i]
		var depth:float=basis.z.dot(eye-p)
		if depth<.15:continue
		var diam:=clampf(depth*.067,.08,.56)
		var pulse:=sin(_clock*4.-float(i)*.56)
		var ink:=PHASE if i>0 else COLD
		_put(p,basis,Vector2.ONE*diam*(1.+.04*pulse),ink,.1,.79+.09*pulse)
	var p:Vector3=_aim.point
	var depth:float=basis.z.dot(eye-p)
	if depth>.18:
		_put(p,basis,Vector2.ONE*depth*.111,PHASE,.32,.49,.82)

func _rails() -> void:
	var along:=Vector3.BACK*signf(_aim.end-_aim.start)
	var slab:=Basis(along.cross(Vector3.UP),along,Vector3.UP)
	for p:Vector3 in _aim.tracks:
		p.y+=.13
		var gap:float=_aim.step
		for side:float in [-.435,.435]:
			_put(p+Vector3.RIGHT*side,slab,Vector2(.076,gap*.995),ARROW,.55,.88)
		var slide:float=fmod(_clock*1.1,1.)-.5
		var glow:=.5+.43*(1.-absf(slide)*2.)
		_put(p+along*gap*.62*slide,slab,Vector2(.54,minf(gap*.54,.64)),ARROW,.77,glow)
	# Дуга ведёт к краю выбранного кузова и отличает его от соседнего.
	var end:Vector3=_aim.bin
	var dist:float=_camera.global_position.distance_to(end)
	_put(end,_camera.global_basis,Vector2.ONE*clampf(dist*.072,.34,.96),ARROW,.1,.91)
	var start:Vector3=_aim.point
	for i in 12:
		var t:=((i+.14)+fmod(_clock*2.7,.76))/12.
		var time:=sqrt(2.*1.07/GRAVITY)+sqrt(2.*(start.y+1.07-end.y)/GRAVITY)
		var p:=start.lerp(end,t)+Vector3.UP*t*(1.-t)*GRAVITY*.5*time*time
		var size:=clampf(_camera.global_position.distance_to(p)*.016,.037,.164)
		_put(p,_camera.global_basis,Vector2.ONE*size,ARROW,.96,.78)

func _draw_marks() -> void:
	_used=0
	if not _aim.is_empty():
		if _aim.mode=="echo":_echo()
		else:_rails()
	var face:=_camera.global_basis
	var eye:=_camera.global_position
	for stroke in _bursts:
		var echo:bool=stroke.mode=="echo"
		var age:float=stroke.time
		if not echo and age>.21:
			var p:Vector3=stroke.landing
			var progress:=clampf(age-.36,.0,1.)
			var diam:=clampf(eye.distance_to(p)*.084,.39,.92)
			var gain:=smoothstep(.21,.39,age)*(1.-smoothstep(1.43,1.65,age))
			_put(p,face,Vector2.ONE*diam,ARROW,.1,gain)
			if age>1.:
				_put(p,face,Vector2.ONE*diam*(1.+(age-1.)*1.7),ARROW,.31,gain*(1.-progress*.47),progress)
		if echo and age<.46:
			var size:=minf(1.,eye.distance_to(stroke.point)*.51)
			_put(stroke.point,face,Vector2.ONE*size*(.15+1.85*age),PHASE,.31,.89*(1.-age/.46),age/.46)
		for j in stroke.sites.size():
			var p:Vector3=stroke.sites[j]
			var t:float=(age-.044*j)/(.65 if echo else .41)
			if t<.0 or t>1.:continue
			var size:float=.15+(.98 if echo else .54)*(1.-pow(1.-t,1.7))
			var alpha:float=1.-smoothstep(.17,1.,t)
			_put(p,face,Vector2.ONE*size,PHASE if echo else ARROW,.31,alpha,t,float(j)*.13)
	_marks.visible_instance_count=_used

## Каждая струя берёт начало на своей секции крыши. Время определяется
## высотой перелёта, а скорость направлена в случайную точку внутри кузова.
func _throw(action:Dictionary) -> void:
	if not _chips:
		var facets:=ShaderMaterial.new()
		facets.shader=CUT_ICE
		facets.set_shader_parameter("rime",Shards.RIME)
		facets.set_shader_parameter("pressure",Shards.PRESSURE)
		_chips=_packet(Shards.chip_mesh(),CHIPS,facets)
	var size:Vector3=F.BIN[action.vehicle]
	var truck:=Basis(Vector3.UP,action.rot)
	var tint:=Color.hex(C.TINT[action.kind]).srgb_to_linear()
	var top:=.0
	for p:Vector3 in action.sites:top=maxf(top,p.y)
	for i in action.sites.size():
		var part:float=action.portions[i]
		var count:=clampi(2+roundi(sqrt(part)*.61),2,28)
		count=mini(count,mini(92/action.sites.size(),CHIPS-_flight.size()))
		for j in count:
			var chip:=Chip.new()
			var src:Vector3=action.sites[i]+Vector3(_rng.randf_range(-.34,.34),.115,_rng.randf_range(-.19,.19)*action.step)
			var end:Vector3=action.bin+truck*Vector3(_rng.randf_range(-.34,.34)*size.x,.0,_rng.randf_range(-.34,.34)*size.z)
			var apex:=maxf(top,src.y)+_rng.randf_range(.57,1.7)
			chip.origin=src
			chip.duration=sqrt(2.*(apex-src.y)/GRAVITY)+sqrt(2.*maxf(.17,apex-end.y)/GRAVITY)
			chip.time=-(.22*float(i)/action.sites.size()+_rng.randf()*.27)
			chip.velocity=(end-src)/chip.duration+Vector3.UP*GRAVITY*chip.duration*.5
			chip.spin=Vector3(_rng.randf_range(-7.,9.),_rng.randf_range(3.,11.),_rng.randf_range(-12.,4.))
			var length:=_rng.randf_range(.124,.312)*clampf(pow(part/92.,.19),.16,1.)
			chip.size=Vector3(length*_rng.randf_range(.47,1.06),length,length*_rng.randf_range(.21,.76))
			chip.colour=tint.lerp(Color.WHITE,_rng.randf_range(.06,.31))
			chip.phase=Color(_rng.randf(),_rng.randf(),_rng.randf(),1.)
			_flight.append(chip)

func _fly(dt:float) -> void:
	var shown:=0
	for j in range(_flight.size()-1,-1,-1):
		var chip:=_flight[j]
		chip.time+=dt
		var t:=chip.time
		if t<.0:continue
		if t>=chip.duration:
			_flight.remove_at(j)
			continue
		var pos:=chip.origin+chip.velocity*t+Vector3.DOWN*GRAVITY*.5*t*t
		var basis:=Basis.from_euler(chip.spin*(t+chip.phase.r)).scaled_local(chip.size)
		_chips.set_instance_transform(shown,Transform3D(basis,pos))
		_chips.set_instance_custom_data(shown,chip.phase)
		_chips.set_instance_color(shown,chip.colour)
		shown+=1
	_chips.visible_instance_count=shown
