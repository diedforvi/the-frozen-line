extends Node3D
## Дальний хребет и берега долины. Положение опорных точек совпадает
## у соседних 60-метровых секций, включая переходы между местностями.
const C=preload("res://core/catalog.gd")
const ALPS=preload("res://landmarks/alps.scn")
const FOOTHILLS=preload("res://landmarks/foothills.scn")
const SLOPE=preload("res://landmarks/schist.gdshader")
const SCHIST=preload("res://landmarks/schist.res")
const LOOP:=480.
const Z_STEP:=1.5
const ROWS:=40
const COURSE:=[-1.6,0.,1.98,3.8,5.75,7.,7.65,8.32,9.13,9.74,10.38,11.13,11.83,12.56,13.71,14.67,15.77,16.9,18.3,21.5,25.,30.,36.,43.]
# Смещение подножия, снег у скалы, высота каменной стены и дальняя полка.
const PROFILE:=[
	Vector4(24.4,3.5,1.8,4.2),Vector4(23.8,3.76,3.18,7.53),
	Vector4(23.6,4.8,15.95,5.87),Vector4(42.4,3.75,4.21,6.82),
	Vector4(24.43,3.23,2.77,4.3),Vector4(23.1,5.77,6.37,5.6),
	Vector4(42.12,5.57,10.47,6.05),Vector4(43.12,2.8,1.34,4.65)
]
static var _slope_mat: ShaderMaterial
static var _relief: FastNoiseLite
static var _indices:=PackedInt32Array()
var _peaks: Node3D
var _banks: Array[Node3D]=[]

func _ready() -> void:
	if DisplayServer.get_name()=="headless":
		return
	_peaks=ALPS.instantiate()
	add_child(_peaks)
	for k in 3:
		var bank:=FOOTHILLS.instantiate() as Node3D
		bank.position.z=240.*(k-1)
		add_child(bank)
		_banks.append(bank)

func follow(pos: Vector3,distance: float=INF) -> void:
	if not _peaks:
		return
	# В игровом мире медленно меняется точка обзора всей долины.
	# В заставке самый дальний план остаётся на горизонте.
	var offset:=Vector3(.026*pos.x,0.,pos.z*.0058 if is_inf(distance) else 0.)
	_peaks.position=Vector3(pos.x,0.,pos.z)-offset
	# Рельеф и лес средней гряды повторяются через 240 м. Разность
	# скоростей в заставке даёт точное совпадение при проезде 480 м.
	var along:=pos.z*.213 if is_inf(distance) else distance*.5
	var phase:=fposmod(along+120.,240.)-120.
	for k in _banks.size():
		_banks[k].position=Vector3(pos.x*.713,0.,pos.z-phase+240.*(k-1))

static func _prepare() -> void:
	if _relief:
		return
	_relief=FastNoiseLite.new()
	_relief.seed=219472
	_relief.frequency=.096
	_relief.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_relief.fractal_octaves=4
	_relief.fractal_gain=.47
	_slope_mat=ShaderMaterial.new()
	_slope_mat.shader=SLOPE
	_slope_mat.set_shader_parameter("bedrock",SCHIST)
	var count:=COURSE.size()
	for side in 2:
		var start:=side*count*(ROWS+1)
		for j in ROWS:
			for k in count-1:
				var a:=start+j*count+k
				var b:=a+count
				if side==0:
					_indices.append_array(PackedInt32Array([a,b+1,a+1,a,b,b+1]))
				else:
					_indices.append_array(PackedInt32Array([a,a+1,b+1,a,b+1,b]))

static func _terrain(z:float,zone:int,looped:bool) -> Vector4:
	var profile:Vector4=PROFILE[zone]
	if looped:
		return profile
	for k in [zone,zone+1]:
		if k<=0 or k>=PROFILE.size():
			continue
		var gap:float=10.-20.*C.START[k]-z
		if absf(gap)<61.:
			return PROFILE[k-1].lerp(PROFILE[k],smoothstep(-61.,61.,gap))
	return profile

static func _platform(side:float,z:float,looped:bool,yard_z:float) -> float:
	# За вокзалом полотно выходит на широкую террасу. Переход захватывает
	# соседние секции и не затрагивает циклический путь главного меню.
	if looped or side<=0.:return 0.
	if yard_z!=INF:
		return 15.*(1.-smoothstep(25.,55.,absf(z-yard_z)))
	if z<= -77. or z>=64.:return 0.
	return 19.*smoothstep(-77.,-43.5,z)*(1.-smoothstep(29.5,64.,z))

static func _slice(side:float,z:float,zone:int,looped:bool,shift:float) -> Vector4:
	var shape:=_terrain(z,zone,looped)
	var t:=TAU*fposmod(z,LOOP)/LOOP
	shape.x+=shift+1.13*sin(9.*t+2.42*side)+.59*cos(17.*t+1.32*side)+.24*sin(49.*t)
	shape.y*=.99+.22*sin(t*16.+side*1.47)+.1*cos(t*33.)
	shape.z*=.96+.21*sin(11.*t+.46)+.08*cos(43.*t+side)
	shape.w*=1.13+.44*cos(7.*t+.741*side)+.13*cos(28.*t)
	return shape

