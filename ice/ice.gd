extends Node3D
## A carriage-sized editable shell. Use detail=false for streaming, prewarm()
## before approach, and promote()/demote() at the simulation boundaries.

const IceField = preload("res://ice/field.gd")
const Quarry = preload("res://ice/quarry.gd")
const Builder = preload("res://ice/build.gd")
const Surface = preload("res://ice/surface.gd")
const Intersection = preload("res://ice/intersection.gd")
const Proxy = preload("res://ice/proxy.gd")
const Shards = preload("res://ice/shards.gd")
const Loose = preload("res://ice/loose.gd")
const GLACIER = preload("res://ice/glacier.gdshader")
const MONOLITH = preload("res://ice/quarry.gdshader")
const PRESSURE = preload("res://ice/pressure.res")
const RIME = preload("res://ice/rime.res")
const COLORS := [
	Color("52bad5"), Color("c2dfe5"), Color("3c8cc2"),
	Color("d8a8b8"), Color("60c8a9"), Color("938edb")
]
const CLOUDS := [0.24, 0.94, 0.12, 0.66, 0.38, 0.34]
const AIR := [0.77, 0.98, 0.50, 0.95, 0.68, 0.74]
const FRAME_BUDGET_USEC := 2400
const TOTAL_BUDGET_USEC := 5000
const PREWARM_PRIORITY_SEC := 0.5
const STROKE_BUDGET_USEC := 2600
const INLINE_BLOCKS := 2
static var _materials: Dictionary = {}
static var _budget_frame := -1
static var _spent_usec := 0
static var _previous: WeakRef

var _index: int
var _configured := false
var _source_id: int
var _field_type: Script = IceField
var _kind: int
var _thickness: float
var _saved: Dictionary
var _field: IceField
var front_stop:float=-INF
var _proxy: MeshInstance3D
var _preview: Proxy
var _preview_task := -1
var _preview_progress := -1.0
var _chunks: Dictionary = {}
var _grains: Loose
var _span: Vector3i
var _robot := false
var _distant_worker := false
var _detailed := false
var _job: Builder
var _task := -1
var _prewarm_elapsed := 0.0
var _updating := false
var _staged: Dictionary = {}
var _pending: Dictionary = {}
var _clearances: Dictionary = {}
var _last_query: AABB
var _reserve: IceField
var _resources: Dictionary = {}

func setup(index: int, kind: int, thickness: float, saved: Dictionary, detail: bool) -> void:
	_configure(index, kind, thickness, saved)
	_show(detail)

## Отдельная поставка на полигон. Номер для попаданий и номер формы
## независимы, поэтому разные поставки могут использовать одну площадку.
func setup_quarry(index: int, kind: int, seed_id: int, saved: Dictionary, detail: bool) -> void:
	_configure(index,kind,Quarry.DEPTH,Quarry.compatible(seed_id,saved))
	_source_id = seed_id
	_field_type = Quarry
	_show(detail)

func _show(detail: bool) -> void:
	if detail:
		promote()
	else:
		_far_view()

func setup_robot(index: int, kind: int, thickness: float, saved: Dictionary) -> void:
	_configure(index, kind, thickness, saved)
	_robot = true
	_load_field()

func _load_field() -> void:
	_field = _field_type.new()
	_field.setup(_source_id,_thickness,_saved,Callable(),true)

func _builder(saved: Dictionary) -> Builder:
	var build := Builder.new(_source_id,_thickness,saved,_span)
	build.field_type = _field_type
	return build

## Робот виден на горизонте, игрок ещё далеко. Достаточно точного поля
## и обновляемого силуэта. Подготовка при приближении использует это же поле.
func start_distant_worker() -> void:
	if _robot or _distant_worker or _detailed or is_clear():
		return
	if _job != null:
		_cancel_job()
	_drop_chunks()
	if _reserve != null:
		_field = _reserve
		_drop_reserve()
	if _field == null:
		_load_field()
	_distant_worker = true
	set_process(_preview_task != -1)

