extends "res://tests/field_heat_drive.gd"
## Живая дальняя поездка до соляного поля без перестановки игрока или
## машины. Подменён только испытательный бюджет.
const SLOT="user://field_heat_salt.sav"

func _start() -> void:
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.set_process_input(false)
	run=game.run
	run.save_path=SLOT
	game.prefs.save_path="user://field_heat_salt_prefs.cfg"
	game.prefs.opts.autosave=false
	game.prefs.opts.quality=0
	game.prefs.opts.motion=false
	game.configure()
	if _ok(game.begin(false),"новая игра"):
		game.ui.visible=false
		await _route()
	print("Поле соли · проверок ",checks," · ошибок ",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures==0 else 2)

func _route() -> void:
	run.d.money=10000000.
	_ok(run.equip(1),"скребок")
	for key in ["melt","speed","yield","tank"]:
		while run.upgrade_cost(key)>0.:
			if not _ok(run.improve(key),"получение "+key):return
	_ok(run.prototype("geyser"),"контур")
	for key in ["heat_drive","heat_reserve","heat_idle","heat_nozzle","heat_boost","heat_salt"]:
		while run.quote(key)>0:
			if not _ok(run.invest(key),key):return
	kind=5
	game.fleet.call_vehicle(kind)
	await _frames(8)
	game.fleet.mount(kind)
	await _frames(6)
	if not _ok(run.d.riding==kind,"«Вихрь»"):return
	var v:Dictionary=run.vehicle(kind)
	var index:=0
	for k in C.COUNT:
		if C.sort_id(k)==3 and C.thickness(k)>1.25:
			index=k
			break
	if not _ok(index>0,"солёное поле"):return
	var pos:Vector3=v.pos
	var destination:float=-20.*index
	var maximum:float=C.VEHICLES[kind][3]*run.value("speed")*1.1
	var braking:=maximum*maximum/(2.*26.)
	var max_fields:=0
	var time:float=run.d.elapsed
	var start:=Time.get_ticks_usec()
	var samples:=[]
	var slow:=[]
	var stamp:=start
	Input.action_press("sprint")
	Input.action_press("north")
	for tick in 13800:
		if v.pos.z<=destination+braking:break
		await physics_frame
		var instant:=Time.get_ticks_usec()
		var ms:float=(instant-stamp)*.001
		samples.append(ms)
		if ms>32.:
			slow.append([ms,v.pos.z])
		stamp=instant
		max_fields=maxi(max_fields,game.route.fields.size())
		if tick%1200==1199:print("Отметка %.1f м · %.2f с · тепло %.2f с"%[v.pos.z,run.d.elapsed-time,game.logistics.heat.stored(v)])
	Input.action_release("north")
	Input.action_release("sprint")
	await _frames(159)
	samples.sort()
	slow.sort_custom(func(a,b):return a[0]>b[0])
	print("Замедления свыше 32 мс · ",slow.size()," · миллисекунды и позиция ",slow.slice(0,6))
	print("Поле № %03d · пройдено %.2f м за %.2f с игры и %.2f с расчёта · активных полей %d · шаг %.2f мс, 99-й перцентиль %.2f мс, максимум %.2f мс"%[index+1,pos.distance_to(v.pos),run.d.elapsed-time,(Time.get_ticks_usec()-start)*.000001,max_fields,samples[samples.size()/2],samples[floori(samples.size()*.99)],samples.back()])
	if not _ok(C.index_at(v.pos.z)==index and run.ice_kind(index)==3,"прибытие по траектории"):return
	_ok(game.logistics.heat.stored(v)==game.logistics.heat.capacity(),"полный заряд")
	if not _ok(await _target(),"цель из кабины"):return
	var crystals:int=run.d.crystals
	var price:float=run.price_per_litre(3)
	var before:float=run.d.money
	var mined:float=run.d.mined
	Input.action_press("sprint")
	_press("primary")
	await _frames(4)
	Input.action_release("sprint")
	var kg:float=run.d.mined-mined
	print("Солевой скол %.3f кг · в кузове %.3f кг · начислено %.3f кг"%[kg,S.weight(v.stock),run.d.processed[3]])
	if not _ok(kg>=12000.,"крупный солевой скол"):return
	_mass()
	for i in 1900:
		if run.d.salt_kg>9720.:break
		await physics_frame
	var residue:float=run.d.salt_kg
	_ok(residue>9000. and residue<12000. and run.d.crystals==crystals,"незавершённый выпуск")
	if not _ok(game.save_game(),"запись перед кристаллом"):return
	for pass_id in 2:
		if pass_id==1:
			if not _ok(game.begin(true),"загрузка до выпуска"):return
			game.ui.visible=false
			_ok(run.d.salt_kg==residue and run.d.crystals==crystals,"возвращён остаток")
			v=run.vehicle(kind)
		for step in 5000:
			if S.weight(v.stock)<.00001:break
			await physics_frame
		_mass()
		var earned:int=run.d.crystals-crystals
		var expected:=floori((kg+.000001)/12000.)
		print("Выпуск %d · остаток в кузове %.3f кг · выручка %.2f ₽ · кристаллов %d · в фильтре %.3f кг"%[pass_id+1,S.weight(v.stock),run.d.money-before,earned,run.d.salt_kg])
		_ok(S.weight(v.stock)<.00001 and absf(kg-run.d.processed[3])<.0001,"весь сорт переработан")
		_ok(expected==earned and absf(run.d.salt_kg-(kg-12000.*earned))<.0001,"повторяемость")
		_ok(absf(run.d.money-before-kg*price)<.01,"стоимость воды")
	var after:int=run.d.crystals
	if not _ok(game.save_game() and game.begin(true),"загрузка после выпуска"):return
	await _frames(61)
	_ok(run.d.crystals==after and absf(run.d.money-before-kg*price)<.01,"однократная оплата")
	_mass()