static func _height(shape:Vector4,side:float,z:float,k:int,looped:bool,shift:float) -> float:
	var offset:float=COURSE[k]
	if k<2:
		return -.19
	var ax:=side*(shape.x+offset)
	var value:=_relief.get_noise_2d(ax,z)
	if looped and z>422.:
		value=lerpf(value,_relief.get_noise_2d(ax,z-LOOP),smoothstep(422.,LOOP,z))
	var foot:=smoothstep(-.48,10.65,offset)
	var s:=offset+value*1.964
	var breakline:=smoothstep(7.23,14.4,s)
	if shape.z>4.5:
		var terrace:=.435*smoothstep(7.31,9.46,s)+.331*smoothstep(10.96,12.87,s)+.234*smoothstep(14.69,17.04,s)
		breakline=lerpf(breakline,terrace,.803*smoothstep(4.5,15.,shape.z))
	var behind:=smoothstep(10.,23.1,offset)
	var roll:=1.-smoothstep(24.,42.,offset)
	var h:=shape.y*foot+shape.z*breakline+shape.w*behind
	h+=value*foot*(.83+breakline*(1.55+.193*shape.z)+behind*1.51)
	# Капсула может дойти до X=26,18. При выветривании камня
	# не заносим снегом плоскую часть, по которой можно идти.
	h=lerpf(-.14,h,smoothstep(26.95,29.52,shape.x+offset-shift))
	return lerpf(-3.,h,roll)

static func toe(side:float,world_z:float,zone:int,looped:bool=false,yard_z:float=INF) -> float:
	return _slice(side,world_z,zone,looped,_platform(side,world_z,looped,yard_z)).x

static func ground(x:float,world_z:float,zone:int,looped:bool=false,center_z:float=-20.,yard_z:float=INF) -> float:
	_prepare()
	var side:=signf(x)
	if absf(x)<23.:
		return 0.
	# У дерева берём высоту внутри конкретного треугольника, включая
	# диагональ и меняющееся смещение кромки на соседних сечениях.
	var t:=fposmod(world_z-center_z,Z_STEP)/Z_STEP
	var z0:=world_z-t*Z_STEP
	var z1:=z0+Z_STEP
	if looped:
		z0=fposmod(z0,LOOP)
		z1=fposmod(z1,LOOP)
	var t0:=_platform(side,z0,looped,yard_z)
	var t1:=_platform(side,z1,looped,yard_z)
	var a:=_slice(side,z0,zone,looped,t0)
	var b:=_slice(side,z1,zone,looped,t1)
	var offset:=absf(x)-lerpf(a.x,b.x,t)
	if offset<0. or offset>=COURSE[-1]:
		return 0.
	var hi:int=clampi(COURSE.bsearch(offset),1,COURSE.size()-1)
	var u:=inverse_lerp(COURSE[hi-1],COURSE[hi],offset)
	var left:=_height(a,side,z0,hi-1,looped,t0)
	var right:=_height(b,side,z1,hi,looped,t1)
	if u>=t:
		return maxf(.0,left*(1.-u)+_height(a,side,z0,hi,looped,t0)*(u-t)+right*t)
	return maxf(.0,left*(1.-t)+_height(b,side,z1,hi-1,looped,t1)*(t-u)+right*u)

static func slopes(section:Node3D,zone:int,looped:bool=false) -> void:
	if DisplayServer.get_name()=="headless" or section.has_node("Склоны"):
		return
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_mesh_data(section.position.z,zone,looped,section.get_meta("terrace",INF)))
	var body:=MeshInstance3D.new()
	body.name="Склоны"
	body.mesh=mesh
	body.material_override=_slope_mat
	# Координаты породы принадлежат секции. В меню весь участок может
	# смещаться вдоль пути, не сдвигая снег относительно швов в скале.
	body.set_instance_shader_parameter("anchor_z",fposmod(section.position.z,LOOP))
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	section.add_child(body)

static func _mesh_data(z_center:float,zone:int,looped:bool=false,yard_z:float=INF) -> Array:
	_prepare()
	var count:=COURSE.size()
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var stride:=count*(ROWS+1)
	vertices.resize(stride*2)
	normals.resize(stride*2)
	for group in 2:
		var side:= -1. if group==0 else 1.
		# Вспомогательные кольца нужны для совпадения нормалей у стыка.
		var samples:=PackedVector3Array()
		samples.resize(count*(ROWS+3))
		for j in ROWS+3:
			var z:float=(j-1)*Z_STEP-30.
			var scene_z:=z+z_center
			if looped:
				scene_z=fposmod(scene_z,LOOP)
			var shift:=_platform(side,scene_z,looped,yard_z)
			var profile:=_slice(side,scene_z,zone,looped,shift)
			for k in count:
				var x:float=side*(profile.x+COURSE[k])
				samples[j*count+k]=Vector3(x,_height(profile,side,scene_z,k,looped,shift),z)
		for j in ROWS+1:
			for k in count:
				var index:=j*count+k
				var center:=index+count
				var dx:=samples[center+int(k<count-1)]-samples[center-int(k>0)]
				var dz:=samples[center+count]-samples[center-count]
				vertices[index+stride*group]=samples[center]
				normals[index+stride*group]=dz.cross(dx).normalized()*side
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=_indices
	return arrays

