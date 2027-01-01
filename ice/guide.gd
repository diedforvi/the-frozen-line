extends RefCounted
## Местная подсветка видимого зацепа. Не участвует в выборе места
## выемки, проверке механизма, сохранении или расчёте массы.
const SHADER = preload("res://ice/obstruction.gdshader")
const Ramp = preload("res://train/ramp.gd")
const Ice = preload("res://ice/ice.gd")
enum Zone { NONE, RAMP, PASSAGE, ROOF }
const RANGE := 6.65
const EDGE_REACH := .16 # На сантиметр меньше допуска наведения на трап.
const EDGES := [Vector3.ZERO,Vector3.DOWN,Vector3.UP,Vector3.BACK,Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT]

var anchor := Vector3.ZERO
var secondary := Vector3.ZERO
var zone := Zone.NONE
var _material: ShaderMaterial
var _marked: Array[MeshInstance3D] = []
var _source := 0
var _rev := -1.
var _pin := Vector3.INF
var _other := Vector3.INF
var _column := INF
var _touch := Vector3.ZERO
var _ready := false
var _region := AABB()
var _prism := []
var _at_toe := false

func hide() -> void:
	if zone!=Zone.NONE:
		_detach()
	zone = Zone.NONE
	anchor = Vector3.ZERO
	secondary = Vector3.ZERO

func _detach() -> void:
	for surface in _marked:
		if is_instance_valid(surface) and surface.material_overlay==_material:
			surface.material_overlay = null
	_marked.clear()

func refresh(player) -> void:
	var run = player.run
	var i: int = player.ramp_index
	var route = player.game.route
	if run.d.riding>=0 or player.game.placement>=0 or not player.prefs.opts.hints or not run.d.objective \
			or not run.d.tool in run.d.tools or player.package_focus or player.side_focus or not is_instance_valid(route):
		hide()
		return
	var hit: Dictionary = player.probe
	var roof_hit: bool = not hit.is_empty() and is_instance_valid(hit.collider) and hit.collider.collision_layer==2 and hit.position.y>3.97
	if roof_hit and player.foot_of_ramp==Vector3.ZERO and player.doorway.point==Vector3.ZERO:
		i = hit.collider.get_meta("ice_id",-1)
	if not route.detailed.has(i):
		hide()
		return
	var ice: Ice = route.fields.get(i)
	if not is_instance_valid(ice) or ice.is_clear() or ice.is_rebuilding() or not ice._detailed:
		hide()
		return
	var kind := Zone.NONE
	var p: Vector3 = player.foot_of_ramp
	var other := Vector3.ZERO
	var focused: bool = player.target_ramp
	if p!=Vector3.ZERO:
		kind = Zone.RAMP
	elif player.doorway.point!=Vector3.ZERO:
		kind = Zone.PASSAGE
		p = player.doorway.point
		other = player.doorway.other
		focused = player.doorway.locked
	elif ice.progress()>=.94 or (run.d.mods.get("survey",false) and ice.progress()>=.60):
		kind = Zone.ROOF
		if roof_hit:
			p = hit.position
		else:
			p = ice.next_target()
			if p.y<3.97:
				p = Vector3.ZERO
	if p==Vector3.ZERO:
		hide()
		return
	var surface := _visible(player,i,p,kind==Zone.ROOF)
	if kind==Zone.RAMP:
		# Название места зависит от самого упора, поэтому при смене
		# ракурса и видимой грани подпись остаётся на месте.
		_at_toe = p.x-ice.global_position.x>=Ramp.THRESHOLD+Ramp.RUN-Ramp.TREAD.x
		if zone!=Zone.RAMP or _source!=ice.get_instance_id() or _rev!=ice.progress():
			_prism = Ramp.obstruction_volume(ice,ice.global_position)
		if _prism.is_empty():
			hide()
			return
		if surface==Vector3.ZERO or not _supports_contact(ice,p,surface):
			surface = _visible_edge(player,ice,i,p)
	anchor = surface
	if anchor==Vector3.ZERO:
		hide()
		return
	secondary = _visible(player,i,other,false) if other!=Vector3.ZERO else Vector3.ZERO
	_show(ice,player.doorway,kind,focused)

