extends "res://tests/field_lanes.gd"
## Зафиксированная позиция игрока на крыше, настоящий груз из соседнего
## вагона. Заказ, продажа, техника, «Стриж» и меню действуют в main.tscn.
const Mobile=preload("res://core/swarm.gd")
var reserved:=.0

func _full_bag() -> bool:
	var p=game.player
	var start:Vector3=p.position
	var yaw:float=p.yaw
	var pitch:float=p.pitch
	for n in 8:
		if S.weight(run.d.bag)>=run.value("bag")-.0001:break
		var z:=-(idx+1+n/2)*20.+(4.32 if n%2==0 else -4.32)
		await _place(Vector3(5.78,.09,z),Vector3(1.7,2.38,z))
		_view("Подготовка рюкзака")
		await _swing()
	var enough:=_ok(absf(S.weight(run.d.bag)-run.value("bag"))<.0001,"заполнить рюкзак")
	_mass()
	game.player.warp(start,yaw,pitch)
	game.route.sync(start,.1,true)
	await _frames(55)
	_view("С полным рюкзаком")
	return enough and _ok(not p.miner.preview().is_empty(),"режим при полном рюкзаке")

func _loaded() -> void:
	if not await _roof(108,false,4):return
	group="Полный рюкзак, свободная машина"
	if not await _full_bag():return
	_snapshot("filled")
	await _pair("filled","rotor","filled",true)

func _obstructions() -> void:
	if not await _roof(108,true,0):return
	group="Сани с неполным кузовом"
	if not await _full_bag():return
	var v:Dictionary=run.vehicle(0)
	var free:=17.312
	var bag:float=S.weight(run.d.bag)
	var sent:=S.move_stock(run.d.bag,v.stock,run.room(v)-free)
	_ok(absf(bag-S.weight(run.d.bag)-sent)<.0001,"подготовка саней из добытого груза")
	_ok(absf(run.room(v)-free)<.0001,"свободный объём")
	await _frames(9)
	_snapshot("sled")
	if not await _reload("sled"):return
	_view("Частичная загрузка")
	var start:=_account()
	var act:=await _swing()
	_weigh(start,_account(),run.ice_kind(idx),act.mass)
	_ok(start.bag==run.d.bag,"сумка не меняется")
	v=run.vehicle(0)
	_ok(absf(act.mass-free)<.0001,"только оставшееся место")
	_ok(run.room(v)<.0001,"полный кузов")
	await _frames(10)
	var p=game.player
	_ok(p.miner.preview().is_empty(),"при полном кузове доступен прежний режим")
	print("  Кузов · отложено %.3f кг, льда снято %.6f кг, занято %.6f кг, свободно %.6f кг"%[sent,act.mass,S.weight(v.stock),run.room(v)])
	_snapshot("sled_full")
	if not await _reload("sled"):return
	# Серия ПКМ удерживается гораздо дольше трёх обычных циклов.
	# По заполнении саней серии нельзя самопроизвольно менять режим.
	start=_account()
	Input.action_press("secondary")
	await _frames(168)
	Input.action_release("secondary")
	var hold_end:=_account()
	_weigh(start,hold_end,run.ice_kind(idx),free)
	_ok(hold_end.bag==start.bag and hold_end.hits-start.hits==1,"удержание не тратит рюкзак")
	_ok(game.player.miner.special_hint().contains("Отпустите"),"подсказка про смену режима")
	print("  Удержание · 2,8 с · %d скол · %.6f кг, рюкзак %+.3f кг"%[hold_end.hits-start.hits,hold_end.mass-start.mass,S.weight(hold_end.bag)-S.weight(start.bag)])
	await _frames(9)
	_ok(game.player.miner.special_hint().is_empty(),"после отпускания режим разблокирован")
	if not await _reload("sled_full"):return
	_ok(game.player.miner.preview().is_empty(),"после загрузки кузов по-прежнему полон")
	# Полный кузов при начале замаха оставляет прежнюю широкую выемку.
	var wide:=await _swing()
	_ok(wide.mass>.0 and wide.act.is_empty(),"прежняя шапка")
	# Потеря получателя между нажатием и контактом не меняет режим.
	for cause:String in ["остановка","заполнение","сход с линии","меню","смена инструмента"]:
		group=cause
		if not await _reload("sled"):return
		p=game.player
		start=_account()
		v=run.vehicle(0)
		_press("secondary")
		await _frames(5)
		_ok(not p.miner._technique.selected.is_empty(),"состояние замаха")
		match cause:
			"остановка":v.active=false
			"заполнение":S.move_stock(run.d.bag,v.stock,run.room(v))
			"сход с линии":await _aim(-PI*.5,-.51)
			"меню":
				game.open_menu("pause")
				var clock:float=run.d.elapsed
				var paused:=_account()
				await _frames(97)
				_check_restored(paused,_account())
				_ok(run.d.elapsed==clock,"в меню останавливается время")
				game.close_menu()
			"смена инструмента":p.select(8)
		await _frames(72)
		_weigh(start,_account(),run.ice_kind(idx),.0)
		_ok(start.hits==run.d.hits,"за отмену нет ударов в статистике")
		_ok(start.money==run.d.money,"за отмену нет выплаты")
		print("  Отмена · ",cause," · сохранено ",run.d.mined," кг")
	# Движение и вторая смена. Меняем только признак занятости на один
	# вызов проверки, без такта экономики и без записи этих фикстур.
	if not await _reload("sled"):return
	p=game.player
	v=run.vehicle(0)
	var technique=p.miner._technique
	var spot:Vector3=p.probe.position
	_ok(technique._receiver(spot,0).vehicle==0,"сани доступны")
	v.drive=.14
	_ok(technique._receiver(spot,0).is_empty(),"машина едет")
	v.drive=.0
	var old_shift:Dictionary=run.d.shift.duplicate(true)
	run.d.shift.kind=0
	_ok(technique._receiver(spot,0).is_empty(),"машина занята сменой")
	run.d.shift=old_shift
	_ok(technique._receiver(spot+Vector3.BACK*29.,0).is_empty(),"дальше 14 м")
	_ok(technique._receiver(Vector3(spot.x,.0,spot.z),0).is_empty(),"машина сверху")

