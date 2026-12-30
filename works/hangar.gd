extends Node3D
## Визуал персональной группы. Денежные расчёты и фактические маршруты
## остаются в Swarm. Ведущий сохраняет оригинальную модель «Стрижа».
const Swift=preload("res://works/swift.gd")
const Session=preload("res://core/session.gd")
const Machine=preload("res://works/machine.gd")
const CLEARANCE=1.23
static var _variants:Dictionary={}
var primary:Node3D
var models:Array[Node3D]=[]
var _time:=0.

func _add(unit:Dictionary) -> void:
	var index:=models.size()
	var model:=Swift.new()
	model.name=["Стриж","Янтарь","Полюс"][index]
	add_child(model)
	model.setup()
	if index==0: primary=model
	else:
		if not _variants.has(index):
			_variants[index]=Livery.new().fit(model._hull.mesh,index)
		model._hull.mesh=_variants[index]
		model._time+=index*1.73
	model.position=unit.pos
	model.rotation.y=unit.dir
	models.append(model)

func _separate(p:Vector3,index:int) -> Vector3:
	# У причала и в поворотах траектории могут сойтись. Ведомый
	# приподнимается над предыдущей машиной до освобождения коридора.
	# Облёт второго борта может снова приблизить нас к первому. Высота
	# только возрастает, поэтому достаточно одного прохода на каждый борт.
	for iteration in index:
		var changed:=false
		for j in index:
			var other:=models[j]
			if not other.visible: continue
			var d:=p-other.position
			var lift:=CLEARANCE*CLEARANCE-d.x*d.x-d.z*d.z
			if lift>0. and d.y*d.y<lift:
				p.y=other.position.y+sqrt(lift)+.0001
				changed=true
		if not changed: break
	return p

func _above_stations(p:Vector3,obstacles:Array) -> Vector3:
	# Манёвр визуальный. На подлёте плавно увеличивается запас над котлами
	# и стойками, пока весь диаметр винтов не выйдет за край приёмника.
	if obstacles.is_empty() or p.y>=4.1: return p
	var world_p:=to_global(p)
	var y:=world_p.y
	for station in obstacles:
		if station.is_queued_for_deletion() or not station.is_visible_in_tree(): continue
		var origin:Vector3=station.global_position
		if absf(world_p.z-origin.z)>3.4 or absf(world_p.x-origin.x)>3.4: continue
		if station.get_world_3d()!=get_world_3d(): continue
		var local:Vector3=station.to_local(world_p)
		var box:Vector3=station.size_box()
		var gap:=Vector2(maxf(.0,absf(local.x)-box.x*.5),maxf(.0,absf(local.z)-box.z*.5)).length()
		if gap>1.82: continue
		var ceiling:=origin.y+box.y+.19
		y=maxf(y,lerpf(ceiling,world_p.y,smoothstep(.57,1.82,gap)))
	return p+Vector3.UP*(y-world_p.y)

func sync(swarm,where:Vector3,dt:float) -> void:
	var team:Array=swarm.units()
	_time=fposmod(_time+dt,TAU*200.)
	while models.size()<team.size(): _add(team[models.size()])
	var capacity:float=maxf(.01,swarm.capacity())
	var response:=1.-exp(-dt*17.)
	var obstacles:Array=get_tree().get_nodes_in_group(Machine.CLEARANCE_GROUP) if is_inside_tree() else []
	for i in models.size():
		var model:=models[i]
		if i>=team.size():
			model.visible=false
			continue
		var unit:Dictionary=team[i]
		var flying:bool=unit.phase!="ready"
		model.visible=unit.init and (team[0].active or flying) and absf(unit.pos.z-where.z)<110.
		if not model.visible: continue
		var target:Vector3=_above_stations(unit.pos,obstacles)+Vector3.UP*.064*sin(_time*4.3+i*1.89)
		if model.position.distance_to(target)>12.: model.position=target
		var projected:=model.position.lerp(target,response)
		model.position=_separate(_above_stations(projected,obstacles),i)
		var turn:=wrapf(unit.dir-model.rotation.y,-PI,PI)
		model.rotation.y=lerp_angle(model.rotation.y,unit.dir,response)
		model.rotation.z=lerpf(model.rotation.z,clampf(turn*.094,-.17,.17) if flying else 0.,1.-exp(-dt*7.))
		model.tick(dt,flying and unit.phase!="blocked" and team[0].active,Session.weight(unit.stock)/capacity)

