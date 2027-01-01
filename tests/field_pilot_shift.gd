extends SceneTree
## Вторая смена. Сторонний заказ не должен трогать водителя, камеру, его
## навеску или кузов. Два маршрута и два стрима льда в одной партии.
const S = preload("res://core/session.gd")
const C = preload("res://core/catalog.gd")
const F = preload("res://fleet/layout.gd")
const Heat = preload("res://core/heat.gd")
const SLOT := "user://field_pilot_shift.sav"
var game
var run
var pilot
var v:Dictionary
var kind:int
var text:String
var last:String
var checks := 0
var failed := 0
var loads := 0

func _initialize():
	if DisplayServer.get_name() != "headless":
		root.unfocusable = true
		root.mouse_passthrough = true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("_test")

func _ok(flag:bool,label:String):
	checks += 1
	if not flag:
		failed += 1
		if failed < 24: printerr("Ошибка | ",text," | ",label," | ",last)

func _frames(n:int):
	for i in n: await physics_frame

func _place(k:int,at:int,side:float) -> Dictionary:
	var item := S.device(k,Vector3(side*7.7,.0,-C.STEP*at),k)
	item.vehicle = true
	run.d.vehicles.append(item)
	return item

func _new(label:String,id:int,index:int,side:=1.):
	text = label
	print("Вторая смена · ",label)
	_ok(game.begin(false),"новая партия")
	pilot = game.fleet.pilot
	kind = id
	run.d.money = 9000000.
	_ok(run.equip(1) and run.improve("cargo") and run.improve("speed") and run.prototype("pilot"),"базовый проект")
	for key in ["pilot_brake","pilot_track","pilot_cruise","pilot_scan","pilot_lamp","pilot_roof","pilot_blade"]:
		_ok(run.invest(key),key)
	v = _place(kind,index,side)
	game.logistics.layout_changed.emit()
	await _frames(8)

func _cycle():
	var before:Dictionary = run.d.shift.duplicate(true)
	var first:Dictionary = run.d.pilot.duplicate(true)
	var kg:float = run.d.mined
	var store:Array = v.stock.duplicate()
	var pos:Vector3 = v.pos
	var driver:int = run.d.riding
	var at:Vector3 = game.player.position
	_ok(game.save_game() and game.begin(true),"загрузка")
	loads += 1
	pilot = game.fleet.pilot
	v = run.vehicle(kind)
	_ok(before==run.d.shift and first==run.d.pilot,"два независимых заказа")
	_ok(pos==v.pos and v.stock==store and run.d.mined==kg,"положение и масса")
	_ok(run.d.riding==driver and game.player.position.distance_to(at)<.03,"игрок в той же точке")

func _balance():
	for i in v.stock.size():
		_ok(absf(run.d.production[i]-v.stock[i]-run.d.processed[i])<.0001,"остаток сорта "+str(i))
	_ok(absf(run.d.mined-S.weight(v.stock)-run.d.melted)<.0001,"вся добытая масса")
	_ok(S.weight(v.stock)<=C.VEHICLES[kind][2]*run.value("cargo")+.0001,"вместимость")

func _gate():
	await _new("Допуск, управление, свободная машина",F.BOREAL,0)
	_place(F.SKI,1,1.)
	_place(F.LYNX,7,1.)
	_ok(not pilot.shift_start(kind,1),"без допуска")
	run.d.permits.shift = true
	run.toggle_part("pilot_blade")
	_ok(not pilot.shift_start(kind,1),"без захвата")
	run.toggle_part("pilot_blade")
	_ok(not pilot.shift_start(F.SKI,1) and not pilot.shift_start(kind,500) and not pilot.shift_start(kind,-1),"подходящая техника и цель")
	_ok(pilot.shift_choices()==[F.LYNX,F.BOREAL],"свободная техника")
	var at:Vector3 = v.pos
	_ok(pilot.shift_start(kind,1),"первое назначение")
	_ok(not pilot.shift_start(F.LYNX,9) and pilot.shift_choices()==[F.LYNX],"доступен один заказ")
	game.fleet.call_vehicle(kind)
	_ok(v.pos==at and pilot.shift_active(),"перевызов не перемещает машину")
	await _frames(9)
	var state:Dictionary = pilot.shift_status()
	_ok(state.kind==kind and state.target==1 and state.current==0 and state.capacity==run.room(v),"данные карты")
	_ok(v.pos!=at and game.fleet.vehicles[kind].node.position==v.pos,"движение видимой модели")
	_ok(game.fleet.vehicles[kind].body.collision_layer==1,"доступна для посадки")
	game.player.warp(v.pos+Vector3.RIGHT*2.35,.0,.0)
	game.fleet.mount(kind)
	_ok(not pilot.shift_active() and run.d.riding==kind and run.d.shift.is_empty(),"водитель принял управление")
	_ok(not pilot.shift_start(kind,2),"нельзя назначить собственную машину")
	await _frames(25)
	_ok(is_zero_approx(run.d.mined),"нет скрытой работы при перехвате")
	game.fleet.dismount()
	_ok(pilot.shift_start(kind,2),"повторный заказ")
	await _frames(5)
	pilot.shift_stop("Прервано")
	var halted:Vector3 = v.pos
	_cycle()
	await _frames(20)
	_ok(v.pos==halted and is_zero_approx(v.drive) and not pilot.shift_active(),"остановка сохраняется")