func _dock() -> void:
	if not await _roof(108,false,4):return
	if not await _full_bag():return
	group="Посадочная палуба"
	_ok(run.prototype("swift"),"покупка Стрижа")
	for mod:String in ["swift_grab","swift_lift","swift_dock"]:_ok(run.invest(mod),"покупка "+mod)
	var v=run.vehicle(4)
	var start:=_account()
	var p=game.player
	var tech=p.miner._technique
	for n in 130:
		await physics_frame
		if run.d.swift.phase=="to_station":break
	_ok(run.d.swift.phase=="to_station","рейс отправлен")
	_ok(run.d.swift.delivery==Mobile.GARAGE-4,"адрес палубы")
	reserved=S.weight(run.d.swift.stock)
	_ok(absf(reserved-run.value("bag"))<.0001,"вылет со всем грузом")
	var capacity:float=tech._receiver(p.probe.position,4).capacity
	_ok(absf(run.intake_space(v)-capacity)<.0001,"в прицеле место с учётом брони")
	_ok(absf(run.room(v)-reserved-capacity)<.0001,"зарезервировано")
	print("  Стриж в воздухе · фактически %.3f кг, зарезервировано %.3f кг, для реза %.3f кг"%[run.room(v),reserved,capacity])
	_snapshot("flight")
	if not await _reload("flight"):return
	v=run.vehicle(4)
	tech=game.player.miner._technique
	capacity=tech._receiver(game.player.probe.position,4).capacity
	_ok(absf(run.room(v)-S.weight(run.d.swift.stock)-capacity)<.0001,"резерв после загрузки")
	var before:=_account()
	var act:=await _swing()
	_ok(act.mass>0. and act.act.get("vehicle",-1)==4,"работа с палубой")
	_weigh(before,_account(),run.ice_kind(idx),act.mass)
	for j in 160:
		if S.weight(run.d.swift.stock)<.0001:break
		await physics_frame
	await _settle(4)
	var after:=_account()
	var bill:=.0
	for k in 6:
		bill+=(start.bag[k]+(act.mass if k==run.ice_kind(idx) else .0))*run.price_per_litre(k)
	_ok(absf((after.money-start.money)-bill)<.0001,"оплачены оба груза")
	_ok(absf(after.sold-start.sold-reserved-act.mass)<.0001,"вода из обоих грузов")
	_ok(S.weight(run.d.swift.stock)<.0001,"дрон разгружен")
	print("  Вместе · %.3f кг из рейса + %.3f кг с крыши = %.6f л · %.6f ₽"%[reserved,act.mass,after.sold-start.sold,after.money-start.money])
	_mass()

func _cells(density:Density) -> float:
	var sum:=.0
	for sample in density.values:sum+=sample
	return sum*Density.SAMPLE_MASS