func _configure(index: int, kind: int, thickness: float, saved: Dictionary) -> void:
	if _configured:
		# Новая поставка может использовать тот же узел, в том числе
		# сразу после удара, завершившего предыдущую расчистку.
		_cancel_prepare()
		_drop_reserve()
		_drop_chunks()
		if _proxy != null:
			_proxy.visible = false
			_proxy.queue_free()
			_proxy = null
		_preview_progress = -1.
		_field = null
		_distant_worker = false
		_robot = false
		_detailed = false
		_clearances.clear()
	_configured = true
	set_process(false)
	_index = index
	_source_id = index
	_field_type = IceField
	_kind = clampi(kind, 0, 5)
	_thickness = thickness
	_saved = saved
	_span = Vector3i(18, 18, 16) if thickness < 1.2 else Vector3i(20, 20, 20)

func _material() -> ShaderMaterial:
	var key := _kind + (6 if _field_type == Quarry else 0)
	if not _materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = MONOLITH if _field_type == Quarry else GLACIER
		material.set_shader_parameter("pressure",PRESSURE)
		material.set_shader_parameter("rime",RIME)
		material.set_shader_parameter("ice_tint", COLORS[_kind])
		material.set_shader_parameter("kind", _kind)
		material.set_shader_parameter("cloudiness", CLOUDS[_kind])
		material.set_shader_parameter("micro_air", AIR[_kind])
		_materials[key] = material
	return _materials[key]

func _far_view() -> void:
	if is_clear():
		return
	if _proxy == null:
		_proxy = MeshInstance3D.new()
		_proxy.material_override = _material()
		add_child(_proxy)
	if _saved.has("field") or _field_type == Quarry:
		_refresh_preview()
	elif _proxy.mesh == null:
		_proxy.mesh = Proxy.build(_index, _thickness)
	_proxy.visible = true

func _refresh_preview() -> void:
	if _preview_task != -1 or _preview_progress == progress() or _detailed or is_clear():
		return
	_preview_progress = progress()
	_preview = Proxy.new()
	var build: Callable
	if _field != null:
		build = _preview.prepare_live.bind(_field.values.duplicate(),_field.dimensions,_thickness)
	elif _field_type == Quarry and not _saved.has("field"):
		build = _preview.prepare_quarry.bind(_source_id)
	else:
		build = _preview.prepare_saved.bind(_saved, _thickness)
	_preview_task = WorkerThreadPool.add_task(build,false,"Ice outline %d" % _index)
	set_process(true)

func _finish_preview() -> void:
	WorkerThreadPool.wait_for_task_completion(_preview_task)
	_preview_task = -1
	if not _preview.result.is_empty():
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _preview.result)
		_proxy.mesh = mesh
	else:
		# В редкой сетке уже может не остаться видимых треугольников.
		_proxy.mesh = null
	_preview = null
	# Объединяем несколько ударов во время одного фонового пересчёта.
	_refresh_preview()

func prewarm() -> void:
	if _robot or _detailed or _job != null or is_warm():
		return
	if _restore_reserve():
		return
	_job = _builder(_saved)
	if _distant_worker:
		_distant_worker = false
		_saved = _field.snapshot()
		_job.field = _field
	_task = _job.start()
	_prewarm_elapsed = 0.0
	set_process(true)

func is_warm() -> bool:
	return is_clear() or _detailed or (_field != null and _job == null and not _distant_worker)

## При развороте часть соседей подготовлена, но ещё не активирована.
## Их дальняя оболочка уже видима и не требует повторной сборки.
func discard_warm() -> void:
	if _robot or _detailed or _distant_worker or (_field == null and _job == null):
		return
	_cancel_job()
	_field = null
	_drop_chunks()
	set_process(_preview_task != -1)