func _work(index:int,to:int,side:float,away:bool) -> Vector2:
	await _new("Поля %03d…%03d"%[index+1,to+1],F.VORTEX,index,side)
	# Отдельный полигон производительности на открытых участках.
	preload("res://tests/line_fixture.gd").clearances(run.d)
	game.route.release_head()
	run.d.permits.shift = true
	if away:
		var own := _place(F.SKI,0,-1.)
		game.player.warp(own.pos+Vector3.LEFT*2.,.0,-.17)
		game.fleet.mount(F.SKI)
		_ok(pilot.start(6,false),"маршрут водителя")
	var player_pos:Vector3 = game.player.position
	var yaw:float = game.player.yaw
	_ok(pilot.shift_start(kind,to),"поручение")
	var loaded := false
	var after := false
	var shown := false
	var frames := 0
	var impacts := 0
	var prev := .0
	var cap:float = C.VEHICLES[kind][3]*run.value("speed")*run.amount("pilot_cruise")
	var old:Vector3 = v.pos
	var remote := false
	while pilot.shift_active() and frames < 5700:
		await physics_frame
		frames += 1
		_ok(v.pos.distance_to(old)<=cap/60.+.008,"непрерывный ход установки")
		old = v.pos
		_ok(game.fleet.target.is_zero_approx() and game.player.hit_amount==.0,"чужая работа не меняет прицел")
		if not away:
			_ok(game.player.position.distance_to(player_pos)<.14 and absf(game.player.yaw-yaw)<.001,"игрок остался на месте")
			if game.fleet.vehicles.has(kind):
				var car = game.fleet.vehicles[kind]
				_ok(car.node.position==v.pos and car.body.collision_layer==1,"модель и тело следуют за заказом")
				if car.model._arm._spread>.97: shown = true
		else:
			_ok(not game.fleet.vehicles.has(kind) and run.d.riding==F.SKI,"поле за горизонтом")
			if not game.route.remote.is_empty(): remote = true
		if run.d.mined > prev:
			prev = run.d.mined
			impacts += 1
			_balance()
			if not loaded:
				if away: _ok(pilot.active(),"два работающих задания")
				_cycle()
				loaded = true
				var snapshot:Dictionary = run.d.shift.duplicate(true)
				game.open_menu("map")
				await _frames(12)
				_ok(run.d.shift==snapshot and v.pos==old and run.d.mined==prev,"пауза останавливает заказ")
				game.close_menu()
		if loaded and not after and pilot.shift_active() and absf(run.d.shift.speed)>7.:
			_cycle()
			after = true
	_ok(not pilot.shift_active() and run.d.shift.is_empty() and loaded and after,"заказ завершён")
	_ok(absf(v.pos.z+C.STEP*to)<.005 and is_zero_approx(v.drive),"стоянка у конечного вагона")
	for i in range(mini(index,to),maxi(index,to)+1):
		_ok(run.clear_fraction(i)>=1. and run.car_data(i).get("powered",false),"расчищен № %03d"%(i+1))
	if away:
		_ok(remote and game.route.remote.is_empty(),"ячейки вдали созданы и отпущены")
		_ok(run.d.riding==F.SKI and absf(game.player.position.z+120.)<.01 and run.d.best==6,"водитель в своей машине, удалённые вагоны не посещены")
		_ok(is_zero_approx(S.weight(run.vehicle(F.SKI).stock)),"груз только у исполнителя")
	else: _ok(shown,"видимая рама раскрывалась")
	_balance()
	_cycle()
	var finished:float = run.d.mined
	await _frames(8)
	_ok(finished==run.d.mined and not pilot.shift_start(kind,index),"нет повторного назначения на пустое поле")
	print("%.2f с   %.2f кг   %d сколов   осталось %.2f кг"%[frames/60.,run.d.mined,impacts,run.room(v)])
	return Vector2(frames,impacts)