class Livery:
	extends "res://works/form.gd"
	const SUN=Color("#ef8225")
	const BLUE=Color("#486cce")
	const LAVENDER=Color("#b8c5ff")
	const TEAL=Color("#079494")

	func fit(template:ArrayMesh,index:int) -> ArrayMesh:
		# Новые детали входят в непрозрачный корпус. Стекло и исходная
		# геометрия ведущего не изменяются.
		var a:=template.surface_get_arrays(0)
		_v=a[Mesh.ARRAY_VERTEX]
		_n=a[Mesh.ARRAY_NORMAL]
		_c=a[Mesh.ARRAY_COLOR]
		_u=a[Mesh.ARRAY_TEX_UV]
		_d=a[Mesh.ARRAY_TEX_UV2]
		_i=a[Mesh.ARRAY_INDEX]
		for i in _c.size():
			var c:=_c[i]
			if absf(c.g-TEAL.g)<.016 and absf(c.b-TEAL.b)<.016 and c.r<.08:
				_c[i]=Color(SUN if index==1 else BLUE,c.a)
			elif _d[i].x==46. and c.r<.80:
				_c[i]=Color(LEMON if index==1 else LAVENDER,c.a)
		if index==1: _fins()
		else: _radar()
		return mesh()

	func _fins() -> void:
		# Пара отогнутых килей с различимыми белыми законцовками.
		for side in [-1,1]:
			var p:=Vector3(.080*side,.379,.014)
			var frame:=Basis(Vector3.BACK,-.24*side)*RIGHT
			paint(SUN,.35,.17,4)
			plate(p,PackedVector2Array([Vector2(-.121,.003),Vector2(-.106,.094),
				Vector2(-.067,.105),Vector2(.016,.017),Vector2(.028,-.018)]),.024,.005,frame)
			paint(CREAM,.38,.14)
			plate(p,PackedVector2Array([Vector2(-.114,.073),Vector2(-.106,.094),
				Vector2(-.067,.105),Vector2(-.043,.080)]),.026,.003,frame)
			screw(p+Vector3(.018*side,.018,.062),Vector3.RIGHT*side,.006)
		block(Vector3(0,.388,-.169),Vector3(.127,.020,.023),SUN,.008)
		for s in [-1,1]:
			block(Vector3(s*.024,.388,-.182),Vector3(.012,.017,.007),CREAM,.003)

	func _radar() -> void:
		# Компактный горизонтальный радиолокатор и защитная дуга.
		pipe(Vector3(0,.419,-.027),Vector3(0,.485,-.027),.014,GRAPHITE,.002)
		pipe(Vector3(0,.436,-.027),Vector3(0,.457,-.027),.022,ALLOY,.002)
		pipe(Vector3(0,.465,-.027),Vector3(0,.480,-.027),.090,BLUE,.004,.26,28)
		pipe(Vector3(0,.480,-.027),Vector3(0,.496,-.027),.087,SNOW,.005,.16,28)
		paint(LAVENDER,.21,.33,0,.7)
		torus(Vector3(0,.477,-.027),Vector3.UP,.089,.003,28,5)
		block(Vector3(0,.496,-.027),Vector3(.155,.006,.020),BLUE,.003)
		for s in [-1,1]:
			pipe(Vector3(.144*s,.203,-.106),Vector3(.146*s,.080,-.099),.008,BLUE)
			pipe(Vector3(.146*s,.081,-.099),Vector3(.123*s,.047,-.077),.008,ALLOY)
		block(Vector3(0,.387,-.164),Vector3(.131,.024,.027),BLUE,.007)
		for offset in [-1,0,1]:
			block(Vector3(offset*.026,.387,-.179),Vector3(.014,.019,.007),LAVENDER,.003)