func _process(delta: float) -> void:
	if _preview_task != -1 and WorkerThreadPool.is_task_completed(_preview_task):
		_finish_preview()
	if _job == null:
		set_process(_preview_task != -1)
		return
	var start := Time.get_ticks_usec()
	if _updating:
		_pump(start + STROKE_BUDGET_USEC)
		return
	# При одновременной подгрузке шести соседей они разделяют один бюджет.
	# Ближние вагоны создаются первыми и первыми получают время на сборку.
	var frame := Engine.get_process_frames()
	if frame != _budget_frame:
		_budget_frame = frame
		_spent_usec = 0
	var scale := clampf(delta * 60., .65, 1.5)
	_prewarm_elapsed += delta
	var quota := roundi(TOTAL_BUDGET_USEC*scale) - _spent_usec
	# При 47,85 м/с до принудительной активации остаётся всего 1,2 с.
	# Даём вагону, который готовится дольше полусекунды, использовать
	# оставшееся время кадра в пределах общей квоты.
	if _prewarm_elapsed < PREWARM_PRIORITY_SEC:
		quota = mini(roundi(FRAME_BUDGET_USEC*scale),quota)
	if quota <= 0:
		return
	_pump(start + quota)
	_spent_usec += Time.get_ticks_usec() - start

func _pump(until: int) -> void:
	if _task != -1 and (until == 0 or WorkerThreadPool.is_task_completed(_task)):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if _job == null:
		return
	var ready := _task == -1 and _job.finish_blocks(until == 0)
	if not _updating and ready:
		_field = _job.field
	while true:
		var pair := _job.take()
		if pair.is_empty():
			break
		_apply(pair[0], pair[1], _updating, pair[2])
		if until != 0 and Time.get_ticks_usec() >= until:
			return
	if not ready:
		return
	_job = null
	set_process(_preview_task != -1)
	if _updating:
		_commit_patch()
		if not _pending.is_empty():
			_begin_patch()

func is_rebuilding() -> bool:
	return _updating

func flush_mesh() -> void:
	while _updating:
		_pump(0)

func _begin_patch() -> void:
	_updating = true
	_job = _builder({})
	_job.field = _field.mesh_copy()
	var blocks := _pending.keys()
	_pending.clear()
	_task = WorkerThreadPool.add_task(_job.prepare_changes.bind(blocks), true, "Ice cut %d" % _index)
	set_process(true)

func _commit_patch() -> void:
	# Swap the complete neighborhood at once, keeping the previous mesh and
	# collision paired until every replacement (including empty chunks) is ready.
	for block in _staged:
		var replacement: StaticBody3D = _staged[block]
		if _chunks.has(block):
			_dispose(_chunks[block])
			_chunks.erase(block)
		if replacement != null:
			replacement.visible = true
			replacement.collision_layer = 2
			_chunks[block] = replacement
	_staged.clear()
	_updating = false
	if _pending.is_empty():
		_sync_grains()

func promote() -> void:
	if _detailed or _robot:
		return
	if _distant_worker:
		_distant_worker = false
		_job = _builder({})
		_job.field = _field
		_job.prepare_sync()
	elif _field == null and _job == null and not is_clear() and not _restore_reserve():
		_job = _builder(_saved)
		_job.prepare_sync()
	_pump(0)
	if _proxy != null:
		_proxy.visible = false
	for body in _chunks.values():
		body.visible = true
		body.collision_layer = 2
	_detailed = true
	_sync_grains()

func _sync_grains() -> void:
	if _grains != null:
		if _field != null and _grains.cells==_field.loose:
			return
		_dispose(_grains)
		_grains = null
	if _field != null and not _field.loose.is_empty():
		_grains = Loose.new()
		_grains.setup(_field,_index,COLORS[_kind])
		add_child(_grains)

func demote() -> void:
	if _robot:
		return
	_distant_worker = false
	if _detailed and not _updating and _field != null and not _field.cleared:
		_keep_reserve()
	_cancel_prepare()
	if _field != null:
		_saved = _field.snapshot()
		_field = null
	_drop_chunks()
	_detailed = false
	_far_view()

## Быстрый разворот. Только у одного недавно пройденного вагона оставляем
## поле и готовые ресурсы Jolt. Узлы и физические тела выгружаются сразу.
## При незавершённой выемке нельзя возвращать сетку предыдущего состояния.
func _keep_reserve() -> void:
	if _previous != null:
		var old = _previous.get_ref()
		if old != null:
			old._drop_reserve()
	_previous = weakref(self)
	_reserve = _field
	for block in _chunks:
		var body: StaticBody3D = _chunks[block]
		_resources[block] = [body.get_child(0).mesh,body.get_child(1).shape]