func _arrival():
	await _new("Смена уровня детализации и перехват",F.BOREAL,151,-1.)
	run.d.permits.shift = true
	_ok(pilot.shift_start(kind,152),"дальний заказ")
	var n := 0
	while run.d.mined < .001 and n<210:
		await physics_frame
		n+=1
	_ok(game.route.remote.has(151),"вне обзора")
	if not game.route.remote.has(151): return
	var left:float = game.route.remote[151].remaining_kg()
	var kg:float = run.d.mined
	var p:Vector3 = v.pos+Vector3.LEFT*2.42
	game.player.warp(p,-PI*.5,-.22)
	game.route.sync(p,.1,true)
	game.fleet.refresh()
	_ok(not game.route.remote.has(151) and game.route.detailed.has(151),"передача ближнему полю")
	_ok(absf(game.route.fields[151].remaining_kg()-left)<.0001 and kg==run.d.mined,"передана точная масса")
	_ok(game.fleet.vehicles.has(kind) and game.fleet.vehicles[kind].node.position==v.pos,"видимость по прибытии")
	game.fleet.mount(kind)
	_ok(not pilot.shift_active() and run.d.riding==kind,"занята работающая машина")
	_cycle()
	await _frames(15)
	_ok(run.d.mined==kg and absf(game.route.fields[151].remaining_kg()-left)<.0001,"выемка сохранена без продолжения")
	_balance()

func _meeting(to:int):
	await _new("Два маршрута на одном борту до № %03d"%(to+1),F.BOREAL,6)
	var own := _place(F.VORTEX,0,1.)
	game.player.warp(own.pos+Vector3.RIGHT*2.,.0,-.17)
	game.fleet.mount(F.VORTEX)
	run.d.permits.shift = true
	_ok(pilot.shift_start(kind,to) and pilot.start(14,false),"поручение и ручной перегон")
	var margin := INF
	var frame := 0
	var width := .0
	var resumed := false
	var saved := false
	var held := false
	var last_pos:Vector3 = own.pos
	while pilot.active() and frame<1800:
		await physics_frame
		frame += 1
		var gap:Vector3 = (own.pos-v.pos).abs()-.5*(F.footprint(v)+F.footprint(own))
		margin = minf(margin,maxf(gap.x,gap.z))
		width = maxf(width,absf(last_pos.x-own.pos.x)*60.)
		last_pos = own.pos
		if pilot.shift_status().phase=="Уступает дорогу":
			held = true
			if not saved and gap.z<.0:
				_cycle()
				saved = true
				own = run.vehicle(F.VORTEX)
		elif held and pilot.shift_active(): resumed = true
	_ok(margin>=.0 and width<5.55,"зазор движущихся экипажей %.3f м   поперёк %.3f м/с"%[margin,width])
	print("Разъезд %.3f м   поперёк %.3f м/с   до № %03d"%[margin,width,C.index_at(own.pos.z)+1])
	_ok(not pilot.active() and C.index_at(own.pos.z)==14,"конец перегона")
	_ok(held and saved and resumed,"разъезд и возобновление работы")
	pilot.shift_stop()

func _manual():
	await _new("Ручная встреча на одной полосе",F.VORTEX,3)
	var own := _place(F.BOREAL,0,1.)
	game.player.warp(own.pos+Vector3.RIGHT*2.,.0,-.17)
	game.fleet.mount(F.BOREAL)
	run.d.permits.shift = true
	_ok(pilot.shift_start(kind,0),"встречное поручение")
	var margin := INF
	var width := .0
	var last_pos:Vector3 = own.pos
	Input.action_press("north")
	for i in 250:
		await physics_frame
		var gap:Vector3 = (own.pos-v.pos).abs()-.5*(F.footprint(v)+F.footprint(own))
		margin = minf(margin,maxf(gap.x,gap.z))
		width = maxf(width,absf(last_pos.x-own.pos.x)*60.)
		last_pos = own.pos
	Input.action_release("north")
	_ok(margin>=.0 and margin<.3 and width<.01,"остановка перед машиной %.3f м   поперёк %.3f м/с"%[margin,width])
	_ok(pilot.shift_active() and own.pos.z>v.pos.z,"не проехали сквозь кабину")
	Input.action_press("west")
	await _frames(29)
	Input.action_release("west")
	Input.action_press("north")
	await _frames(109)
	Input.action_release("north")
	_ok(own.pos.z<v.pos.z and pilot.shift_active(),"ручной объезд")
	pilot.shift_stop()
	print("Ручная остановка %.3f м   поперёк %.3f м/с"%[margin,width])

