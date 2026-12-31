extends "res://tests/field_hook_gear.gd"
## Шесть сортов проходят путь от зацепа до продажи. Сценарий переносит
## персонажа между удалёнными участками, но не присваивает ему лёд.
const CARGO_SLOT="user://field_hook_cargo.sav"
const FURNACE=Vector3(5.35,.04,8.05)

func _start() -> void:
	if not _create():return
	run.save_path=CARGO_SLOT
	if "swift" in flags:await _swift()
	elif "support" in flags:await _support_loss()
	elif "trip" in flags:await _journey()
	elif "sling" in flags:await _sling_save()
	elif "sorts" in flags:await _sorts()
	else:
		await _support_loss()
		await _swift()
		await _journey()
		await _sling_save()
		await _sorts()
	await _finish()

func _add_hammer(level:=1) -> void:
	_ok(run.improve("power"),"усиление")
	_buy(["hook_reach","hook_magnet"])
	for i in level:_buy(["hook_hammer"])

func _support_loss() -> void:
	for i in 2:
		await _fresh("Скол под крюком "+str(i),SUSPEND)
		if i:_buy(["hook_reach","hook_magnet"])
		await _tool(3)
		for j in 4:_ok(run.improve("bag"),"запас")
		await _face(WALL)
		_press("winch")
		await _stable()
		var p=game.player
		if not _ok(p.hooked and p.anchor.hanging and not p.anchor.metal,"начальный подвес"):continue
		await _face(p.hook)
		var total:float=game.route.fields[0].remaining_kg()
		_press("primary")
		await _frames(42)
		var field:float=game.route.fields[0].remaining_kg()
		print("Крепление после работы ледорубом · %.3f кг · металл "%run.d.mined,p.anchor.metal," · трос ",p.hooked," · точка ",p.hook)
		_ok(run.d.mined>.001 and absf(run.d.mined-total+field)<.002,"фактический скол")
		if i:
			_ok(p.hooked and p.anchor.metal and p.anchor.hanging,"перехват у борта")
		else:
			_ok(not p.hooked,"отцепление после скола опоры")
			await _frames(113)
			_ok(p.is_on_floor(),"приземление")
		_mass()

func _swift() -> void:
	await _fresh("Отбор проб в термокапсулу",SUSPEND)
	_add_hammer(2)
	_ok(run.improve("bag") and run.improve("boots") and run.prototype("swift"),"покупка дрона")
	await _frames(15)
	var capacity:float=run.value("bag")
	var p=game.player
	var initial:float=game.route.fields[0].remaining_kg()
	for z in [2.2,.06,-1.69]:
		await _at(HOME,Vector3(1.82,3.46,z))
		_press("winch")
		await _frames(14)
		_ok(p.hooked and p.anchor.latched,"выборка троса")
		_mass()
		if run.d.mined>=capacity-.005:break
		await _stable()
		_ok(p.hooked and p.anchor.hanging,"подвес для капсулы")
		_press("winch")
	print("Отправка · собрано %.3f из %.3f кг · фаза "%[run.d.mined,capacity],run.d.swift.phase)
	_ok(run.d.swift.phase=="to_station" and absf(S.weight(run.d.swift.stock)-capacity)<.005,"дрон в пути со всем грузом")
	_ok(absf(capacity-run.d.mined)<.005,"полная отправка, ограничение рюкзака")
	_ok(absf(initial-game.route.fields[0].remaining_kg()-run.d.mined)<.003,"нет остатка вне логистики")
	var u:Vector3=run.d.swift.pos
	var t:float=run.d.elapsed
	game.open_menu("pause")
	await _frames(49)
	_ok(u==run.d.swift.pos and t==run.d.elapsed,"пауза и дрон")
	game.close_menu()
	_ok(game.save_game() and game.begin(true),"запись в пути")
	await _frames(186)
	_mass()
	print("После загрузки · рейсов ",run.d.swift.trips," · доставлено %.3f кг"%run.d.swift.total)
	_ok(game.player.hooked and game.player.anchor.hanging,"подвес после записи")
	_ok(run.d.swift.trips==1 and absf(run.d.swift.total-capacity)<.005,"капсула доставила весь лёд")
	_ok(absf(capacity-run.d.mined)<.005 and S.weight(run.d.bag)<.0001,"нет повторной выдачи")

