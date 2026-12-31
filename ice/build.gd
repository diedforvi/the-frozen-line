extends RefCounted
## Worker task with no scene-tree access. Rendering and physics resources are
## created incrementally on the main thread once these plain arrays are ready.

const IceField = preload("res://ice/field.gd")
const Surface = preload("res://ice/surface.gd")

var index: int
var thickness: float
var snapshot: Dictionary
var span: Vector3i
var field: IceField
var field_type: Script = IceField
var meshes: Array = []
var _grid: Vector3i
var _slots: Array = []
var _group := -1
var _sections: Array = []
var _lock := Mutex.new()
var _canceled := false

func _init(car: int, depth: float, state: Dictionary, block_size: Vector3i) -> void:
	index = car
	thickness = depth
	snapshot = state
	span = block_size

## Для нетронутого поля сразу запускаем четыре продольных участка.
## У далёкого робота уже есть готовое поле. Сжатое сохранение и монолит
## восстанавливаются штатным методом setup в отдельной задаче.
func start() -> int:
	if field != null:
		_start_blocks()
	elif field_type == IceField and not snapshot.has("field") and not snapshot.get("cleared",false):
		field = IceField.new()
		_group = field.begin_fresh(index,thickness,_sections,canceled)
	else:
		return WorkerThreadPool.add_task(_restore,false,"Ice %d" % index)
	return -1

func _restore() -> void:
	if canceled():
		return
	field = field_type.new()
	field.setup(index, thickness, snapshot, canceled)
	if not field.cleared and not canceled():
		_start_blocks()

func _start_blocks(immediate: bool = false) -> void:
	_grid = (field.dimensions - Vector3i.ONE * 2) / span + Vector3i.ONE
	var count := _grid.x * _grid.y * _grid.z
	if immediate:
		_slots.resize(count)
	# Рабочие потоки читают одно готовое поле. При движении отдаём
	# каждый блок по мере готовности, уступая приоритет ударам игрока.
	_group = WorkerThreadPool.add_group_task(_make_block, count, 4 if immediate else 3,
		immediate, "Ice mesh %d" % index)

## Только главный поток и только после возврата задачи _restore.
## Пока новый комплект не нужен немедленно, опрос не ждёт рабочих потоков.
func finish_blocks(wait: bool) -> bool:
	while _group != -1:
		if not wait and not WorkerThreadPool.is_group_task_completed(_group):
			return false
		WorkerThreadPool.wait_for_group_task_completion(_group)
		_group = -1
		if not _sections.is_empty() and not canceled():
			field.join_sections(_sections,false)
			_sections.clear()
			_start_blocks()
	return true

## При телепортации игрока в новый вагон нет времени на обычную предзагрузку.
## Каждый рабочий поток пишет в собственный элемент, размер массива фиксирован.
func prepare_sync() -> void:
	if field == null:
		field = field_type.new()
		field.setup(index, thickness, snapshot, Callable(), true)
	if field.cleared:
		return
	_start_blocks(true)
	finish_blocks(true)
	for pair in _slots:
		if pair != null:
			meshes.append(pair)
	_slots.clear()

func _make_block(i: int) -> void:
	if _slots.is_empty() and canceled():
		return
	var block := Vector3i(i % _grid.x, (i / _grid.x) % _grid.y, i / (_grid.x * _grid.y))
	var arrays := Surface.extract(field, block, span)
	if not arrays.is_empty():
		if _slots.is_empty():
			_publish(block, arrays)
		else:
			_slots[i] = [block, arrays, faces_for(arrays)]

func prepare_changes(blocks: Array) -> void:
	for block: Vector3i in blocks:
		if canceled():
			return
		_publish(block,Surface.extract(field, block, span))

## Разворачиваем индексы для физического движка без промежуточного
## TriangleMesh. Исходная точность координат остаётся неизменной.
static func faces_for(arrays: Array) -> PackedVector3Array:
	var faces := PackedVector3Array()
	if arrays.is_empty():
		return faces
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	faces.resize(indices.size())
	for i in indices.size():
		faces[i] = vertices[indices[i]]
	return faces

## Готовые блоки можно постепенно ставить в сцену, пока поток считает
## остальные. Блокировка защищает только передачу ссылки на результат.
func _publish(block: Vector3i, arrays: Array) -> void:
	var item := [block, arrays, faces_for(arrays)]
	_lock.lock()
	meshes.append(item)
	_lock.unlock()

func take() -> Array:
	_lock.lock()
	var item: Array = [] if meshes.is_empty() else meshes.pop_back()
	_lock.unlock()
	return item

func cancel() -> void:
	_lock.lock()
	_canceled = true
	_lock.unlock()

func canceled() -> bool:
	_lock.lock()
	var stop := _canceled
	_lock.unlock()
	return stop
