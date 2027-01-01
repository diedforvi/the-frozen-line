extends RefCounted
## Лес ближнего плана. В планировке нет общего генератора с постройками
## или заданием станции. Положение стволов одинаково при повторном входе
## в секцию и в headless-проверках.

const Ridges=preload("res://landmarks/ridges.gd")
const G=preload("res://world/geometry.gd")
const TREES=preload("res://landmarks/crowns.scn")
const COUNT:=[27,67,16,9,21,15,0,9]
const CHOICE:=[
	[.264,.447,.591,.752,.886,.976],
	[.29,.467,.75,.822,.913,.976],
	[.112,.293,.502,.807,.914,.956],
	[.118,.281,.472,.641,.883,.937],
	[.218,.444,.611,.691,.837,.961],
	[.143,.316,.527,.819,.916,.948],
	[.254,.468,.719,.821,.894,.948],
	[.17,.336,.497,.748,.901,.982]
]
static var _models:Array[Mesh]=[]

static func _prepare() -> void:
	if not _models.is_empty():return
	var stock:=TREES.instantiate()
	for node in stock.get_children():
		_models.append(node.mesh)
	stock.free()

static func _kind(zone:int,u:float) -> int:
	var row:Array=CHOICE[zone]
	for i in row.size():
		if u<row[i]:return i
	return 6

static func _near(items:PackedVector3Array,x:float,z:float,span:float) -> bool:
	for p in items:
		var dx:=absf(p.x-x)
		if dx>span:continue
		var dz:=p.z-z
		if dx*dx+dz*dz<span*span:return true
	return false

static func _plan(center_z:float,key:int,zone:int,looped:bool,groups:Array,yard_z:float=INF) -> PackedVector3Array:
	var stumps:=PackedVector3Array()
	if COUNT[zone]==0:return stumps
	var rng:=RandomNumberGenerator.new()
	var row_id:=posmod(key,8) if looped else key
	var floor_z:=fposmod(center_z,480.) if looped else center_z
	for side:int in [-1,1]:
		rng.seed=86429+row_id*233921+side*99+zone*13061
		var occupied:=PackedVector3Array()
		var total:int=COUNT[zone]
		if looped and zone==1:total=54
		var attempts:=0
		while occupied.size()<total and attempts<total*4:
			attempts+=1
			var z:=rng.randf_range(-29.348,29.348)
			var world_z:float=floor_z+z
			# Вначале разыгрываем прежний лес. Нельзя менять последовательность
			# кандидатов, иначе за границей двора вырастет новый ствол ровно
			# там, где игрок мог оставить сохранение 1.5.0.
			var base:=Ridges.toe(side,world_z,zone,looped)
			var close:float=13.12 if side<0 else (21.716 if zone in [0,4] else 14.128)
			if looped and side<0:
				close=10.72
				if row_id==4 and z>= -19.5 and z<=10.5:close=17.36
			if not looped and side>0:
				if world_z>= -47. and world_z<=29.:close=44.879
				elif zone==0 and world_z>= -58. and world_z<=39.:close=maxf(close,23.04)
			if zone in [3,7]: close=base+3.86
			var far:=base+(19.13 if zone not in [2,5] else 20.48)
			if far<=close+.131:continue
			var x:=lerpf(close,far,rng.randf())*side
			# В переходной полосе перед крутым уступом оставляем проходы
			# между куртинами. На склоне выше насыпи растут небольшие группы.
			var separation:=2.491 if absf(x)<24. else 1.956
			if _near(occupied,x,z,separation):continue
			var root:=Vector3(x,0.,z)
			occupied.append(root)
			# Ближние стволы и трава в самом дворе уступают место тропам.
			# Деревья за игровой границей отступают вместе со склоном.
			var in_yard:=side>0 and x<28. and absf(world_z-yard_z)<26.
			if x>=28. and yard_z!=INF:
				x+=Ridges.toe(side,world_z,zone,looped,yard_z)-base
				root.x=x
			root.y=Ridges.ground(x,world_z,zone,looped,floor_z,yard_z)
			var style:=_kind(zone,rng.randf())
			if not looped and x<0. and absf(x)<14.941 and style in [3,4]:style=1
			var radius:=rng.randf_range(.679,1.321)
			if rng.randf()<.135:radius*=.69
			if looped and x<0. and x> -20.:radius=maxf(radius,1.067)
			var h:=radius*rng.randf_range(.846,1.231)
			var stretch:=Vector3(radius,h,radius*rng.randf_range(.88,1.128))
			var angle:=rng.randf_range(0.,TAU)
			if not in_yard:
				groups[style].append(Transform3D(Basis(Vector3.UP,angle).scaled_local(stretch),root))
				if absf(x)<28.:stumps.append(root)
			if absf(x)<26.32 and rng.randf()<.51:
				for j in rng.randi_range(1,3):
					var pos:=root+Vector3.RIGHT.rotated(Vector3.UP,angle+j*1.41)*rng.randf_range(.461,1.831)
					var w:=rng.randf_range(.46,1.324)
					if not in_yard:groups[7].append(Transform3D(Basis(Vector3.UP,angle+j).scaled_local(Vector3.ONE*w),pos))
	return stumps

static func populate(section:Node3D,key:int,zone:int,looped:bool=false) -> PackedVector3Array:
	var groups:=[[],[],[],[],[],[],[],[]]
	var stumps:=_plan(section.position.z,key,zone,looped,groups,section.get_meta("terrace",INF))
	_plant(section,groups)
	return stumps

static func batch(section:Node3D,poses:Array,zone:int,seed_id:int=0) -> void:
	# Фиксированные клумбы и отдельные деревья пользовательской раскладки.
	# Начало трансформации лежит на поверхности, комель уже уходит под снег.
	var groups:=[[],[],[],[],[],[],[],[]]
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_id*877+4337
	for pose:Transform3D in poses:
		groups[_kind(zone,rng.randf())].append(pose)
	_plant(section,groups)

static func _plant(section:Node3D,groups:Array) -> void:
	if DisplayServer.get_name()=="headless":return
	_prepare()
	for k in groups.size():
		if groups[k].is_empty():continue
		var layer:=G.batch(section,_models[k],groups[k],k!=7)
		layer.name="Роща %d"%k
		layer.visibility_range_end=56. if k==7 else 196.
		layer.visibility_range_end_margin=3.