func _restore_reserve() -> bool:
	if _reserve == null:
		return false
	_field = _reserve
	for block in _resources:
		var parts: Array = _resources[block]
		_attach(block,parts[0],parts[1],false)
	_drop_reserve()
	return true

func _drop_reserve() -> void:
	_reserve = null
	_resources.clear()
	if _previous != null and _previous.get_ref() == self:
		_previous = null

func _cancel_prepare() -> void:
	_cancel_job()
	if _preview_task != -1:
		_preview.cancel()
		WorkerThreadPool.wait_for_task_completion(_preview_task)
		_preview_task = -1
		_preview_progress = -1.0
		_preview = null
	set_process(false)

func _cancel_job() -> void:
	if _job != null:
		_job.cancel()
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if _job != null:
		_job.finish_blocks(true)
	_job = null
	_updating = false
	for body in _staged.values():
		if body != null:
			body.queue_free()
	_staged.clear()
	_pending.clear()

func _exit_tree() -> void:
	_cancel_prepare()
	_drop_reserve()

func _drop_chunks() -> void:
	if _grains != null:
		_dispose(_grains)
		_grains = null
	for body in _chunks.values():
		_dispose(body)
	_chunks.clear()

func _dispose(body: StaticBody3D) -> void:
	body.collision_layer = 0
	body.visible = false
	body.queue_free()

func get_state() -> Dictionary:
	return _field.snapshot() if _field != null else _saved

func progress() -> float:
	return _field.progress() if _field != null else _saved.get("progress", 0.0)

func total_kg() -> float:
	return _field.initial_kg if _field != null else _saved.get("total_kg", 0.0)

func remaining_kg() -> float:
	return _field.left_kg if _field != null else _saved.get("remaining_kg", 0.0)

func is_clear() -> bool:
	return _field.cleared if _field != null else _saved.get("cleared", false)

func guard_only()->bool:
	if _field==null or not is_finite(front_stop) or _field.cleared:return false
	var first:=_field.guard_plane(front_stop)
	return first>0 and _field.next_target(first)==Vector3.ZERO

func next_target() -> Vector3:
	var anchor := global_position if is_inside_tree() else position
	if _field != null and is_finite(front_stop):
		var available:=_field.next_target(_field.guard_plane(front_stop))
		if available!=Vector3.ZERO:return anchor+available
	return anchor + _field.next_target() if _field != null else anchor

func has_ice(world_pos: Vector3) -> bool:
	if _field == null:
		return false
	var anchor := global_position if is_inside_tree() else position
	return _field.contains(world_pos - anchor)

## Проверка выдвижения трапа. Объём ограничен мировым AABB и, при
## необходимости, полупространством ceiling.distance_to(точка) <= 0.
func intersects_box(area: AABB, ceiling: Plane = Plane()) -> bool:
	if is_clear():
		return false
	if _field == null:
		# У дальнего представления нет физики. До его активации трап сложен.
		return true
	var anchor := global_position if is_inside_tree() else position
	var box := AABB(area.position - anchor, area.size).abs()
	var top := Plane(ceiling.normal, ceiling.d - ceiling.normal.dot(anchor))
	_last_query = box
	if _clearances.has(box):
		var old: Array = _clearances[box]
		if old[0] == top:
			return old[1]
	var blocked := Intersection.test(_field, box, top)
	if _clearances.size() >= 64:
		_clearances.clear()
	_clearances[box] = [top, blocked, Vector3.INF]
	return blocked

## Мировая точка на выступающей кромке последнего найденного препятствия.
## Подробный поиск нужен только при выводе подсказки игроку.
func contact_point() -> Vector3:
	if _field == null or is_clear() or not _clearances.has(_last_query):
		return Vector3.INF
	var last: Array = _clearances[_last_query]
	if not last[1]:
		return Vector3.INF
	if not last[2].is_finite():
		var contact := PackedVector3Array([Vector3.INF])
		Intersection.test(_field,_last_query,last[0],contact)
		last[2] = contact[0]
	var anchor := global_position if is_inside_tree() else position
	return anchor + last[2]

