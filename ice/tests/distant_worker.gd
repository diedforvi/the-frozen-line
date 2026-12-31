extends SceneTree
## Непрерывная работа робота при приближении, развороте и удалении игрока.
const Ice = preload("res://ice/ice.gd")
const Catalog = preload("res://core/catalog.gd")
const Proxy = preload("res://ice/proxy.gd")
const Route = preload("res://world/route.gd")
const Session = preload("res://core/session.gd")
var errors := 0
var checks := 0

func _init() -> void:
	exercise.call_deferred()

func exercise() -> void:
	for i in [0,282,499]:
		await _car(i)
	await _reserve()
	await _world()
	print("Проверок ",checks,", ошибок ",errors)
	quit(1 if errors else 0)

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(message)

func _car(i: int) -> void:
	var depth := Catalog.thickness(i)
	var ice := Ice.new()
	var remote := Ice.new()
	ice.position.z = -20.*i
	remote.position = ice.position
	root.add_child(ice)
	ice.setup(i,Catalog.sort_id(i),depth,{},false)
	remote.setup_robot(i,Catalog.sort_id(i),depth,{})
	var begin := Time.get_ticks_usec()
	ice.start_distant_worker()
	print("Дальний робот ",i," запущен за ",(Time.get_ticks_usec()-begin)*.001," мс")
	for k in 6:
		_strike(remote,ice)
		ice.discard_warm()
		ice.start_distant_worker()
		check(ice._chunks.is_empty() and not ice._detailed,"За границей детализации созданы блоки")
		check(ice.progress()==remote.progress(),"Потеря удара на границе радиуса")
	await _preview(ice)
	check(ice._preview_progress == ice.progress(),"Силуэт соответствует последнему удару")
	var expected := Proxy.reduced(ice.get_state(),depth)
	if not expected.is_empty():
		var visible := ice._proxy.mesh.surface_get_arrays(0)
		check(visible[Mesh.ARRAY_VERTEX] == expected[Mesh.ARRAY_VERTEX],"Геометрия дальнего вида")
		check(visible[Mesh.ARRAY_INDEX] == expected[Mesh.ARRAY_INDEX],"Топология дальнего вида")
	ice.prewarm()
	await process_frame
	ice.discard_warm()
	ice.start_distant_worker()
	_strike(remote,ice)
	ice.prewarm()
	while not ice.is_warm():
		await process_frame
	ice.promote()
	check(ice._detailed and not ice._chunks.is_empty(),"Переход к ближнему виду")
	check(ice.get_state()==remote.get_state(),"Дальний робот → ближний вид")
	_strike(remote,ice)
	ice.demote()
	ice.start_distant_worker()
	_strike(remote,ice)
	ice.promote()
	check(ice.get_state()==remote.get_state(),"Переход при незавершённых расчётах")
	ice.demote()
	ice.start_distant_worker()
	var n := 0
	while not ice.is_clear() and n<150:
		var pos := ice.next_target()
		var amount := ice.dig(pos,Vector3(6,5,4),4200.)
		var expected_kg := remote.dig(pos,Vector3(6,5,4),4200.)
		check(amount>0. and amount==expected_kg,"Завершение расчистки вдали")
		n += 1
	check(ice.is_clear() and ice._proxy == null and ice._preview_task == -1,"После очистки остался силуэт")
	check(ice.get_state()==remote.get_state(),"Результат при разгрузке робота")
	ice.queue_free()
	remote.free()
	await process_frame

func _preview(ice: Ice) -> void:
	# Проверяем завершение потока независимо от ускорения игрового времени.
	var deadline := Time.get_ticks_msec()+5000
	while ice._preview_task != -1 and Time.get_ticks_msec()<deadline:
		await process_frame
	check(ice._preview_task==-1,"Зависла дальняя сетка")

func _strike(robot: Ice, ice: Ice) -> void:
	var aim := robot.next_target()
	var shape := Vector3(1.7,1.35,1.2)
	check(ice.next_target()==aim,"Разные цели робота")
	var kg := robot.dig(aim,shape,300.)
	var received := ice.dig(aim,shape,300.)
	check(kg>0. and kg==received,"Разный вес добычи")

func _reserve() -> void:
	var a := Ice.new()
	var b := Ice.new()
	root.add_child(a)
	root.add_child(b)
	a.setup(1,1,.48,{},true)
	b.setup(2,2,.63,{},true)
	var key: Vector3i = a._chunks.keys()[0]
	var mesh: Mesh = a._chunks[key].get_child(0).mesh
	var shape: Shape3D = a._chunks[key].get_child(1).shape
	a.demote()
	await process_frame
	check(a._chunks.is_empty() and a.get_child_count()==1,"После выгрузки остались тела в сцене")
	a.prewarm()
	check(a.is_warm() and a._task==-1,"Поворот повторно создал рабочую задачу")
	check(a._chunks[key].get_child(0).mesh == mesh,"Сетка не переиспользована")
	check(a._chunks[key].get_child(1).shape == shape,"Форма не переиспользована")
	a.promote()
	a.demote()
	b.demote()
	check(a._resources.is_empty() and a._reserve==null,"В резерве больше одного вагона")
	a.queue_free()
	b.queue_free()
	await process_frame
	check(Ice._previous==null,"После выгрузки мира сохранилась ссылка на резерв")

func _world() -> void:
	var route := Route.new()
	var run := Session.new()
	root.add_child(route)
	route.setup(run)
	route.settings(0,false)
	var i := 282
	var base := Ice.new()
	base.position.z = -20.*i
	base.setup_robot(i,Catalog.sort_id(i),Catalog.thickness(i),{})
	for distance: int in [11,5,4,3,2,1,0,2,4,5,7,10]:
		var pos := Vector3(7.91,1.9,-20.*(i-distance))
		route.sync(pos,.01666,true)
		var ice = route.field_for_worker(i)
		if distance>route.radius:
			check(route.remote.has(i) and ice._robot,"За пределами сцены нет расчётного поля")
		elif distance>3:
			check(ice._distant_worker and ice._chunks.is_empty(),"Вдали создаются ненужные коллизии")
		else:
			check(ice._detailed and not ice._chunks.is_empty(),"Нет ближних коллизий")
		var target := base.next_target()
		var shape := Vector3.ONE*1.34
		var expected := base.dig(target,shape,300.)
		var received := route.mine(i,target,shape,300.,"bot")
		check(expected==received and base.get_state()==ice.get_state(),"Проезд мимо робота меняет результат")
		await process_frame
	route.store()
	check(run.d.ice[i]==base.get_state(),"Снимок маршрута изменил добычу")
	base.free()
	route.queue_free()
	await process_frame