## Не переносим указатель на стенку, рельс или деталь двери, даже если
## они оказались всего в паре сантиметров перед точкой пересечения.
func _visible(player, i: int, point: Vector3, roof: bool) -> Vector3:
	var eye: Vector3 = player.camera.global_position
	var ray := point-eye
	if ray.length_squared()>RANGE*RANGE or ray.length_squared()<.0025:
		return Vector3.ZERO
	var dir := ray.normalized()
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var end := point+dir*(.14 if roof else .034)
	var query := PhysicsRayQueryParameters3D.create(eye,end,3,[player.get_rid()])
	# Точка контакта часто совпадает с вершиной сетки. Если луч проскочил
	# между гранями, проверяем ближайшие 1,6 мм. Любая преграда перед
	# точкой сразу отменяет поиск, включая стенку или ступень.
	for j in (1 if roof else EDGES.size()):
		query.to = end+EDGES[j]*.0016
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var surface: Vector3 = hit.position
		if not roof and dir.dot(surface-point)>.002:
			continue
		if hit.collider.collision_layer!=2 or hit.collider.get_meta("ice_id",-1)!=i:
			return Vector3.ZERO
		if roof:
			return surface if surface.y>3.95 else Vector3.ZERO
		return surface if surface.distance_squared_to(point)<EDGE_REACH*EDGE_REACH else Vector3.ZERO
	return Vector3.ZERO

func _inside_prism(p: Vector3) -> bool:
	var box: AABB = _prism[0]
	var cut: Plane = _prism[1]
	return box.grow(.001).has_point(p) and cut.distance_to(p)<=.001

## У самого носка ступени контакт иногда лежит внутри льда. Отмечаем
## наружную грань, только если между ней и объёмом ступени лежит лёд.
func _supports_contact(ice: Ice, point: Vector3, surface: Vector3) -> bool:
	if surface.distance_squared_to(point)>=EDGE_REACH*EDGE_REACH:
		return false
	if _inside_prism(surface-ice.global_position):
		return true
	for t: float in [.2,.4,.6,.8]:
		if not ice.has_ice(point.lerp(surface,t)):
			return false
	return true

## Когда колесо или соседняя глыба закрывают точку контакта, ищем
## открытый край той же детали в пределах допуска прицела. Дальше
## первой преграды ни один луч не идёт. Без видимого края метки нет.
func _visible_edge(player, ice: Ice, i: int, point: Vector3) -> Vector3:
	var eye: Vector3 = player.camera.global_position
	var ray := point-eye
	if ray.length_squared()>RANGE*RANGE or ray.length_squared()<.0025:
		return Vector3.ZERO
	if zone==Zone.RAMP and anchor!=Vector3.ZERO and anchor.distance_squared_to(point)<EDGE_REACH*EDGE_REACH:
		var previous := _visible(player,i,anchor,false)
		if previous!=Vector3.ZERO and _supports_contact(ice,point,previous):
			return previous
	var dir := ray.normalized()
	var across := dir.cross(Vector3.UP).normalized() if absf(dir.y)<.99 else dir.cross(Vector3.BACK).normalized()
	var down := dir.cross(across)
	var end := point+dir*EDGE_REACH
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(eye,end,3,[player.get_rid()])
	for radius: float in [.03,.064,.106,.142]:
		for j in 16:
			var offset := Vector2.from_angle(j*TAU/16.)
			query.to = end+(across*offset.x+down*offset.y)*radius
			var hit := space.intersect_ray(query)
			if hit.is_empty() or hit.collider.collision_layer!=2 or hit.collider.get_meta("ice_id",-1)!=i:
				continue
			var surface: Vector3 = hit.position
			if _supports_contact(ice,point,surface):
				return surface
	return Vector3.ZERO