func _final_density(before:Dictionary,shape:Dictionary,result:Dictionary) -> float:
	# Дополнительный повтор исключительно на независимой копии клеток.
	# Уменьшение базы процента отодвигает порог завершения за последний
	# скол. Исходная плотность, точка, направление и радиусы идентичны.
	var clone:=Density.new()
	clone.setup(idx,C.thickness(idx),shape)
	var first:=_cells(clone)
	var limit:=clone.initial_kg*Density.RESIDUE
	clone.initial_kg=.00001
	var actual:=.0
	var action:Dictionary=result.act
	var cap:float=run.value("bag")-S.weight(before.bag)
	for site:Vector3 in action.sites:
		var g:Array=game.player.miner._technique._geometry(action,site)
		var center:Vector3=g[0]-game.route.fields[idx].global_position
		actual+=clone.cut(center,g[1],cap-actual,g[3])
	var second:=_cells(clone)
	_ok(absf(actual-result.mass)<.0001,"вес повторной выемки")
	_ok(absf(first-second-actual)<.0003,"независимый интеграл плотностей")
	_ok(second<=limit+.001,"остаток ниже порога завершения")
	print("  Контроль плотности · %.6f − %.6f = %.6f кг · начислено %.6f кг · порог %.6f кг"%[first,second,first-second,actual,limit])
	return clone.left_kg

func _finish_car() -> void:
	if not await _prep_side(108):return
	group="Последний участок"
	var z:float=-20.*idx
	var v=run.vehicle(5)
	var gap:float=float(flags[0]) if flags[0].is_valid_float() else 7.24
	var removed:float=game.fleet.work(v,idx,true,false,z-gap)
	await _settle(5)
	removed+=game.fleet.work(v,idx,true,false,z+gap)
	_ok(removed>.0,"работа у второго торца")
	await _settle(5)
	await _place(Vector3(5.63,.18,z+3.66),Vector3(1.53,1.67,z+3.7))
	_snapshot("last")
	if not await _reload("last"):return
	var state:=_account()
	for n in 36:
		if run.clear_fraction(idx)>=1.:break
		var along:=3.7 if n%2==0 else -3.7
		if n>0:await _place(Vector3(5.63,.18,z+along),Vector3(1.53,1.67,z+along))
		_view("Кромка")
		if game.player.miner.preview().is_empty():continue
		var before:=_account()
		var saved:Dictionary=game.route.fields[idx].get_state()
		var result:=await _swing()
		var after:=_account()
		var unpaid:=_final_density(before,saved,result) if after.progress==1. else .0
		_weigh(before,after,run.ice_kind(idx),result.mass,false,unpaid)
		_ok(result.act.get("mode")=="echo","последний проход по стали")
		if after.progress==1.:
			_ok(result.act.sites.size()>1,"последним стал отражённый импульс")
			print("  Финишных точек ",result.act.sites.size()," · на борту неоплаченная изморозь %.6f кг"%after.rime)
		print("  Осталось на поле %.6f кг, автор %s, очищено %.8f"%[after.left,after.author,after.progress])
		if S.weight(run.d.bag)>run.value("bag")-.1:
			await _place(v.pos+Vector3(2.42,.19,.0),v.pos+Vector3.UP)
			_press("transfer")
			await _settle(5)
	var end:=_account()
	_ok(end.cleared==state.cleared+1 and end.progress==1. and end.left<.0001,"вагон готов")
	_ok(end.author=="player","закреплено ручное завершение")
	_ok(end.crystals==state.crystals+1,"кристалл один")
	var reward:=150+C.zone(idx)*155+mini(end.cleared,60)*22
	_ok(absf(end.money-state.money-reward)<.0001,"получена ровно одна награда")
	_snapshot("award")
	if not await _reload("award"):return
	_ok(game.player.miner.preview().is_empty(),"нет прицела по пустой обшивке")
	_ok(end.rime>.0 and absf(run.car_data(idx).rime_kg-end.rime)<.0001,"изморозь хранится отдельно")
	var missed:=await _swing()
	_ok(missed.mass==.0,"выработанное поле")
	_check_restored(end,_account())
	print("  Итог · снято %.6f кг, %+d ₽, %+d крист., автор %s, после загрузки и повтора %+.2f ₽"%[end.manual-state.manual,roundi(end.money-state.money),end.crystals-state.crystals,end.author,run.d.money-end.money])

func _start() -> void:
	if not _boot():return
	if flags.is_empty():flags=PackedStringArray(["loaded","sled","dock","award"])
	if "loaded" in flags:await _loaded()
	if "sled" in flags:await _obstructions()
	if "dock" in flags:await _dock()
	if "award" in flags:await _finish_car()
	print("Перехват · проверок ",checks," · кадров ",snaps," · ошибок ",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures==0 else 2)
