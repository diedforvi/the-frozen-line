extends "res://tests/trial_base.gd"
## Работа из кабины и с земли, перехват, совместимость с обычной сменой.

func _new(name:String,side:=1.):
	if not _begin(name): return
	run.earn(9000000.,"Испытательный бюджет")
	_check(run.equip(1),"скребок")
	var point := CENTRE
	point.x *= side
	game.player.warp(point,.0,-.08)
	game.route.sync(point,.16,true)
	await _frames(8)
	_check(not pilot.trial_status().visible and announcements==0,"нет приглашения, пока нет машины")
	_check(not pilot.trial_start() and run.d.vehicles.is_empty(),"проба не покупает технику")

func _machine(kind:int,seat:=true) -> Dictionary:
	game.fleet.call_vehicle(kind)
	var v:Dictionary = run.vehicle(kind)
	if not _check(not v.is_empty(),"машина куплена штатно"): return {}
	if seat: game.fleet.mount(kind)
	await _frames(8)
	_check((run.d.riding==kind) == seat,"управление в ожидаемом режиме")
	return v

func _map(action:String):
	if game.ui.page != "map": _key("map")
	await _frames(6)
	var seen:bool = game.ui.page == "map"
	_check(seen,"карта открыта назначенной клавишей")
	if not seen: return
	var found := _button(action)
	if not _check(found,"найдена кнопка "+action+" в карте у № %03d"%(game.ui.marker+1)):
		print(game.ui.buttons.map(func(b):return b[1]))
		return
	if game.ui.page != "": _key("map")
	await _frames(3)

func _complete(kind:int,reload_midway:=true,expect_full:=false,expected_announcements:=1):
	var saved := false
	var start:float = run.d.elapsed
	var before:Vector3 = game.player.position
	var prev:Vector3 = run.vehicle(kind).pos
	var elapsed := 0
	var peak := .0
	var steps := {}
	var capacity_stop := false
	while pilot.shift_active() and elapsed<6000:
		await physics_frame
		elapsed += 1
		var car:Dictionary = run.vehicle(kind)
		peak = maxf(peak,prev.distance_to(car.pos))
		prev = car.pos
		if not pilot.shift_active():
			if not expect_full or capacity_stop or pilot.trial_status().done: break
			capacity_stop = true
			_check(run.room(car)<3. and pilot.trial_status().count==2,"физический предел базового кузова")
			_check(run.d.levels.cargo==0 and not pilot.trial_status().done,"рама не куплена, часть заказа ещё доступна")
			_audit("Полный кузов")
			_cycle()
			_check(run.improve("cargo"),"покупка рамы по решению водителя")
			await _map("trial_go")
			_check(pilot.shift_active(),"после разгрузки владелец продолжил заказ")
			prev = run.vehicle(kind).pos
			continue
		var duty:Dictionary = run.d.shift
		steps[duty.step] = true
		if reload_midway and not saved and duty.wait>0. and run.d.trial.kg>0.:
			saved = true
			_key("map")
			var duty_at:Dictionary = duty.duplicate(true)
			var cash:float = run.d.money
			var cargo:Array = car.stock.duplicate()
			await _frames(11)
			_check(run.d.shift==duty_at and car.pos==prev,"на карте двигатель и задание стоят")
			_check(run.d.money==cash and car.stock==cargo,"на карте экономика стоит")
			_key("map")
			_cycle()
	var info:Dictionary = pilot.trial_status()
	print("  %.2f с   проходы %s   ход за такт %.3f м   снято %.4f кг   место %s"%[run.d.elapsed-start,steps.keys(),peak,info.kg,prev])
	_check(not pilot.shift_active() and info.done and not info.visible,"смена завершена, напоминание скрыто")
	_check(peak<1.46,"машина не перескакивает между полями")
	_check(Vector2(game.player.position.x-before.x,game.player.position.z-before.z).length()<.09,"игрок остался на месте")
	_check(not reload_midway or saved,"загрузка во время резания")
	_check(not expect_full or capacity_stop,"прерывание по вместимости")
	_check(C.index_at(prev.z)==T.LAST,"машина ждёт у № 056")
	_check(run.vehicle(kind).drive==.0,"двигатель остановлен")
	_check(completions==1,"ровно одно итоговое сообщение")
	_check(absf(run.d.shift_kg-info.kg)<.00001,"масса смены по фактическим выемкам")
	_check(info.count==3 and info.kg>0.,"три свободных вагона")
	for i in range(T.FIRST,T.LAST+1):
		_check(S.Power.on(run.d,i),"горит свет у № %03d"%(i+1))
	_audit("Финиш")
	_cycle()
	await _frames(10)
	_check(not pilot.trial_start() and not pilot.trial_stop() and not pilot.shift_active(),"повтор недоступен")
	_check(completions==1 and announcements==expected_announcements,"повторы подсказок отсутствуют")

