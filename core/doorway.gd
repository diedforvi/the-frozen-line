extends RefCounted
## Отдельная проверка свободного прохода над трапом. Она управляет подсказкой,
## не изменяет коллизии ступеней и не участвует в разрешении их выдвижения.
const R=preload("res://train/ramp.gd")
const RADIUS:=.32
const HEIGHT:=1.78
const CENTER:=.892
const SLOPE:=R.RISE/R.RUN
const EDGE:=RADIUS*SLOPE/sqrt(1.+SLOPE*SLOPE)
const LIFT:=RADIUS*(sqrt(1.+SLOPE*SLOPE)-1.)
const AXIS:=[4.82,R.THRESHOLD+R.RUN+LIFT/SLOPE,R.THRESHOLD+EDGE,R.THRESHOLD+EDGE*.5,R.THRESHOLD,1.02,.68]
const Guide=preload("res://ice/guide.gd")
var guide:=Guide.new()
var query:=PhysicsShapeQueryParameters3D.new()
var endcap:=SphereShape3D.new()
var body:CapsuleShape3D
var other:=Vector3.ZERO
var _limit:=Vector3.ZERO
var _key:=-1
var _rev:=-1.
var _predicted:={}
var _contact:={}
var _column:=-1.
var point:=Vector3.ZERO
var normal:=Vector3.RIGHT
var locked:=false
var near:=false
var index:=-1
var description:=""

func _init() -> void:
	var shape:=CapsuleShape3D.new()
	shape.height=HEIGHT
	shape.radius=RADIUS
	body=shape
	endcap.radius=RADIUS-.002
	query.shape=shape
	query.collision_mask=2
	query.margin=.001

static func _floor(x:float) -> float:
	var dx:=x-R.THRESHOLD
	if dx<=0.:return R.RISE
	if dx<EDGE:return R.RISE+sqrt(RADIUS*RADIUS-dx*dx)-RADIUS
	return maxf(0.,(R.RUN-dx)*SLOPE+LIFT)

## Координаты той же ломаной, по которой Jolt проверяет проход игрока.
static func guide_path() -> PackedVector4Array:
	var lines:=PackedVector4Array()
	var start:=Vector2(AXIS[0],CENTER)
	for j in range(1,AXIS.size()):
		var end:=Vector2(AXIS[j],_floor(AXIS[j])+CENTER-.002)
		lines.append(Vector4(start.x,start.y,end.x,end.y))
		start=end
	return lines

func _cast(space:PhysicsDirectSpaceState3D,z:float,add:float=0.) -> Dictionary:
	query.shape=body if add==0. else endcap
	# Форма и маска совпадают с персонажем и льдом. У верхней кромки
	# нижняя полусфера на короткой дуге переходит со ската на порог.
	var from:=Vector3(AXIS[0],CENTER+add,z)
	for j in range(1,AXIS.size()):
		var end:=Vector3(AXIS[j],_floor(AXIS[j])+CENTER+add-.002,z)
		query.transform=Transform3D(Basis.IDENTITY,from)
		query.motion=end-from
		var pair:=space.cast_motion(query)
		if pair.size()==2 and pair[0]<1.:
			var dir:Vector3=query.motion.normalized()
			var place:Vector3=from+query.motion*pair[1]
			query.motion=Vector3.ZERO
			for dx in [.001,.005,.014]:
				query.transform=Transform3D(Basis.IDENTITY,place+dir*dx)
				var result:=space.get_rest_info(query)
				if not result.is_empty():return result
		from=end
	return {}

# Первая подсказка о проёме проверяет ту же капсулу, что и наведение.
func passage_free(player:Node3D,i:int) -> bool:
	return _cast(player.get_world_3d().direct_space_state,R.Z-20.*i).is_empty()

func clear() -> void:
	point=Vector3.ZERO
	other=Vector3.ZERO
	locked=false
	near=false
	description=""
	index=-1

func reset() -> void:
	clear()
	guide.hide()
	_key=-1
	_contact.clear()
	_predicted.clear()

