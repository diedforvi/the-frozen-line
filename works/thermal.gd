extends Node3D
## Видимые узлы контура «Гейзер». Состояние передаётся от Heat, анимация
## останавливается вместе с sync и не управляет логистикой.
const Layout=preload("res://fleet/layout.gd")
const Parts=preload("res://works/thermal_form.gd")
const Coating=preload("res://works/thermal.gdshader")
const Vapour=preload("res://works/heat_mist.gdshader")
const Duct=preload("res://works/heat_line.gdshader")
const Wear=preload("res://hands/baked/wear.res")
const HEIGHT=[0.,.944,.933,.937,.963,.955]
const WIDTH=[0.,.547,1.103,1.32,1.071,1.31]
static var _parts:Dictionary={}
static var _smoke:ArrayMesh
static var _tube:ArrayMesh
var kind:=0
var fraction:=0.
var _time:=0.
var jacket:MeshInstance3D
var meter:MeshInstance3D
var pivot:MeshInstance3D
var valve:MeshInstance3D
var link:MeshInstance3D
var plug:MeshInstance3D
var _last_end:=Vector3.ZERO
var cloud:MeshInstance3D
var suction:MeshInstance3D
var _material:=ShaderMaterial.new()
var _levels:=Vector4(-1.,0.,0.,0.)
var _options:=Vector4(-1.,0.,0.,0.)
var _power:=Vector4(-1.,0.,0.,0.)
var _activity:=Vector4(-1.,0.,0.,0.)
var _open:=0.
var _angle:=0.

static func _form(key:String) -> ArrayMesh:
	if not _parts.has(key):
		var path:="res://works/baked/heat_"+key+".res"
		_parts[key]=load(path) if ResourceLoader.exists(path) else Parts.new().construct(key)
	return _parts[key]

func _piece(key:String,title:String,limit:=65.) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=title
	part.mesh=_form(key)
	part.material_override=_material
	part.visibility_range_end=limit
	add_child(part)
	return part

func setup(id:int) -> void:
	for node in get_children():node.free()
	kind=id
	name="Гейзер"
	_material.shader=Coating
	_material.set_shader_parameter("wear_tex",Wear)
	if kind<1 or kind>5:return
	jacket=_piece("jacket","Контур")
	var bottom:Vector3=Layout.ORIGIN_BIN[kind]
	var shape:Vector3=Layout.BIN[kind]
	var wall:=.039 if kind<3 else .062
	jacket.position=bottom+Vector3(0.,shape.y*HEIGHT[kind],.5*shape.z+wall+.012)
	jacket.scale=Vector3(WIDTH[kind],WIDTH[kind],minf(WIDTH[kind],1.))
	meter=_piece("scale","Тепловой накопитель",7.)
	meter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	meter.position=Layout.meter(kind)+Vector3(0.,.122,.016)
	meter.visible=false
	if kind<3:
		pivot=_piece("pivot","Колонка",36.)
		valve=_piece("valve","Сопло",36.)
		pivot.visible=false
		valve.visible=false

func _effect(title:String,shape:ArrayMesh,shader:Shader,limit:float) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=title
	part.mesh=shape
	var material:=ShaderMaterial.new()
	material.shader=shader
	part.material_override=material
	part.visibility_range_end=limit+25.
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.extra_cull_margin=limit
	add_child(part)
	return part

func _beam(part:MeshInstance3D,mode:int,from:Vector3,to:Vector3,age:float) -> void:
	part.position=from
	var material:ShaderMaterial=part.material_override
	material.set_shader_parameter("destination",to-from)
	material.set_shader_parameter("mode",mode)
	material.set_shader_parameter("age",age)
	part.visible=age<.998 and to.distance_squared_to(from)>.001