func _basic():
	await _new("Оранжерея · первый визит пешком, затем серийный «Борей»")
	_cycle()
	game.prefs.bind("map",KEY_U)
	var v:Dictionary = await _machine(F.BOREAL)
	var info:Dictionary = pilot.trial_status()
	_check(announcements==1 and info.ready and info.visible,"появилась одна подсказка")
	_check(not pilot.shift_start(v.kind,T.LAST),"нет допуска к произвольной работе")
	var cost:float = run.d.money
	var start:Vector3 = v.pos
	await _map("trial_go")
	if not _check(pilot.shift_active() and run.d.riding<0,"из кабины на снег, машина начала работу"): return
	_check(run.d.money==cost and run.d.mods.is_empty() and run.d.research.is_empty() and run.d.permits.is_empty(),"при запуске нет списаний и покупок")
	_check(not pilot.trial_start() and run.d.vehicles.size()==1,"повторное назначение запрещено")
	_check(v.pos!=start and game.fleet.vehicles[v.kind].body.collision_layer==1,"модель движется и доступна для посадки")
	_check(game.player.collision_layer==4 and game.player.collision_mask==3 and game.player.position.distance_to(start)>1.65,"капсула вне машины")
	await _complete(v.kind,true,true)
	_check(run.d.progress.size()==3 and receipts.size()==3,"нет добычи и наград за границей участка")
	_check(not pilot.shift_start(v.kind,60),"допуск остаётся закрытым")

func _equipped():
	_check(run.improve("cargo") and run.improve("speed") and run.prototype("pilot"),"базовый проект")
	for key in ["pilot_brake","pilot_track","pilot_track","pilot_cruise","pilot_scan","pilot_lamp","pilot_roof","pilot_blade","pilot_snow"]:
		_check(run.invest(key),key)

func _west():
	await _new("Левый борт · «Вихрь» с отвалом и порталом, перехват и отмена",-1.)
	_equipped()
	game.prefs.bind("interact",KEY_Y)
	var v := await _machine(F.VORTEX)
	_check(pilot.start(T.LAST),"из кабины уже начат обычный рейс")
	await _map("trial_go")
	if not _check(pilot.shift_active() and not pilot.active() and run.d.riding==-1,"кабина передана"): return
	_check(game.player.cross.get("collider")==game.fleet.vehicles[v.kind].body,"кабина под лучом сразу после выхода")
	_key("interact")
	_check(not pilot.shift_active() and run.d.riding==F.VORTEX,"перехват действием на переназначенной клавише")
	if run.d.riding!=F.VORTEX: return
	_key("interact")
	await _frames(8)
	_check(run.d.riding<0,"обычный выход")
	await _map("trial_go")
	for n in 180:
		if run.d.shift.get("wait",.0)>.0: break
		await physics_frame
	_check(run.d.shift.get("portal",false) and run.d.trial.kg>0.,"работают купленные детали")
	await _map("trial_cancel")
	_check(not pilot.shift_active() and pilot.trial_status().ready,"отмена с карты")
	var at:Vector3 = v.pos
	var kg:float = run.d.trial.kg
	var mined:float = run.d.mined
	_cycle()
	await _frames(28)
	_check(run.vehicle(v.kind).pos==at and run.d.mined==mined and run.d.trial.kg==kg,"после паузы нет работы")
	await _map("trial_go")
	_check(pilot.shift_active(),"после отмены доступен остаток")
	await _complete(v.kind)
	_check(run.d.progress.size()==3 and receipts.size()==3,"даже отвал не снимает № 053 и № 057")
	_check(absf(run.d.mined-run.d.trial.kg)<.00001,"масса отвала и головки")
	run.d.permits.shift = true
	_check(pilot.shift_start(v.kind,T.LAST+1),"настоящая смена доступна после пробной")
	_check(not pilot.trial_start() and not pilot.trial_stop() and pilot.shift_active(),"пробные кнопки не трогают постоянный заказ")
	await _frames(8)
	pilot.shift_stop()

