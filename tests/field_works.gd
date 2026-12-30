extends SceneTree
## Модули в игровой сцене. Выделен только испытательный бюджет. Покупки,
## размещение, привязка ленты, добыча и доставка проходят обычный путь.
const SAVE="user://field_works.sav"
const Kit=preload("res://hands/accessories.gd")
const Machine=preload("res://works/machine.gd")
const Project=preload("res://core/projects.gd")
var game
var run
var checks:=0
var failures:=0
var rack:=-1
var belt:=-1
var robots:=[]
var expected:=0.

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	_go.call_deferred()

func _ok(yes:bool,note:String) -> bool:
	checks+=1
	if not yes:
		failures+=1
		if failures<=15: printerr("ОШИБКА · ",note)
	return yes

func _go() -> void:
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.set_process_input(false)
	run=game.run
	run.save_path=SAVE
	game.prefs.save_path="user://field_works_prefs.cfg"
	if _ok(game.begin(false),"Начало новой игры"):
		await _play()
	print("Модули в игре · проверок ",checks," · ошибок ",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures==0 else 2)

func _wait(n:int=4) -> void:
	for k in n: await physics_frame
	await process_frame

func _play() -> void:
	await _wait(8)
	_ok(run.save_path==SAVE,"Отдельный слот")
	_ok(game.player.hands._mods==Vector4i.ZERO,"Без улучшений")
	run.d.money=10000000.
	for j in range(1,10):
		_ok(run.equip(j),"Покупка инструмента %d"%j)
	for key in ["boots","width","tempo","robot","drill","line","transfer","bag"]:
		_ok(run.improve(key),"Улучшение "+key)
	for key in ["dispatch","relay","swift"]:
		_ok(run.prototype(key),"Прототип "+key)
	_ok(run.invest("field_step"),"Шипы")
	game.player.select(1)
	var factory=game.logistics
	if not _ok(factory.build(1,Vector3(8.7,0.,4.7)),"Размещение контейнера"): return
	rack=run.d.stations.back().id
	if not _ok(factory.link(rack,0),"Монтаж ленты"): return
	belt=run.d.stations.back().id
	for kind in [3,4,5]:
		if not _ok(factory.build(kind,Vector3(9.7,0.,-3.1*(kind-3))),"Робот %d"%kind): return
		var device:Dictionary=run.d.stations.back()
		device.active=false
		robots.append(device.id)
	await _wait(28)
	_verify(0)
	for level in [1,2,3]:
		for key in ["field_aim","field_gloves","field_sharp","field_frost","line_buffer","line_furnace","relay_link","relay_pack"]:
			if Project.limit(key)<level: continue
			var cash:float=run.d.money
			var price:int=run.quote(key)
			_ok(run.invest(key),"Оплата %s, уровень %d"%[key,level])
			_ok(is_equal_approx(cash-price,run.d.money),"Цена "+key)
		await _wait(8)
		_verify(level)
	for id in 10:
		game.player.select(id)
		await _wait(22)
		_hand(id,3)
	var line:Dictionary=run.station(belt)
	line.active=false
	factory.layout_changed.emit()
	await _wait(6)
	var smelter=game.fleet.machines[0].model
	_ok(smelter._mod_levels==Vector2i.ZERO,"Отключение каскада без входящей ленты")
	line.active=true
	factory.layout_changed.emit()
	await _wait(6)
	_ok(smelter._mod_levels==Vector2i(2,0),"Возврат каскада")
	game.player.select(1)
	await _wait(22)
	run.toggle_part("field_aim")
	await _wait(5)
	var m=game.player.hands
	_ok(m._fittings[Kit.SIGHT].visible and not m._aim_on,"Выключенный указатель на месте")
	_ok(is_zero_approx(m._material.get_shader_parameter("sight")),"Питание указателя выключено")
	# Добываем пробу со стороны первого вагона и везём в действующую
	# плавильню. Отправляем вручную, чтобы дождаться нужного кадра.
	run.d.swift.active=false
	run.d.swift.chosen=0
	# Узел «Север» требует пневморукава. Выходим из его радиуса 6 м,
	# иначе в первый же такт пневморукав обгонит ручную отправку.
	game.player.gamepad_walk=Vector2.UP.rotated(game.player.yaw)
	for step in 155:
		if game.player.position.z<-.45: break
		await physics_frame
	game.player.gamepad_walk=Vector2.ZERO
	await _wait(11)
	_ok(factory.nearest(game.player.position,[0,1],run.value("transfer")).is_empty(),"Вне радиуса пневморукава")
	var view:=Vector3(2.03,1.93,game.player.position.z-.71)
	var aim:Vector3=(view-game.player.camera.global_position).normalized()
	var diff:=Vector2(wrapf(atan2(-aim.x,-aim.z)-game.player.yaw,-PI,PI),asin(aim.y)-game.player.pitch)
	var move:=InputEventMouseMotion.new()
	move.relative=Vector2(-diff.x,diff.y*(1. if game.prefs.opts.inverse else -1.))/(game.prefs.opts.sensitivity*.011)
	game.player.event(move)
	await _wait(3)
	var hit:Dictionary=game.player.look_ray(run.range_of(1))
	print("Прицел ",game.player.camera.global_position," → ",hit.get("position",Vector3.ZERO)," · слой ",hit.collider.collision_layer if not hit.is_empty() else 0)
	game.player.miner.press(false)
	await _wait(21)
	var load_kg:float=run.weight(run.d.bag)
	_ok(load_kg>.01 and is_equal_approx(load_kg,run.d.manual),"Настоящий скол для дрона")
	_ok(m._coverage()>.01,"На скребке осел лёд после скола")
	run.d.swift.active=true
	_ok(factory.send_capsule(game.player.position,true),"Вылет дрона")
	await _wait(3)
	_ok(factory.swarm.reserved(0) and smelter._incoming,"Метка груза в пути")
	_ok(smelter._body.get_shader_parameter("incoming"),"Фонарь на плавильне")
	_ok(not game.fleet.machines[rack].model._incoming,"Пустой канал контейнера")
	game.open_menu("pause")
	var moment:float=run.d.elapsed
	var frame:float=smelter._time
	var drone_position:Vector3=run.d.swift.pos
	await _wait(15)
	_ok(not m._visible and moment==run.d.elapsed and frame==smelter._time,"Пауза останавливает расчёт и анимацию")
	_ok(drone_position==run.d.swift.pos and factory.swarm.reserved(0),"Пауза сохраняет назначение")
	game.close_menu()
	await _wait(2)
	_ok(m._visible and smelter._time>frame,"Возврат из паузы")
	expected=run.d.money
	if not _ok(game.save_game(),"Запись устройства и улучшений"): return
	if not _ok(game.begin(true),"Восстановление игры"):return
	await _wait(4)
	var restored=game.fleet.machines[0].model
	_ok(is_zero_approx(game.player.hands._coverage()),"Следы на кромке не записываются как ресурсы")
	_ok(restored._incoming and game.logistics.swarm.reserved(0),"Назначение после загрузки")
	var above:=0
	var margin:=10.
	for i in 120:
		if not game.logistics.swarm.reserved(0) and run.d.swift.timer<.18: break
		await _wait(1)
		var drone=game.fleet.hangar.primary
		var local:Vector3=restored.to_local(drone.global_position)
		var size:Vector3=restored.size_box()
		if absf(local.x)<.5*size.x+.28 and absf(local.z)<.5*size.z+.28:
			above+=1
			margin=minf(margin,local.y-size.y)
	_ok(above>1 and margin>.13,"Пролёт над каскадом котлов")
	print("Проход над котлами · запас %.3f м, кадров %d · высота %.3f м"%[margin,above,restored.size_box().y])
	_ok(not restored._incoming and not game.logistics.swarm.reserved(0),"После разгрузки сигнал погас")
	_ok(is_equal_approx(run.d.swift.total,load_kg) and run.d.swift.trips==1,"Единственная подтверждённая разгрузка")
	print("Настоящая добыча и рейс через загрузку · %.3f кг"%load_kg)
	_ok(is_equal_approx(run.d.money,expected),"Загрузка без повторной оплаты")
	_ok(not game.player.hands._aim_on and run.tier("field_aim")==1,"Запомнено выключение")
	run.toggle_part("field_aim")
	await _wait(4)
	_verify(3)
	var deck=game.fleet.hangar
	var around:=get_nodes_in_group(Machine.CLEARANCE_GROUP)
	var storage=game.fleet.machines[rack].model
	for step in range(-5,6):
		var start:Vector3=storage.global_position+Vector3(step*.211,1.67,.065)
		var route:Vector3=deck._above_stations(deck.to_local(start),around)
		var final:Vector3=storage.to_local(deck.to_global(route))
		_ok(final.y>=storage.size_box().y+.125,"Высота пролёта над ярусами")
	_ok(game.player.hands._aim_on,"Указатель включён повторно")
	var available:=0
	for id in 10:
		for slot in 5:
			for j in range(1,Kit.count(slot,id)+1):
				var key:=Kit.key(slot,id,j)
				var file:="res://hands/baked/"+key+".res"
				_ok(ResourceLoader.exists(file),"Сетка "+file)
				var mesh:ArrayMesh=load(file)
				_ok(mesh!=null and mesh.get_surface_count()==1,"Материал "+file)
				available+=1
	print("Покупки и загрузка · проверено креплений ",available," · комплектов 10 · станций ",run.d.stations.size())