func _limits():
	await _new("Уступить дорогу человеку",F.LYNX,1)
	run.d.permits.shift = true
	game.player.warp(v.pos+Vector3.FORWARD*3.35,.0,.0)
	_ok(pilot.shift_start(kind,1),"начало")
	var standing:Vector3 = game.player.position
	await _frames(55)
	_ok(pilot.shift_active() and pilot.shift_status().phase=="Уступает дорогу","притормозить заранее")
	_ok(game.player.position.distance_to(standing)<.13 and run.d.mined==.0,"без подталкивания")
	await _frames(279)
	_ok(not pilot.shift_active() and v.drive==.0 and run.d.mined==.0,"путь остаётся закрыт, остановка")
	await _new("Нет прохода между котлами",F.VORTEX,2)
	run.d.permits.shift = true
	_ok(pilot.shift_start(kind,4),"путь назначен")
	await _frames(3)
	for x in [4.23,7.19,10.15]:
		var p := Vector3(x,.0,-46.)
		_ok(game.logistics.valid_position(p,0),"законная постройка")
		run.new_device(0,p)
	game.logistics.layout_changed.emit()
	await _frames(170)
	_ok(not pilot.shift_active() and v.pos.z> -42.42 and run.d.mined==.0,"остановка перед преградой")
	await _new("Граница кузова на удалении",F.LYNX,31)
	run.d.permits.shift = true
	v.stock[0] = run.room(v)-2.5
	_ok(pilot.shift_start(kind,32),"свободно 2,5 кг")
	await _frames(220)
	_ok(not pilot.shift_active() and run.room(v)<.001 and absf(run.d.mined-2.5)<.001,"заполнен ровно до предела")
	_ok(game.route.remote.is_empty() and run.d.ice.has(31),"остаток сохранён")
	_cycle()
	_ok(not pilot.shift_start(kind,32),"нет места")
	await _new("Отзыв допуска",F.VORTEX,112)
	run.d.permits.shift = true
	_ok(pilot.shift_start(kind,115),"старт")
	await _frames(4)
	run.d.permits.shift = false
	_cycle()
	await _frames(4)
	_ok(not pilot.shift_active() and is_zero_approx(v.drive) and is_zero_approx(run.d.mined),"после загрузки нет разрешения")

func _boiler():
	_ok(run.improve("melt") and run.improve("melt") and run.prototype("geyser"),"тепловой контур")
	for key in ["heat_drive","heat_reserve","heat_idle","heat_nozzle","heat_boost"]: _ok(run.invest(key),key)
	v.heat = 8.

func _governor():
	await _new("Пар только на толстом льду",F.VORTEX,21)
	_boiler()
	run.d.permits.shift = true
	_ok(C.thickness(21)>=1.6 and C.thickness(1)<1.6,"контрольная толщина")
	_ok(game.save_game(),"до регулировки")
	for enabled:bool in [false,true]:
		if enabled:
			_ok(game.begin(true),"перезапуск")
			loads += 1
			v = run.vehicle(kind)
			pilot = game.fleet.pilot
		run.d.permits.governor = enabled
		_ok(pilot.shift_start(kind,21),"паровая смена")
		var n := 0
		while run.d.mined<.001 and n<170:
			await physics_frame
			n += 1
		_ok(run.d.mined>.0,"работа с паром")
		var loss:float = 8.-v.heat
		_ok(absf(loss-(Heat.BOOST_COST[kind] if enabled else .0))<.15,"один расход пара по допуску")
		print("Регулятор ",enabled,"   %.2f кг   пар %.3f с"%[run.d.mined,loss])
	await _new("Тонкий лёд и ручная работа",F.VORTEX,1)
	_boiler()
	run.d.permits.governor = true
	game.player.warp(v.pos+Vector3.RIGHT*2.35,.0,.0)
	game.fleet.mount(kind)
	var done:float = game.fleet.work(v,1,true,true)
	_ok(done>.0 and is_equal_approx(v.heat,8.),"на тонком льду нет расхода")
	v.pos = Vector3(7.7,.0,-420.)
	game.fleet.vehicles[kind].node.position = v.pos
	game.route.sync(v.pos,.15,true)
	done = game.fleet.work(v,21,true,false)
	_ok(done>.0 and is_equal_approx(v.heat,8.),"ручное управление без бега")
	done = game.fleet.work(v,21,true,true,-425.)
	_ok(done>.0 and absf(8.-v.heat-Heat.BOOST_COST[kind])<.0001,"автоматический разгон в кабине")

func _test():
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	run = game.run
	run.save_path = SLOT
	run.notice.connect(func(label:String,_style:String):last=label)
	game.prefs.opts.autosave = false
	game.prefs.opts.quality = 0
	game.prefs.opts.motion = false
	game.prefs.opts.snow = false
	game.configure()
	if not OS.get_cmdline_user_args().has("--traffic"):
		await _gate()
		await _work(0,2,1.,false)
		await _work(246,244,-1.,true)
		await _arrival()
		await _limits()
		await _governor()
	await _meeting(0)
	await _meeting(12)
	await _manual()
	print("ВТОРАЯ СМЕНА   ",checks-failed,"/",checks,"   загрузок ",loads)
	quit(1 if failed>0 else 0)