func _safety():
	await _new("Недопустимый заказ и перехват до начала")
	var lynx := await _machine(F.LYNX)
	_check(not pilot.trial_status().visible and not pilot.trial_start(),"у «Рыси» нет пробной смены")
	_check(run.d.riding==lynx.kind,"водитель в кабине")
	_key("interact")
	game.player.warp(CENTRE,.0,.0)
	var v := await _machine(F.BOREAL,false)
	_check(announcements==1 and pilot.trial_status().ready,"первое приглашение с земли")
	run.d.permits.shift = true
	_check(not pilot.trial_start() and not pilot.trial_status().visible,"после открытия полной смены проба не вмешивается")
	run.d.permits.shift = false
	_check(pilot.trial_start(),"владелец пешком")
	var before:Vector3 = v.pos
	game.fleet.call_vehicle(v.kind)
	_check(run.d.vehicles.size()==2 and v.pos==before and pilot.shift_active(),"нельзя дублировать и перемещать исполнителя")
	run.d.shift.target = 106
	_check(game.save_game() and game.begin(true),"загрузка с выходом за пределы назначения")
	pilot = game.fleet.pilot
	_check(not pilot.shift_active() and run.vehicle(v.kind).drive==.0,"повреждённая цель снимает задание")
	_check(pilot.trial_start(),"тот же участок снова доступен")
	run.d.shift = {}
	_check(game.save_game() and game.begin(true),"загрузка с потерянным назначением")
	pilot = game.fleet.pilot
	_check(pilot.trial_start(),"в отсутствие назначения мотор не заблокирован")
	run.d.trial.kg = NAN
	_check(game.save_game() and game.begin(true),"загрузка с неверным журналом")
	pilot = game.fleet.pilot
	_check(not pilot.shift_active() and run.vehicle(v.kind).drive==.0 and run.d.trial.is_empty(),"некорректная запись не блокирует машину")
	_audit("Ошибочные назначения")

func _path():
	await _new("Остановка у человека и перекрытого пути")
	var v := await _machine(F.BOREAL,false)
	game.player.warp(v.pos+Vector3.FORWARD*3.47,PI,.0)
	var here:Vector3 = game.player.position
	_check(pilot.trial_start(),"назначение с земли")
	await _frames(53)
	_check(pilot.shift_active() and pilot.trial_status().phase=="Уступает дорогу","сначала уступает")
	await _frames(260)
	_check(not pilot.shift_active() and v.drive==.0 and run.d.mined==.0,"после ожидания безопасная остановка")
	_check(game.player.position.distance_to(here)<.05,"игрок не сдвинут")
	game.player.warp(CENTRE,.0,.0)
	for x in [4.57,7.53,10.49]:
		_check(game.logistics.build(0,Vector3(x,.0,-1050.)),"реальная постройка")
	_check(pilot.trial_start(),"повтор после приостановки")
	await _frames(180)
	_check(not pilot.shift_active() and v.pos.z> -1046.6 and run.d.mined==.0,"нет перескока через преграду")
	_check(pilot.trial_status().ready,"смена осталась доступной")
	game.fleet.mount(v.kind)
	_check(run.d.riding==v.kind,"машина доступна при тупике")
	_cycle()

func _exit_guard():
	await _new("Нет безопасного выхода, затем разворот")
	var v := await _machine(F.VORTEX)
	var shell := StaticBody3D.new()
	shell.position = v.pos
	for shape_size in [Vector3(.34,2.,9.),Vector3(5.,2.,.34)]:
		for side in [-1,1]:
			var wall := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = shape_size
			wall.shape = shape
			wall.position = Vector3(1.94*side,1.,.0) if shape_size.x<1. else Vector3(.0,1.,3.5*side)
			shell.add_child(wall)
	game.fleet.add_child(shell)
	for layer in [1,2]:
		shell.collision_layer = layer
		await _frames(3)
		_check(not pilot.trial_start(),"запрещён выход в занятое место на слое "+str(layer))
		_check(run.d.riding==v.kind and not pilot.shift_active(),"водитель остался за рулём")
	shell.queue_free()
	v.rot = PI
	await _frames(4)
	_check(pilot.trial_start(),"выход перед разворотом")
	await _frames(16)
	_check(pilot.trial_status().phase=="Разворот","свободно для разворота")
	_cycle()
	await _frames(101)
	_check(pilot.shift_active() and run.vehicle(v.kind).pos.z<v.pos.z,"начало движения после разворота")
	pilot.trial_stop()

func _drive(action:String,to:int):
	Input.action_press(action)
	for j in 290:
		if absf(game.player.position.z+C.STEP*to) < game.fleet.speed*game.fleet.speed/(2.*run.amount("pilot_brake")): break
		await physics_frame
	Input.action_release(action)
	await _frames(90)
	_check(C.index_at(game.player.position.z)==to,"прибытие к № %03d"%(to+1))

