extends "res://tests/field_hook_gear.gd"
## Один пешеходный рейс без телепортации, от стартовой точки до плавильни.
## Условный бюджет только на снаряжение и ускорение теплообменника.
const WALK_SLOT="user://field_hook_walk.sav"

func _start() -> void:
	if not _create():return
	run.save_path=WALK_SLOT
	await _cycle()
	Input.action_release("north")
	await _finish()

func _walk(point:Vector3) -> bool:
	var p=game.player
	for attempt in 3:
		var step:Vector3=point-p.position
		step.y=0.
		if step.length()<.22:return true
		await _aim(atan2(-step.x,-step.z),.0)
		Input.action_press("north")
		for i in 286:
			await physics_frame
			var offset:Vector3=point-p.position
			offset.y=.0
			if offset.length()<=.26 or offset.dot(step)<.0:break
		Input.action_release("north")
		await _frames(8)
	var result:Vector3=p.position
	result.y=point.y
	return _ok(point.distance_to(result)<.32,"пешком к цели")

func _cycle() -> void:
	group="Проверка с земли"
	if not _ok(game.begin(false),"новая партия"):return
	game.ui.visible="ui" in flags
	run.d.money=71000.
	_ok(run.equip(1),"скребок")
	game.player.switch()
	for key in ["power","jump","bag","melt","melt"]:_ok(run.improve(key),"покупка "+key)
	await _frames(23)
	var t:float=run.d.elapsed
	var clock:=Time.get_ticks_msec()
	if not await _walk(Vector3(5.26,.0,2.2)):return
	await _face(POINT)
	var p=game.player
	var initial:float=game.route.fields[0].remaining_kg()
	var distance:float=p.camera.global_position.distance_to(p.probe.position)
	print("Снег · положение ",p.position," · до цели %.3f м, скребок %.3f м"%[distance,run.range_of(1)])
	_press("winch")
	_press("primary")
	await _frames(36)
	_ok(not p.hooked and run.d.mined==.0,"выше досягаемости")
	_snap("20_ground")
	group="Работа на люльке"
	game.open_menu("tools")
	_ok(run.prototype("winch"),"покупка лебёдки")
	_buy(SUSPEND)
	game.close_menu()
	await _frames(7)
	var pull:float=run.d.elapsed
	_press("winch")
	for i in 156:
		await physics_frame
		if i==12:_snap("21_rise")
		if p.anchor.hanging:break
	if not _ok(p.anchor.hanging,"подъём к цели"):return
	print("Подъём %.3f с · точка "%[run.d.elapsed-pull],p.hook," · высота %.3f м"%p.position.y)
	await _frames(144)
	await _face(p.hook+Vector3(.0,-.69,-.87))
	_snap("22_hang")
	_press("primary")
	await _frames(17)
	_snap("23_stroke")
	await _frames(26)
	var first:float=run.d.mined
	_ok(first>.0 and p.anchor.hanging,"соскоб на высоте")
	_press("menu")
	var wait:float=run.d.elapsed
	var at:Vector3=p.position
	await _frames(65)
	_ok(game.ui.page=="pause" and run.d.elapsed==wait and p.position==at,"пауза")
	_ok(game.save_game() and game.begin(true),"запись посреди рейса")
	p=game.player
	await _frames(15)
	_ok(p.anchor.hanging and p.position.distance_to(at)<.03,"возобновление")
	await _face(p.hook+Vector3(.0,-.74,.81))
	_press("secondary")
	await _frames(18)
	_snap("24_second")
	await _frames(25)
	var kg:float=S.weight(run.d.bag)
	print("Два среза %.3f и %.3f кг · поле −%.3f кг · рюкзак %.3f кг"%[first,kg-first,initial-game.route.fields[0].remaining_kg(),kg])
	_ok(kg>first and absf(kg-initial+game.route.fields[0].remaining_kg())<.005,"два реальных среза")
	_mass()
	_press("winch")
	for n in 154:
		await physics_frame
		if p.is_on_floor():break
	if not _ok(p.is_on_floor() and not p.hooked,"спуск"):return
	group="Возвращение к котлу"
	if not await _walk(Vector3(5.70,.0,7.44)):return
	var station:Dictionary=run.station(0)
	await _face(station.pos+Vector3.UP*1.52)
	_snap("25_return")
	_press("transfer")
	_ok(S.weight(run.d.bag)<.001 and absf(kg-S.weight(station.stock))<.001,"передача в печь")
	_mass()
	print("Путь к котлу %.3f игровых секунд · положение "%[run.d.elapsed-t],p.position)
	for n in 1550:
		await physics_frame
		if S.weight(station.stock)<.00001:break
	var before:float=run.d.money
	_press("transfer")
	var receipt:float=run.d.money-before
	_ok(absf(kg-run.d.sold)<.0001 and absf(kg*run.price_per_litre(0)-receipt)<.0001,"продажа без потерь")
	_mass()
	await _frames(9)
	_snap("26_sale")
	_ok(game.save_game() and game.begin(true),"запись после сдачи")
	await _frames(19)
	_ok(not run.d.has("anchor") and not game.player.hooked and absf(kg-run.d.sold)<.0001,"конечная загрузка")
	_mass()
	print("Рейс %.3f игровых секунд · %.3f с на часах · вода %.3f л · выручка %.3f ₽"%[run.d.elapsed-t,(Time.get_ticks_msec()-clock)*.001,run.d.sold,receipt])