func _show(ice: Ice, door, kind: Zone, aimed: bool) -> void:
	if not _material:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		_material.render_priority = 1
	var id := ice.get_instance_id()
	var changed := id!=_source or _rev!=ice.progress() or kind!=zone or _marked.is_empty() \
		or not is_instance_valid(_marked[0]) or not _marked[0].is_visible_in_tree()
	var pin := anchor-ice.global_position
	var companion := secondary-ice.global_position if secondary!=Vector3.ZERO else Vector3.ZERO
	var touch: Vector3 = door._contact.center-ice.global_position if kind==Zone.PASSAGE and not door._contact.is_empty() else Vector3.ZERO
	if not changed and aimed==_ready and _column==door._column and pin.is_equal_approx(_pin) \
			and companion.is_equal_approx(_other) and touch.is_equal_approx(_touch):
		return
	_source = id
	_rev = ice.progress()
	zone = kind
	_pin = pin
	_other = companion
	_ready = aimed
	_column = door._column
	_touch = touch
	if changed:
		_material.set_shader_parameter("zone",kind)
		if kind==Zone.RAMP:
			var box: AABB = _prism[0]
			var limit: Plane = _prism[1]
			var n := limit.normal
			_material.set_shader_parameter("extent_min",box.position)
			_material.set_shader_parameter("extent_max",box.end)
			_material.set_shader_parameter("cut_plane",Vector4(n.x,n.y,n.z,1. if n==Vector3.ZERO else limit.d))
		elif kind==Zone.PASSAGE:
			_material.set_shader_parameter("path",door.guide_path())
	if kind==Zone.PASSAGE:
		_material.set_shader_parameter("capsule",Vector3(_column-ice.global_position.z,door.RADIUS,door.HEIGHT*.5-door.RADIUS))
		_material.set_shader_parameter("touch",Vector4(touch.x,touch.y,touch.z,float(touch!=Vector3.ZERO)))
	_material.set_shader_parameter("contact",pin)
	_material.set_shader_parameter("companion",Vector4(companion.x,companion.y,companion.z,float(secondary!=Vector3.ZERO)))
	_material.set_shader_parameter("aimed",aimed)
	# Захватываем полосу по обе стороны границ блока. Узлы и коллайдеры
	# остаются прежними. При движении камеры меняются только параметры.
	var radius := 1. if kind==Zone.ROOF else .69
	var bounds := AABB(pin,Vector3.ZERO)
	if companion!=Vector3.ZERO:
		bounds = bounds.expand(companion)
	var f := ice._field
	var lo := Vector3i(((bounds.position-Vector3.ONE*radius-f.origin)/f.mesh_step).floor())-Vector3i.ONE
	var hi := Vector3i(((bounds.end+Vector3.ONE*radius-f.origin)/f.mesh_step).ceil())+Vector3i.ONE
	lo = lo.max(Vector3i.ZERO)/ice._span
	hi = hi.min(f.dimensions-Vector3i.ONE)/ice._span
	var region := AABB(Vector3(lo),Vector3(hi-lo+Vector3i.ONE))
	if region==_region and not changed:
		return
	_detach()
	_region = region
	for z in range(lo.z,hi.z+1):
		for y in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):
				var body: StaticBody3D = ice._chunks.get(Vector3i(x,y,z))
				if body==null or not body.visible or body.collision_layer!=2:
					continue
				var surface: MeshInstance3D = body.get_child(0)
				surface.material_overlay = _material
				_marked.append(surface)

## Указатель заканчивается у видимого льда. Середина остаётся открытой
## для прицела и тонкой кромки, на которую наводится игрок.
func draw_label(ui, target: Vector2, side: String, has_caption:=false) -> void:
	if zone!=Zone.RAMP and zone!=Zone.PASSAGE:
		return
	var text := side
	if zone==Zone.RAMP:
		text = "Лёд перед трапом" if _at_toe else "Лёд под трапом"
	var color := Color("#89f5d2") if _ready else Color("#ffca75")
	var width: float = ui.length(text,15,ui.heavy)+49.
	var rightward: bool = target.x<ui.center.x-width*.45-58.
	var height := 49. if target.y>ui.center.y-24. and target.y<ui.size.y-207. else -49.
	# Во время передачи по рации отводим выноску вверх, за пределы
	# титров. Ромб над самим льдом не меняет своего положения.
	if has_caption:height=minf(-49.,ui.size.y-344.-target.y)
	var elbow := target+Vector2(51. if rightward else -51.,height)
	var end := elbow+Vector2(16. if rightward else -16.,.0)
	var corner := end+Vector2(.0 if rightward else -width,-17.)
	var near: bool = target.distance_to(ui.center)<17.
	var ray := PackedVector2Array([target+target.direction_to(elbow)*(14. if near else 6.),elbow,end])
	ui.draw_polyline(ray,Color("#0c1a21ef"),4.6,true)
	ui.draw_polyline(ray,color,1.9,true)
	if not near:
		var diamond := PackedVector2Array([target+Vector2.UP*6.,target+Vector2.RIGHT*6.,target+Vector2.DOWN*6.,
			target+Vector2.LEFT*6.,target+Vector2.UP*6.])
		ui.draw_polyline(diamond,Color("#0c1a21f5"),4.8,true)
		ui.draw_polyline(diamond,color,2.,true)
	ui.panel(corner.x,corner.y,width,34.,Color("#101b22f5"),9)
	ui.ice_chip(corner+Vector2(18.,17.),color,.58)
	ui.middle(corner.x+32.,corner.y+22.,width-43.,text,15,Color("#f5fbfb"),ui.heavy)