func _live_line(target:Vector3,exit_dir:Vector3) -> void:
	if not is_instance_valid(link):
		link=_effect("Обогрев котла",_make_tube(),Duct,40.)
		plug=_piece("socket","Тепловой ввод",64.)
	link.position=jacket.transform*Vector3(.413,.012,.149)
	plug.position=to_local(target)
	var outward:=global_basis.inverse()*exit_dir
	if outward.length_squared()<.001:outward=Vector3.FORWARD
	plug.basis=Basis.looking_at(-outward.normalized(),Vector3.UP)
	var delta:=plug.position+outward*.154-link.position
	var length:=delta.length()
	link.visible=length>.24 and length<=34.
	plug.visible=link.visible
	if not link.visible:return
	var material:ShaderMaterial=link.material_override
	material.set_shader_parameter("clock_s",_time)
	if _last_end.is_equal_approx(delta):return
	_last_end=delta
	# Вначале выводим шланг вниз за кормой, затем ведём у снега вдоль
	# свободного края гусениц. Изгибы пересчитываются только при смене печи.
	var size:Vector3=Layout.BODY_SIZE[kind]
	var floor_y:=.050-link.global_position.y
	var side:=1. if plug.position.x>-.15 else -1.
	var width:=side*(.5*size.x+.32)-link.position.x
	var rear:=maxf(.46,.5*size.z+.36-link.position.z)
	var front:float=-.5*size.z-.38-link.position.z
	var a:=Vector3(0.,floor_y,rear)
	var d:=delta+outward*.37
	d.y=floor_y
	var b:=a.lerp(d,.31)
	var c:=a.lerp(d,.68)
	if d.z<rear-.22:
		b=Vector3(width,floor_y,rear)
		c=Vector3(width,floor_y,clampf(d.z,front,rear-.16))
	var la:=maxf(.08,a.length())
	var lb:=la+maxf(.08,b.distance_to(a))
	var lc:=lb+maxf(.08,c.distance_to(b))
	var ld:=lc+maxf(.08,d.distance_to(c))
	var route:=ld+maxf(.08,d.distance_to(delta))
	material.set_shader_parameter("destination",delta)
	material.set_shader_parameter("joint_a",a)
	material.set_shader_parameter("joint_b",b)
	material.set_shader_parameter("joint_c",c)
	material.set_shader_parameter("joint_d",d)
	material.set_shader_parameter("floor_y",floor_y)
	material.set_shader_parameter("lengths",Vector4(la,lb,lc,ld)/route)
	material.set_shader_parameter("span",route)

func _nozzle(vehicle:Dictionary,dt:float,marks:Dictionary,jet:float,here:bool) -> void:
	valve.visible=_options.y>0.
	pivot.visible=valve.visible
	if not valve.visible:return
	var side:=signf(vehicle.pos.x)
	pivot.position=Layout.EYE[kind]+Vector3(-.407*side,-.224,-1.041)
	pivot.rotation.y=PI if side<0. else 0.
	valve.position=pivot.position
	var target:=to_local(marks.jet_at) if jet>0. else Vector3.ZERO
	var axis:Vector3=(target-valve.position) if jet>0. else Vector3(-.19*side,-.095,-1.)
	if here and jet<=0. and is_inside_tree():
		var camera:=get_viewport().get_camera_3d()
		if camera and camera.global_position.distance_to(to_global(Layout.EYE[kind]))<.18:
			var ray:=camera.global_position-camera.global_basis.z*8.6
			axis=to_local(ray)-valve.position
			axis.y=clampf(axis.y,-2.14,3.8)
	if axis.length_squared()>.0001 and absf(axis.normalized().y)<.999:
		# Сразу следуем контакту, при остывании плавно складываем колонку.
		var desired:=Basis.looking_at(axis.normalized(),Vector3.UP)
		valve.basis=valve.basis.slerp(desired,1. if jet>0. else 1.-exp(-dt*7.)).orthonormalized()
	valve.position+=valve.basis.z*.021*sin(jet*PI)
	if jet>0.:
		if not is_instance_valid(cloud):
			cloud=_effect("Горячая струя",_puffs(),Vapour,17.)
		_beam(cloud,0,valve.position-valve.basis.z*.326,target,1.-jet)