func dig(world_pos: Vector3, radii: Vector3, limit_kg: float,
		direction: Vector3 = Vector3.RIGHT) -> float:
	if is_clear() or limit_kg <= 0.0:
		return 0.0
	if not _detailed and not _robot and not _distant_worker:
		promote()
	var anchor := global_position if is_inside_tree() else position
	var limit_row:=_field.guard_plane(front_stop) if is_finite(front_stop) else 0
	var amount := _field.cut(world_pos - anchor, radii, limit_kg, direction,limit_row)
	if amount > 0.0:
		_clearances.clear()
	if amount <= 0.0 or _robot:
		return amount
	if _field.cleared:
		_cancel_prepare()
		_drop_chunks()
		if _proxy != null:
			_proxy.queue_free()
			_proxy = null
		_saved = _field.snapshot()
		_distant_worker = false
		return amount
	if _distant_worker:
		_refresh_preview()
		return amount
	var lo := _field.dirty_low / _span
	var hi := _field.dirty_high / _span
	var center := _field.dirty_center
	var straight := direction.y == 0.0 and direction.z == 0.0
	for z in range(lo.z, hi.z + 1):
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var block := Vector3i(x, y, z)
				if straight:
					var base := Vector3(block * _span)
					var nearest := center.clamp(base - Vector3.ONE, base + Vector3(_span))
					if ((nearest - center) / _field.dirty_extent).length_squared() > 1.00001:
						continue
				_pending[block] = true
	# Оторвавшийся узел может быть на один шаг дальше кромки ковша.
	# Учитываем его соседей с обеих сторон шва без расширения всего удара.
	for cell: Vector3i in _field.dust_changes:
		var first := (cell-Vector3i.ONE)/_span
		var last := (cell+Vector3i.ONE)/_span
		for z in range(first.z,last.z+1):
			for y in range(first.y,last.y+1):
				for x in range(first.x,last.x+1):
					_pending[Vector3i(x,y,z)] = true
	if _updating:
		return amount
	if _pending.size() <= INLINE_BLOCKS:
		for block in _pending:
			_apply(block, Surface.extract(_field, block, _span))
		_pending.clear()
		_sync_grains()
	else:
		_begin_patch()
	return amount

func _apply(block: Vector3i, arrays: Array, stage: bool = false,
		faces: PackedVector3Array = PackedVector3Array()) -> void:
	var body: StaticBody3D = null if stage else _chunks.get(block)
	if arrays.is_empty():
		if stage:
			_staged[block] = null
		elif body != null:
			_dispose(body)
			_chunks.erase(block)
		return
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(Builder.faces_for(arrays) if faces.is_empty() else faces)
	if body == null:
		_attach(block,mesh,shape,stage)
	else:
		body.get_child(0).mesh = mesh
		body.get_child(1).shape = shape

func _attach(block: Vector3i, mesh: ArrayMesh, shape: ConcavePolygonShape3D, stage: bool) -> void:
	var body := StaticBody3D.new()
	body.set_meta("ice_id", _index)
	body.collision_layer = 2 if _detailed and not stage else 0
	body.collision_mask = 0
	body.visible = _detailed and not stage
	var surface := MeshInstance3D.new()
	surface.material_override = _material()
	surface.mesh = mesh
	body.add_child(surface)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	if stage:
		_staged[block] = body
	else:
		_chunks[block] = body

func shards(point: Vector3, normal: Vector3, amount: float) -> void:
	if amount <= 0.0 or _robot or not is_inside_tree():
		return
	var burst := Shards.new()
	add_child(burst)
	burst.global_position = point
	burst.launch(normal.normalized(), amount, COLORS[_kind])
	if _field == null:
		return
	var group := 0
	for cell: Vector3i in _field.dust_changes:
		var id := cell.x+cell.y*_field.stride_y+cell.z*_field.stride_z
		if _field.loose.has(id):
			continue
		var at := _field.origin+Vector3(cell)*IceField.STEP
		at.y = maxf(.024,at.y)
		burst.shed(at-burst.position,group)
		group += 1
		if group==3:
			break
