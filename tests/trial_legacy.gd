extends "res://tests/trial_base.gd"
## Только копии реальных контрольных точек 1.2.2. Ни перемещения игрока
## сценарием, ни изменения грузов, бюджета или купленного оборудования.
const COPIES := "res://.cache/trial123/seed/"

func _approach(seed_name:String) -> bool:
	var source := COPIES+seed_name+".sav"
	var ok := DirAccess.copy_absolute(ProjectSettings.globalize_path(source),ProjectSettings.globalize_path(slot))
	if not _check(ok==OK,"копия "+source) or not _begin(seed_name,true): return false
	var d:Dictionary = run.d
	print("  № 053–056 ",[run.clear_fraction(52),run.clear_fraction(53),run.clear_fraction(54),run.clear_fraction(55)]," | деньги ",d.money," | ", d.player," | кабина ",d.riding," | машины ",d.vehicles.map(func(v):return [v.kind,v.pos,S.weight(v.stock)]))
	_check(d.trial.is_empty() and not pilot.trial_status().visible,"старый формат без пробной смены")
	_audit("Старт")
	await _frames(8)
	var start:Vector3 = game.player.position
	var drive := "north" if start.z>CENTRE.z else "south"
	var direction := signf(start.z-CENTRE.z)
	if drive == "south":
		# На стоянке второй комбайн. Уходим внутрь свободного ряда.
		Input.action_press("west")
		await _frames(34)
		Input.action_release("west")
	var brake:float = run.amount("pilot_brake")
	Input.action_press(drive)
	for n in 5500:
		await physics_frame
		var speed:float = game.fleet.speed
		if (game.player.position.z-CENTRE.z)*direction <= speed*speed/(2.*brake): break
	Input.action_release(drive)
	await _frames(132)
	print("  Ход ",drive,"   ",start," → ",game.player.position,"   скорость ",game.fleet.speed)
	_audit("У оранжереи")
	return _check(C.index_at(game.player.position.z)==T.HOUSE,"вручную до оранжереи")

func _parked():
	if not await _approach("crossing_076"): return
	_check(announcements==0 and run.d.trial.is_empty(),"на очищенном участке нет сигнала")
	_key("map")
	await _frames(5)
	_check(not _button("trial_go") and not _button("trial_cancel"),"нет лишних кнопок")
	_key("map")
	_cycle()
	await _frames(7)
	_check(announcements==0 and not pilot.trial_status().visible,"подсказки не появляются при загрузке")

func _legacy():
	if not await _approach("crossing_003"): return
	var info:Dictionary = pilot.trial_status()
	_check(info.ready and info.visible and info.kind==F.BOREAL and announcements==1,"приглашение серийного «Борея»")
	_cycle()
	var before:Dictionary = run.d.progress.duplicate(true)
	var stock:float = run.d.mined
	var old_shift:float = run.d.shift_kg
	var origin:Vector3 = game.player.position
	_key("map")
	await _frames(6)
	if not _check(_button("trial_go") and game.ui.page=="" and pilot.trial_status().active,"старт с карты"): return
	var exit:Vector3 = game.player.position
	_check(run.d.riding==-1 and exit.distance_to(origin)>1.65,"выход из кабины")
	var midway := false
	for tick in 5200:
		await physics_frame
		if not pilot.shift_active(): break
		if not midway and pilot.trial_status().count==1 and run.d.shift.wait>.0:
			midway = true
			_cycle()
	info = pilot.trial_status()
	print("  Смена ",info,"   машина ",run.vehicle(F.BOREAL).pos)
	_check(midway and info.done and completions==1 and announcements==1,"восстановление в работе и одно завершение")
	_check(absf(run.d.shift_kg-old_shift-info.kg)<.00001 and absf(run.d.mined-stock-info.kg)<.00001,"масса по фактической выемке")
	_check(run.d.riding<0 and game.player.position.distance_to(exit)<.2,"игрок остался на месте")
	for i in C.COUNT:
		if T.in_range(i): _check(run.clear_fraction(i)==1. and S.Power.on(run.d,i),"лёд и свет № %03d"%(i+1))
		else: _check(run.clear_fraction(i)==before.get(i,.0),"границы смены № %03d"%(i+1))
	_audit("Итог")
	_cycle()
	await _frames(10)
	_check(receipts.size()==3 and not pilot.trial_status().visible,"ровно три выплаты и завершение")

func _test():
	if not _install("trial_legacy"):
		quit(2)
		return
	if "--first" not in args: await _parked()
	if "--late" not in args: await _legacy()
	await _finished("TRIAL_LEGACY")