func update(player,i:int,ice) -> void:
	if ice.is_clear() or ice.is_rebuilding():
		reset()
		return
	var z:=R.Z-20.*i
	var progress:float=ice.progress()
	var changed:bool=_key!=ice.get_instance_id() or _rev!=progress
	var p:Vector3=player.position
	var column:=z+snappedf(clampf(p.z-z,-.22,.22),.04) if p.x<3.12 and absf(p.z-z)<.45 else z
	if changed or not is_equal_approx(column,_column):
		_column=column
		_rev=progress
		_key=ice.get_instance_id()
		_contact={}
		var space:PhysicsDirectSpaceState3D=player.get_world_3d().direct_space_state
		_predicted=_cast(space,column)
		# Ещё до подъёма отмечаем второй выступ, если впереди заняты
		# сразу две разные высоты. Сферы целиком вписаны в капсулу.
		_limit=Vector3.ZERO
		if not _predicted.is_empty():
			var first:Vector3=_predicted.point
			for shift in [HEIGHT*.5-RADIUS,-HEIGHT*.5+RADIUS]:
				var cap:=_cast(space,column,shift)
				if cap.is_empty():continue
				var next_point:Vector3=cap.point
				if absf(next_point.y-first.y)>.75:
					_limit=next_point
					break
	# На ступенях приоритет имеет реальное касание льда, в том числе если
	# игрок пошёл по краю. При остановке оно остаётся до удара или отхода.
	if p.x<3.53 and absf(p.z-z)<.6 and p.y<1.38:
		if not changed:
			for j in player.get_slide_collision_count():
				var hit:KinematicCollision3D=player.get_slide_collision(j)
				var body=hit.get_collider()
				if is_instance_valid(body) and body.get_meta("ice_id",-1)==i and hit.get_normal().y<.69:
					var contact:=hit.get_position()
					if absf(contact.z-z)<.73 and absf(contact.x-p.x)<.36:
						_contact={"point":contact,"normal":hit.get_normal(),"center":p+Vector3.UP*CENTER}
						break
	else:_contact={}
	if not _contact.is_empty() and Vector2(p.x,p.z).distance_to(Vector2(_contact.point.x,_contact.point.z))>.54:_contact={}
	var info:Dictionary=_predicted if _contact.is_empty() else _contact
	if info.is_empty():return
	index=i
	point=info.point
	normal=info.normal
	if _limit!=Vector3.ZERO and absf(_limit.y-point.y)>.75:other=_limit
	near=p.x<2.72 and absf(p.z-z)<.68
	var side:=point.z-z
	if point.y>_floor(point.x)+1.55:description="Лёд над головой"
	elif point.y<_floor(point.x)+.39:description="Лёд у порога"
	elif absf(side)<.12:description="Лёд посреди прохода"
	elif side>0.:description="Лёд у левого края"
	else:description="Лёд у правого края"
	locked=aimed(player,player.probe)

func aimed(player,hit:Dictionary) -> bool:
	if point==Vector3.ZERO or index<0:return false
	var origin:Vector3=player.camera.global_position
	var gap:=point-origin
	var dist:=gap.length()
	if dist>player.run.range_of(player.run.d.tool) or dist<.05:return false
	var dir:Vector3=-player.camera.global_basis.z
	if dir.dot(gap)<=0. or dir.cross(gap).length()>minf(.109,dist*.14):return false
	if not hit.is_empty() and hit.position.distance_to(origin)<dist-.145:return false
	return true

func strike(player,hit:Dictionary) -> Dictionary:
	if not aimed(player,hit):return hit
	var ice=player.game.route.fields.get(index)
	if not ice or ice.is_rebuilding() or _rev!=ice.progress():return hit
	if not hit.is_empty() and hit.collider.get_meta("ice_id",-1)==index and hit.position.distance_to(point)>.43 and hit.position.distance_to(player.camera.global_position)<point.distance_to(player.camera.global_position):return hit
	return {"ramp_id":index,"position":point,"normal":normal}