func _partial():
	await _new("Пропуск заранее чистого среднего вагона и выезд на станцию")
	var v := await _machine(F.VORTEX)
	await _drive("north",54)
	Input.action_press("primary")
	for j in 1200:
		if run.clear_fraction(54)>=1.: break
		await physics_frame
	Input.action_release("primary")
	await _drive("south",52)
	var owned:float = run.d.mined
	_check(owned>.0 and pilot.trial_status().count==1 and receipts.keys()==[54],"№ 055 уже свободен")
	await _map("trial_go")
	if not _check(pilot.shift_active(),"назначен остаток"): return
	_key("map")
	await _frames(5)
	if not _check(_button("move",0),"на станцию с карты"): return
	await _frames(35)
	_check(not game.fleet.vehicles.has(v.kind),"рабочая модель вне обзора")
	game.fleet.call_vehicle(F.SKI)
	game.fleet.mount(F.SKI)
	_check(run.d.riding==F.SKI and pilot.shift_active(),"можно занять другую кабину")
	await _complete(v.kind)
	_check(run.d.riding==F.SKI and run.d.best==54,"дальняя работа не переместила игрока")
	_check(absf(run.d.mined-owned-run.d.trial.kg)<.00001,"средний вагон не приписан смене")
	_check(receipts.size()==3 and game.route.remote.is_empty(),"пропуск среднего и возврат дальних полей")

func _reference() -> Array:
	var d:Dictionary = run.d
	return [d.money,d.production,d.processed,d.shift,d.trial,d.vehicles,d.player,d.progress,d.crystals,d.shift_kg]

func _suspend():
	await _new("Первый процесс · сохранение под нагрузкой")
	await _machine(F.VORTEX)
	await _map("trial_go")
	for n in 250:
		if run.d.trial.get("kg",.0)>1.: break
		await physics_frame
	if not _check(pilot.shift_active() and run.d.shift.wait>.0,"работает головка"): return
	_check(game.save_game() and game.save_game(),"две идентичные записи для проверки резервной копии")
	var ref := FileAccess.open(slot+".sample",FileAccess.WRITE)
	ref.store_var(_reference())
	ref.close()
	_audit("Перед выходом")
	# Обрыв имитируем только у текущего испытательного слота. Другая
	# партия и копии 1.2.2 не участвуют.
	var cut := FileAccess.open(slot,FileAccess.WRITE)
	cut.store_buffer("FRZN".to_ascii_buffer())
	cut.close()

func _resume():
	if not _begin("Второй процесс · восстановление из резервной копии",true): return
	var ref := FileAccess.open(slot+".sample",FileAccess.READ)
	if not _check(ref and run.from_backup,"открыта резервная копия обнаруженного обрыва"): return
	_check(ref.get_var(false)==_reference(),"деньги, массы, положение и задание совпали до первого такта")
	ref.close()
	await _complete(F.VORTEX,true,false,0)
	_check(receipts.size()==3,"нет повтора наград при перезапуске")

func _sync():
	await _new("Оранжерея после посещения салона проекциониста")
	_equipped()
	run.toggle_part("pilot_snow")
	var v := await _machine(F.VORTEX,false)
	# Награду № 462 задаём как условие сравнения. Головка, привод и лёд
	# работают на тех же уровнях оборудования в обеих частях опыта.
	run.d.discoveries[461] = true
	game.player.warp(CENTRE+Vector3.RIGHT*2.1,.0,.0)
	for demo in [true,false]:
		if demo:
			_check(pilot.trial_start(),"доступна проба после № 462")
			run.d.permits.shift = true
			_check(not pilot.shift_start(v.kind,T.LAST),"назначенный участок сохраняется при получении допуска")
		else:
			_check(not pilot.trial_start() and pilot.shift_start(v.kind,T.LAST),"дальше используется полный допуск")
		var rate := 1. if demo else 1.4
		var accel := .0
		for i in 200:
			await physics_frame
			if not pilot.shift_active(): break
			if is_zero_approx(accel): accel = absf(run.d.shift.speed)*60.
			if run.d.shift.wait>.0: break
		var wait:float = run.d.shift.get("wait",.0)
		print("  Проба ",demo,"   разгон %.2f м/с²   цикл %.4f с"%[accel,wait])
		_check(absf(accel-run.amount("pilot_track")*rate)<.001,"разгон при выбранном назначении")
		_check(absf(wait-.67/run.value("speed")/rate)<.001,"рабочий цикл при выбранном назначении")
		pilot.shift_stop()
		if demo: await _frames(42)
	_audit("Проба и полный допуск")

func _test():
	var restart := "--suspend" in args or "--resume" in args
	if not _install("trial_restart" if restart else "trial_main"):
		quit(2)
		return
	if restart:
		if "--suspend" in args: await _suspend()
		else: await _resume()
		await _finished("TRIAL_RESTART")
		return
	if "--sync" in args:
		await _sync()
		await _finished("TRIAL_SYNC")
		return
	if "--partial" not in args:
		await _basic()
		await _west()
		await _safety()
		await _path()
	await _exit_guard()
	await _partial()
	await _finished("TRIAL")
