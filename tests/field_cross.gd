extends "res://tests/field_swift.gd"
## Доставки с противоположной стороны состава. Исходная партия сохранена
## после трёх покупок в field_swift.gd. Игрок огибает хвост по снегу.
const WEST="user://field_cross.sav"

func go() -> void:
	graphical=DisplayServer.get_name()!="headless"
	folder="user://field_cross_%s/" % Time.get_datetime_string_from_system(true).replace(":","-")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	print("Данные ",ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.run.save_path=PAID
	if not scene.begin(true) or not scene.run.d.mods.get("swift",false):
		printerr("Требуется покупка дрона в tests/field_swift.gd")
		quit(2)
		return
	session=scene.run
	session.save_path=WEST
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	_event("Отправление")
	await _west()
	if failed.is_empty(): await _range()
	_release()
	if failed.is_empty():
		await _reload()
		await _advance(14)
		_event("После двух рейсов")
	else:
		printerr(failed)
	_flush()
	quit(0 if failed.is_empty() else 2)

func _toggle() -> void:
	_press("pack")
	await _advance(15)
	scene.ui._action("swift_toggle",null)
	_press("menu")
	await _advance(15)

func _switch(act:String) -> void:
	_press("factory")
	await _advance(12)
	scene.ui._action("tab","network")
	await _advance(20)
	if scene.ui.page!="network" or session.d.stations[scene.ui.selected]!=smelter:
		_fail("Плавильня не выбрана")
		return
	if act=="toggle": scene.ui._action(act,smelter)
	else: scene.ui._action(act,smelter.id)
	_press("menu")
	await _advance(14)

func _west() -> void:
	await _switch("swift_destination")
	if session.d.swift.chosen!=smelter.id:
		_fail("Не назначен приёмник")
		return
	await _toggle()
	for pos in [Vector3(3.55,0.,7.7),Vector3(3.55,0.,13.),Vector3(-3.55,0.,13.),Vector3(-3.55,0.,-12.4)]:
		await _walk(pos)
		if not failed.is_empty(): return
	last_target=Vector3(-2.03,1.34,-11.55)
	_strip(2)
	for i in targets.size(): targets[i].x*=-1.
	await _mine()
	await _advance(45)
	if not failed.is_empty(): return
	var kg:=S.weight(session.d.bag)
	if kg<session.value("bag")-EPS or session.d.swift.active or scene.fleet.swift.visible:
		_fail("Пауза не удержала груз")
		return
	_event("Приостановлена доставка")
	await _toggle()
	if S.weight(session.d.swift.stock)<kg-EPS:
		_fail("Доставка не включилась")
		return
	await _advance(32)
	if session.d.swift.pos.y<5. or session.d.swift.phase!="to_station":
		_fail("Дрон не набрал высоту")
		return
	await _switch("toggle")
	await _advance(22)
	if smelter.active or session.d.swift.phase!="blocked":
		_fail("Отключение плавильни не остановило рейс")
		return
	_event("Плавильня отключена в полёте")
	await _reload()
	if not failed.is_empty(): return
	if session.d.swift.chosen!=smelter.id or smelter.active or absf(S.weight(session.d.swift.stock)-kg)>.001:
		_fail("Изменилась привязка или масса груза")
		return
	_event("Продолжение с грузом")
	await _switch("toggle")
	await _observe(1,kg)

func _range() -> void:
	await _toggle()
	await _mine()
	if not failed.is_empty(): return
	var kg:=S.weight(session.d.bag)
	await _walk(Vector3(-3.57,0.,-59.))
	await _toggle()
	_press("transfer")
	await _advance(36)
	if player.position.distance_to(smelter.pos)<64. or absf(S.weight(session.d.bag)-kg)>.001:
		_fail("Дрон забрал груз за пределами радиуса")
		return
	_event("За границей %.2f м" % player.position.distance_to(smelter.pos))
	await _walk(Vector3(-3.57,0.,-51.8))
	await _advance(15)
	if not failed.is_empty(): return
	if player.position.distance_to(smelter.pos)>64. or absf(S.weight(session.d.swift.stock)-kg)>.001:
		_fail("Дрон не забрал рюкзак в зоне приёмника")
		return
	_event("В радиусе %.2f м" % player.position.distance_to(smelter.pos))
	await _observe(2,kg)

func _observe(index:int,kg:float) -> void:
	var a:Dictionary=session.d.swift
	var limit:=frames+Engine.physics_ticks_per_second*22
	var height:=99.
	var crosses:=0
	var left:=true
	var total:float=a.total
	while frames<limit and failed.is_empty():
		await _advance()
		if absf(a.pos.x)<2.7: height=minf(height,a.pos.y)
		if (a.pos.x<0.)!=left:
			crosses+=1
			left=not left
			_event("Пересечение пути %d" % crosses)
		if a.trips==index and a.phase=="ready": break
	if a.trips!=index or a.phase!="ready" or a.pos.x>=0. or crosses!=2:
		_fail("Не завершён обратный рейс "+str(a))
		return
	if absf(a.total-total-kg)>.001 or height<9.3 or height>10.:
		_fail("Масса или высота над крышей вне допуска")
		return
	_event("Рейс %d завершён. Минимум %.2f м над путём" % [index,height])
