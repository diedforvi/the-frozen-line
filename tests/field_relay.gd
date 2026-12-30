extends "res://tests/field_swift.gd"
## Альтернативное развитие от оплаченной покупки «Стрижа».
## Смена капсул по мере заполнения рюкзака, перенос пустой плавильни.
const ROUTE="user://field_relay.sav"
var hits_in_flight:=0
var previous_trips:=0

func go() -> void:
	graphical=DisplayServer.get_name()!="headless"
	goal=4
	folder="user://field_relay_%s/" % Time.get_datetime_string_from_system(true).replace(":","-")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	print("Данные ",ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.run.save_path=PAID
	var file:=FileAccess.open(PAID+".route",FileAccess.READ)
	if not file or not scene.begin(true) or not scene.run.d.mods.get("swift",false):
		printerr("Требуется покупка дрона в tests/field_swift.gd")
		quit(2)
		return
	targets.assign(file.get_var(false))
	file.close()
	session=scene.run
	session.save_path=ROUTE
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	_event("От покупки дрона")
	await _walk(Vector3(3.49,0.,targets[0].z-.27))
	if failed.is_empty(): await _relocate()
	for next in [3,4]:
		if not failed.is_empty(): break
		await _earn(next)
		if failed.is_empty():
			await _reload()
			_event("Загрузка после покупки %d" % next)
	_release()
	print("Удары во время рейсов ",hits_in_flight)
	if not failed.is_empty(): printerr(failed)
	_flush()
	quit(0 if failed.is_empty() else 2)

func _relocate() -> void:
	var old:Vector3=smelter.pos
	if not session.can_relocate() or S.weight(smelter.stock)>.001 or smelter.bill>.001:
		_fail("Платформа ещё занята")
		return
	_press("factory")
	await _advance(47)
	scene.ui._action("tab","network")
	await _advance(108)
	if scene.ui.page!="network" or session.d.stations[scene.ui.selected]!=smelter:
		_fail("Цех не показывает плавильню")
		return
	scene.ui._action("relocate",smelter.id)
	await _advance(30)
	_press("menu")
	await _advance(18)
	if smelter.pos==old or smelter.pos.distance_to(player.position)>14.:
		_fail("Не удалось перенести пустую плавильню")
		return
	_event("Перенос пустой плавильни "+str(smelter.pos))

func _visit() -> void:
	# Пока ждём докипания, остаёмся на месте рядом со станцией.
	var back:Vector3=player.position
	await _walk(smelter.pos+Vector3(-1.32,0.,-2.16))
	if not failed.is_empty(): return
	var limit:=frames+Engine.physics_ticks_per_second*28
	while frames<limit and failed.is_empty():
		if S.weight(session.d.swift.stock)<EPS and S.weight(smelter.stock)<EPS and S.weight(session.d.bag)<EPS:
			if smelter.bill>EPS:
				_press("transfer")
				await _advance(16)
			break
		if S.weight(session.d.bag)>EPS:
			_press("transfer")
			await _advance(8)
		await _advance()
	_event("Расчёт у плавильни")
	await _walk(back)
	if failed.is_empty(): await _relocate()

func _earn(next:int) -> void:
	var price:int=C.TOOLS[next][1]
	var begin:=_now()
	if next==4: _strip(3)
	var idle_since:=frames
	while session.d.money+EPS<price and failed.is_empty():
		if previous_trips!=session.d.swift.trips:
			previous_trips=session.d.swift.trips
			_event("Рейс %d" % previous_trips)
		if player.position.distance_to(smelter.pos)>35.:
			await _visit()
			continue
		if S.weight(session.d.bag)>session.value("bag")-EPS:
			if frames-idle_since>60*18: _fail("Задержка смены капсулы")
			await _advance()
			continue
		await _mine(false,true)
		idle_since=frames
		if session.d.swift.phase!="ready": hits_in_flight+=1
	if not failed.is_empty(): return
	_press("store")
	await _advance(180)
	if scene.ui.page!="tools" or scene.ui.selected!=next:
		_fail("Не выбран инструмент %d" % next)
		return
	var initial:float=session.d.money
	scene.ui._action("equip",next)
	await _advance(25)
	if session.d.tool!=next or scene.ui.page!="" or absf(initial-session.d.money-price)>.001:
		_fail("Ошибка оплаты %d" % next)
		return
	var end:=_now()
	_event("Куплено %s за %d ₽" % [C.TOOLS[next][0],price])
	var delta:={}
	for key in ["seconds","elapsed","frames","metres","clicks","hits","skipped","wait","travel","aiming","mined","sold","earned","trips"]:
		delta[key]=end[key]-begin[key]
	print("КУПЛЕНО ",delta)