func _verify(level:int) -> void:
	_hand(1,level)
	for id in [0,rack]+robots:
		if not _ok(game.fleet.machines.has(id),"Нет оборудования %d"%id): continue
		var item=game.fleet.machines[id].model
		var n:=mini(2,level)
		var expected_levels:=Vector2i(n,level)
		if id==0: expected_levels=Vector2i(n,0)
		if id==rack: expected_levels=Vector2i(level,0)
		_ok(expected_levels==item._mod_levels,"Устройство %d, уровень %d, получено %s"%[id,level,item._mod_levels])
		for slot in 2:
			var piece=item._extra_models[slot]
			var present:bool=is_instance_valid(piece) and piece.visible and piece.mesh!=null
			_ok(present==(expected_levels[slot]>0),"Отображение оборудования %d, модуль %d"%[id,slot])
		if id==rack or item.kind==3:
			var ratios:Vector4=item._body.get_shader_parameter("fractions")
			var key:="line_buffer" if id==rack else "relay_pack"
			_ok(is_equal_approx(ratios.x,Project.value(key,0)/run.amount(key)),"Наполнение нижнего бункера")

func _hand(id:int,level:int) -> void:
	var m=game.player.hands
	if not _ok(m._current==id,"Орудие %d в руке"%id): return
	_ok(m._mods==Vector4i(level,level,mini(level,1),mini(level,2)),"Уровни на руках")
	for i in m._fittings.size():
		var slot:int=Kit.BRACE if i==5 else i
		var number:=mini(level,Kit.count(slot,id))
		if i==5 and not m._gloves[1].visible: number=0
		var part=m._fittings[i]
		_ok(m._fit_keys[i]==Kit.key(slot,id,number),"Блок %d орудия %d"%[i,id])
		_ok((is_instance_valid(part) and part.visible and part.mesh!=null)==(number>0),"Видимость %d, узел %d"%[id,i])