func _journey() -> void:
	await _fresh("Лебёдка в пути и на паузе")
	_buy(["hook_reach","hook_reach","hook_reach","hook_speed","hook_brake"])
	await _at(Vector3(8.65,.05,1.45),Vector3(2.03,3.28,-33.5))
	await _frames(29)
	_press("winch")
	await _frames(12)
	var p=game.player
	if not _ok(p.hooked and not p.anchor.latched,"полет наконечника"):return
	var cast:Vector3=p.cable.endpoint
	var flight:float=run.d.anchor.flight
	game.open_menu("pause")
	await _frames(36)
	_ok(cast==p.cable.endpoint and run.d.anchor.flight==flight,"замер полёта на паузе")
	game.close_menu()
	await _frames(46)
	if not _ok(p.hooked and p.anchor.latched,"выборка троса"):return
	var q:Vector3=p.position
	_ok(game.save_game() and game.begin(true),"запись в тяге")
	p=game.player
	for frame in 76:
		await physics_frame
		if "trace" in flags and (frame<8 or frame%7==0):
			print("Кадр ",frame," · подъём ",p.hooked," · ожидание ",p.anchor._waiting," · индекс ",p.anchor.index," · детали ",game.route.detailed.keys()," · скорость ",p.velocity," · фаза ",run.d.get("anchor",{}).get("mode","нет"))
		if p.position.z<q.z-.15:break
	print("Перезапуск тяги с ",q," до ",p.position," · ожидание ",p.anchor._waiting)
	_ok(p.hooked and p.anchor.latched and p.position.z<q.z-.15,"восстановление движения")
	_press("winch")
	await _frames(2)
	_ok(not p.hooked and p.anchor.braking,"срабатывание тормоза")
	_ok(game.save_game() and game.begin(true),"запись в снижении")
	await _frames(2)
	_ok(game.player.anchor.braking,"возврат тормоза")
	await _frames(141)
	_ok(game.player.is_on_floor() and not run.d.has("anchor"),"посадка после загрузки")
	_mass()

func _sling_save() -> void:
	group="Сохранение в броске"
	if not await _hang(["hook_reach","hook_reach","hook_sling"]):return
	var p=game.player
	await _aim(.19,.27)
	Input.action_press("sprint")
	_press("winch")
	Input.action_release("sprint")
	await _frames(24)
	if not _ok(not p.hooked and run.d.anchor.mode=="air" and run.d.anchor.span>.25,"полёт над составом"):return
	var speed:Vector3=p.velocity
	if not _ok(game.save_game() and game.begin(true),"запись в броске"):return
	p=game.player
	await _frames(2)
	_ok(p.velocity.distance_to(speed)<.7,"сохранение импульса")
	for frame in 123:
		await physics_frame
		if p.is_on_floor():break
	print("Перезапуск броска · крыша ",C.index_at(p.position.z)+1," · итог ",p.position)
	_ok(C.index_at(p.position.z)==1 and p.position.y>3.9 and not p.anchor.braking,"соседняя крыша после загрузки")
	_mass()

func _sorts() -> void:
	await _fresh("Сортировка всей линии",SUSPEND)
	_add_hammer()
	for n in 6:_ok(run.improve("bag") and run.improve("melt"),"доснащение")
	var target:=[]
	for k in 6:
		for i in C.COUNT:
			if C.sort_id(i)==k:
				target.append(i)
				break
	target.sort()
	_ok(target.size()==6,"доступны все сорта")
	for index:int in target:
		var kind:=C.sort_id(index)
		var z:float=-20.*index+2.2
		await _at(Vector3(6.7,.05,z),Vector3(1.92,3.28,z))
		var p=game.player
		var field=game.route.fields[index]
		if not _ok(not p.probe.is_empty() and p.probe.collider.get_meta("ice_id",-77)==index,"лёд у вагона "+str(index)):continue
		var original:float=field.remaining_kg()
		_press("winch")
		await _stable()
		var kg:float=run.d.bag[kind]
		print("№ %03d · %s · %.3f кг · убыль %.3f кг · высота %.3f м"%[index+1,C.ICE[kind],kg,original-field.remaining_kg(),p.position.y])
		_ok(kg>.001 and absf(original-field.remaining_kg()-kg)<.002,"образец "+C.ICE[kind])
		_ok(p.hooked and p.anchor.hanging,"доступ к борту на высоте")
		_mass()
		_press("winch")
	var cargo:Array=run.d.bag.duplicate()
	var total:float=S.weight(cargo)
	var expected:=.0
	for kind in 6:
		_ok(cargo[kind]>.0,"масса "+C.ICE[kind])
		expected+=cargo[kind]*run.price_per_litre(kind)
	await _at(FURNACE,run.station(0).pos+Vector3.UP)
	_ok(game.save_game() and game.begin(true),"проверка груза")
	await _frames(8)
	_ok(run.d.bag==cargo and run.d.hits==6,"состав сохранился")
	_press("transfer")
	_ok(run.station(0).stock==cargo and S.weight(run.d.bag)==.0,"выгрузка шести сортов")
	_mass()
	await _frames(ceilf(total/run.value("melt")*60.)+33)
	var bill:float=run.station(0).bill
	_press("transfer")
	_mass()
	print("Сортов ",target.size()," · суммарно %.3f кг · продано %.3f л, счёт %.3f ₽"%[total,run.d.sold,bill])
	_ok(absf(run.d.sold-total)<.0001 and absf(bill-expected)<.0001,"сумма по сортам")
