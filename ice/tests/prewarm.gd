extends SceneTree
## Тот же лёд при обычной, досрочной и отменённой подгрузке.
## Запускается в отдельной сцене без настроек, партии и ввода игрока.
const Ice = preload("res://ice/ice.gd")
const Catalog = preload("res://core/catalog.gd")
const THICK := [21,38,55,72,89,106,123,140,157,174,191,208]

var errors := 0
var checks := 0
var blocks := 0
var triangles := 0

func _initialize() -> void:
	if DisplayServer.get_name() != "headless":
		root.unfocusable = true
		root.mouse_passthrough = true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	_run.call_deferred()

func _run() -> void:
	var start_objects := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var args := OS.get_cmdline_user_args()
	if args.has("deadline"):
		await _deadline()
	else:
		await _cancel()
		var test := [0,38,55,123,174,499]
		if args.has("all"):
			test = [0] + THICK + [499]
		for k in test.size():
			await _compare_loads(test[k],k%3)
	await process_frame
	await process_frame
	_check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)==start_objects,"Остались узлы после выгрузки")
	print("Подгрузка льда · проверок ",checks,", блоков ",blocks,", треугольников ",triangles,", ошибок ",errors)
	quit(1 if errors else 0)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors < 12:
			push_error(message)

func _spawn(i: int, state: Dictionary, detail: bool) -> Ice:
	var ice := Ice.new()
	root.add_child(ice)
	ice.position.z = -20.*i
	ice.setup(i,Catalog.sort_id(i),Catalog.thickness(i),state,detail)
	return ice

func _wait(ice: Ice, first_block: bool) -> void:
	var until := Time.get_ticks_msec()+10000
	while not ice.is_warm():
		if first_block and not ice._chunks.is_empty():
			return
		if Time.get_ticks_msec()>until:
			_check(false,"Превышено время подгрузки")
			return
		await process_frame

func _cancel() -> void:
	var jobs: Array[Ice] = []
	var refs: Array[WeakRef] = []
	for i in THICK.slice(0,6):
		var ice := _spawn(i,{},false)
		ice.prewarm()
		jobs.append(ice)
		refs.append(weakref(ice._job))
	# Первый поворот прерывает расчёт плотности. Второй приходится
	# на регистрацию первых блоков. Последние соседи выгружаются целиком.
	jobs.back().discard_warm()
	await _wait(jobs[0],true)
	jobs[0].discard_warm()
	for k in [0,5]:
		var ice := jobs[k]
		_check(ice._job==null and ice._task==-1 and ice._field==null and ice._chunks.is_empty(),
			"После отмены остались блоки или задача")
		_check(ice._proxy.visible and ice.get_state().is_empty(),"Отмена изменила дальний контур или сохранение")
	for ice in jobs:
		ice.free()
	await process_frame
	for ref in refs:
		_check(ref.get_ref()==null,"Удерживается отменённый расчёт")

func _compare_loads(i: int, mode: int) -> void:
	var original := _spawn(i,{},true)
	var candidate := _spawn(i,{},false)
	candidate.prewarm()
	# Обычное приближение, резкая смена позиции и активация в процессе
	# регистрации. Во всех трёх случаях изображение и физика одинаковы.
	if mode != 1:
		await _wait(candidate,mode==2)
	var hidden := true
	for body: StaticBody3D in candidate._chunks.values():
		hidden = hidden and not body.visible and body.collision_layer==0
	_check(hidden,"Физика появилась до активации")
	candidate.promote()
	_compare(original,candidate)
	var p := original.position+Vector3(1.65+Catalog.thickness(i),1.45,5.21)
	var extent := Vector3(1.65,1.1,1.3)
	var axis := Vector3(1.,.17,.23)
	var mined := original.dig(p,extent,541.183,axis)
	var actual := candidate.dig(p,extent,541.183,axis)
	_check(mined>0. and actual==mined,"После подгрузки изменилась добыча")
	original.flush_mesh()
	candidate.flush_mesh()
	var saved := candidate.get_state()
	_check(original.get_state()==saved and saved.has("field"),"Снимки различаются после одинакового удара")
	candidate.free()
	candidate = _spawn(i,saved,false)
	candidate.prewarm()
	if mode == 0:
		candidate.discard_warm()
		_check(candidate.get_state()==saved,"Прерывание восстановления изменило снимок")
		candidate.prewarm()
	if mode != 2:
		await _wait(candidate,false)
	candidate.promote()
	_compare(original,candidate)
	original.free()
	candidate.free()
	await process_frame

func _compare(a: Ice,b: Ice) -> void:
	_check(b.is_warm() and b._job==null and b._task==-1,"Активация до завершения расчёта")
	_check(a.get_state()==b.get_state() and a.remaining_kg()==b.remaining_kg(),"Не совпадает масса или сохранение")
	_check(a._field.values==b._field.values and a._field.signs==b._field.signs and a._field.intact==b._field.intact,
		"Не совпадают плотность, границы или следы сколов")
	_check(a._chunks.size()==b._chunks.size() and b._chunks.has_all(a._chunks.keys()),"Не совпадают наборы блоков")
	for key in a._chunks:
		if not b._chunks.has(key):
			continue
		var left: StaticBody3D = a._chunks[key]
		var right: StaticBody3D = b._chunks[key]
		var mesh: ArrayMesh = left.get_child(0).mesh
		var loaded: ArrayMesh = right.get_child(0).mesh
		var faces: PackedVector3Array = left.get_child(1).shape.get_faces()
		_check(right.visible and right.collision_layer==2 and right.get_meta("ice_id")==a._index,"Неверная активация тела")
		_check(mesh.surface_get_arrays(0)==loaded.surface_get_arrays(0),"Геометрия, нормали или сколы различаются")
		_check(faces==right.get_child(1).shape.get_faces(),"Не совпадают треугольники физики")
		blocks += 1
		triangles += faces.size()/3

## Искусственно короткое окно для воспроизводимого замера. В обычной игре
## на подход при 47,85 м/с приходится 1,21 с. Время активации измеряется
## отдельно от первой настройки вагона и от ожидания следующего кадра.
func _deadline() -> void:
	var times := PackedFloat64Array()
	var remaining := 0
	for i in THICK:
		var ice := _spawn(i,{},false)
		var start := Time.get_ticks_usec()
		ice.prewarm()
		ice.set_process(false)
		while not ice.is_warm() and Time.get_ticks_usec()-start<160000:
			ice._process(1./60.)
			await process_frame
		var ready := ice._chunks.size()
		var begin := Time.get_ticks_usec()
		ice.promote()
		times.append((Time.get_ticks_usec()-begin)*.001)
		var size := ice._chunks.size()
		remaining += size-ready
		_check(ice._detailed and size>0 and ice._job==null,"Не завершено принудительное включение")
		print("Индекс %d · готово %d из %d блоков · активация %.3f мс" % [i,ready,size,times[-1]])
		ice.free()
		await process_frame
		await process_frame
	times.sort()
	print("Медиана %.3f мс, максимум %.3f мс, блоков в момент активации %d" %
		[(times[5]+times[6])*.5,times[-1],remaining])