func sync(state,vehicle:Dictionary,here:bool,dt:float,ratio:float,marks:Dictionary) -> void:
	if kind<1 or kind>5:return
	_time=fposmod(_time+dt,800.)
	fraction=clampf(ratio,0.,1.)
	var sizes:=Vector4(state.tier("heat_drive"),state.tier("heat_reserve"),state.tier("heat_pipes"),state.tier("heat_grid"))
	var extra:=Vector4(state.tier("heat_idle"),int(state.enabled("heat_nozzle")),state.tier("heat_salt"),int(kind>=3 and state.enabled("heat_boost")))
	if sizes!=_levels:
		_levels=sizes
		_material.set_shader_parameter("levels",sizes)
		meter.visible=sizes.y>0.
	if extra!=_options:
		_options=extra
		_material.set_shader_parameter("options",extra)
	var jet:=clampf(marks.get("jet",0.)/.32,0.,1.) if here else 0.
	var burst:=clampf(marks.get("burst",0.)/.51,0.,1.) if here else 0.
	var powered:=clampf(vehicle.get("drive",0.),0.,1.) if here else 0.
	var fed:=clampf(marks.get("feed",0.)/.57,0.,1.) if not here else 0.
	var linked:=clampf(marks.get("grid",0.)/.15,0.,1.) if not here else 0.
	var idle:=clampf(marks.get("idle",0.)/.14,0.,1.)
	var acceleration:=maxf(jet,burst)
	_open=move_toward(_open,acceleration,dt*11.)
	_angle=fposmod(_angle+dt*(_open*36.+powered*4.4+.12),TAU)
	var next:=Vector4(fraction,state.d.get("salt_kg",0.)/12000.,_open,powered)
	var events:=Vector4(fed,linked,idle,burst)
	if next!=_power:
		_power=next
		_material.set_shader_parameter("power",next)
	if events!=_activity:
		_activity=events
		_material.set_shader_parameter("activity",events)
	if events!=Vector4.ZERO or powered>0. or _open>0. or _options.w>0.:
		_material.set_shader_parameter("clock_s",_angle)
	if is_instance_valid(link):
		link.visible=false
		plug.visible=false
	if is_instance_valid(cloud):cloud.visible=false
	if is_instance_valid(suction):suction.visible=false
	if linked>0.:_live_line(marks.grid_at,marks.get("outlet",Vector3.FORWARD))
	if fed>0.:
		if not is_instance_valid(suction):
			suction=_effect("Забор сколов",_puffs(),Vapour,14.)
		var port:Vector3=jacket.transform*Vector3(-.413,.012,.149)
		_beam(suction,2,port,to_local(marks.feed_at),1.-fed)
	if kind<3:_nozzle(vehicle,dt,marks,jet,here)
	elif burst>0.:
		if not is_instance_valid(cloud):
			cloud=_effect("Паровой разгон",_puffs(),Vapour,22.)
		_beam(cloud,1,Layout.MOUNT[kind],to_local(marks.burst_at),1.-burst)

static func _puffs() -> ArrayMesh:
	if _smoke:return _smoke
	var points:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	for i in 72:
		var j:=points.size()
		for q:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			points.append(Vector3(q.x*2.-1.,q.y*2.-1.,0.))
			uvs.append(q)
			colors.append(Color((i+.5)/72.,fposmod(.6180339*i,1.),fposmod(.42877*i,1.)))
		indices.append_array(PackedInt32Array([j,j+1,j+2,j,j+2,j+3]))
	var channels:=[]
	channels.resize(Mesh.ARRAY_MAX)
	channels[Mesh.ARRAY_VERTEX]=points
	channels[Mesh.ARRAY_TEX_UV]=uvs
	channels[Mesh.ARRAY_COLOR]=colors
	channels[Mesh.ARRAY_INDEX]=indices
	_smoke=ArrayMesh.new()
	_smoke.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,channels)
	return _smoke

static func _make_tube() -> ArrayMesh:
	if _tube:return _tube
	var points:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	for i in 145:
		for j in 9:
			var a:=TAU*j/8.
			var ring:=Vector3(cos(a),sin(a),0.)
			points.append(ring)
			normals.append(ring)
			uvs.append(Vector2(j/8.,i/144.))
			var prev:=i*9+j
			if i>0 and j>0:
				indices.append_array(PackedInt32Array([prev-10,prev-1,prev,prev-10,prev,prev-9]))
	var channels:=[]
	channels.resize(Mesh.ARRAY_MAX)
	channels[Mesh.ARRAY_VERTEX]=points
	channels[Mesh.ARRAY_TEX_UV]=uvs
	channels[Mesh.ARRAY_NORMAL]=normals
	channels[Mesh.ARRAY_INDEX]=indices
	_tube=ArrayMesh.new()
	_tube.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,channels)
	return _tube
