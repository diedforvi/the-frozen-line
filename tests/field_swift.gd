extends "res://tests/field_trip.gd"
## Ветка от купленной снеговой лопаты. Первые улучшения, две автопогрузки,
## отправка неполного рюкзака и сохранение прямо во время рейса.
const T=preload("res://core/rail_tech.gd")
const START="user://field_swift_start.sav"
const PAID="user://field_swift_paid.sav"
const OUT="user://field_swift.sav"
var approach:=Vector3(2.03,3.72,-18.336)

func go() -> void:
	graphical=DisplayServer.get_name()!="headless"
	var args:=OS.get_cmdline_user_args()
	folder="user://field_swift_%s/" % Time.get_datetime_string_from_system(true).replace(":","-")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	print("Данные ",ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.run.save_path=PAID if "paid" in args else (START if "branch" in args else SAVE)
	if not scene.begin(true) or scene.run.d.tool!=2:
		printerr("Нужна партия со снеговой лопатой. Сначала запустите tests/field_trip.gd -- 2.")
		quit(2)
		return
	session=scene.run
	session.save_path=OUT
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	_event("Старт")
	if "paid" in args:
		# В дополнительном прогоне используем ту же точку начала добычи.
		var file:=FileAccess.open(PAID+".route",FileAccess.READ)
		if not file or not session.d.mods.get("swift",false):
			_fail("Нет маршрута с купленным дроном")
		else:
			targets.assign(file.get_var(false))
	else:
		last_target=approach
		_strip(2)
		for key in ["bag","boots","swift"]:
			if failed.is_empty(): await _acquire(key)
		if failed.is_empty():
			session.save_path=PAID
			if not scene.save_game(): _fail("Не сохранена покупка")
			var file:=FileAccess.open(PAID+".route",FileAccess.WRITE)
			if file:
				file.store_var(targets)
				file.close()
			else: _fail("Не сохранён маршрут")
			session.save_path=OUT
	if failed.is_empty():
		await _flight(1)
	if failed.is_empty():
		await _flight(2)
	if failed.is_empty():
		await _flight(3,true)
	_release()
	if failed.is_empty():
		await _reload()
		await _advance(20)
		_event("Финиш")
	else:
		printerr(failed)
	_flush()
	quit(0 if failed.is_empty() else 2)

func _event(label:String) -> void:
	var data:=_now()
	var a:Dictionary=session.d.swift
	data["event"]=label
	data["drone"]=a.duplicate(true)
	var cargo:=S.weight(a.stock)
	var difference:float=session.d.mined-session.d.sold-data.stock-data.water-data.bag-cargo
	steps.append(data)
	print("%s · %.2f с · %.2f ₽ · %.2f кг на борту · %.2f кг доставлено · %s %s · %.1f м" %
		[label,data.seconds,data.money,cargo,a.total,a.phase,a.pos,data.metres])
	if absf(difference)>.001: _fail("Потери при передаче груза "+label)
	if session.d.auto_kg>0. or absf(session.d.manual-session.d.mined)>.001:
		_fail("Добыча шла не только вручную")
	_flush()

func _acquire(key:String) -> void:
	var rare:=key in T.RARE
	var price:int=T.RARE[key][1] if rare else session.upgrade_cost(key)
	while session.d.money+EPS<price and failed.is_empty():
		await _mine()
		if failed.is_empty(): await _deliver(price)
	if not failed.is_empty(): return
	_press("store")
	await _advance(35)
	scene.ui._action("tab","upgrades")
	await _advance(36)
	scene.ui._action("tech_node",key)
	await _advance(66)
	if scene.ui.page!="upgrades" or scene.ui.picked!=key or not scene.ui._can_pay(key):
		_fail("На схеме недоступно улучшение "+key)
		return
	var initial:float=session.d.money
	scene.ui._action("buy_kit" if rare else "level",key)
	await _advance(35)
	_press("menu")
	await _advance(15)
	if scene.ui.page!="" or absf(initial-session.d.money-price)>.001 or scene.ui._level(key)!=1:
		_fail("Не удалось купить "+key)
		return
	_event("Куплено %s за %d ₽" % [key,price])

func _reload() -> void:
	var data:=_now()
	var expected:Dictionary=session.d.swift.duplicate(true)
	if not scene.save_game() or not scene.begin(true):
		_fail("Не открылось сохранение с дроном")
		return
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	_check_restored(data)
	var a:Dictionary=session.d.swift
	if a!=expected:
		_fail("После загрузки изменился дрон %s → %s" % [expected,a])
	if not session.d.mods.get("swift",false): _fail("Пропала покупка")
	await _advance(4)
	if not scene.fleet.swift or not scene.fleet.swift.visible:
		_fail("Модель дрона не появилась после загрузки")

func _flight(index:int,manual:bool=false) -> void:
	var initial:Dictionary=session.d.swift.duplicate(true)
	var before:=_now()
	await _mine(true,manual)
	if not failed.is_empty(): return
	if manual:
		var load_kg:=S.weight(session.d.bag)
		if load_kg<EPS or load_kg>=session.value("bag")-EPS:
			_fail("Не получился неполный рюкзак")
			return
		_press("transfer")
	await _advance(16)
	var a:Dictionary=session.d.swift
	var kg:=S.weight(a.stock)
	if a.phase!="to_station" or kg<EPS or S.weight(session.d.bag)>EPS:
		_fail("Стриж не забрал рюкзак")
		return
	if not manual and absf(kg-before.capacity)>.001: _fail("Неполная автозагрузка")
	if absf(session.d.mined-before.mined-kg)>.001: _fail("Несовпадение массы добычи и груза")
	_event("Отправка %d" % index)
	await _advance(60)
	if not scene.fleet.swift or not scene.fleet.swift.visible or scene.fleet.swift._throttle<.4:
		_fail("На маршруте не работают винты")
		return
	if absf(float(scene.fleet.swift._fill)-kg/session.value("bag"))>.001:
		_fail("Неверное количество льда в прозрачной капсуле")
	if index==1:
		_event("Сохранение в полёте")
		await _reload()
		if not failed.is_empty(): return
		a=session.d.swift
		_event("Загрузка в полёте")
	var end:=frames+18*Engine.physics_ticks_per_second
	while a.trips<index and frames<end and failed.is_empty(): await _advance()
	if a.trips!=index or absf(a.total-initial.total-kg)>.001 or S.weight(a.stock)>EPS:
		_fail("Не доставлен груз %d" % index)
		return
	if index>1 and session.d.money<=before.money:
		_fail("Нет выручки за прошлую партию")
	_event("Доставка %d" % index)
	while a.phase!="ready" and frames<end and failed.is_empty(): await _advance()
	if a.phase!="ready" or a.pos.distance_to(player.position)>3.1:
		_fail("Нет возврата после доставки %d" % index)
		return
	await _advance(10)
	if scene.fleet.swift._fill>.001: _fail("Капсула в модели осталась полной")
	_event("Возврат %d" % index)
