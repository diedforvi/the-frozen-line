extends SceneTree
## Сценарии покупки и эксплуатации. Реальные машина, поле и сохранение.
## Ввод вводится только в этот экземпляр игры, через игровые действия.
const S = preload("res://core/session.gd")
const C = preload("res://core/catalog.gd")
const F = preload("res://fleet/layout.gd")
const Field = preload("res://ice/field.gd")
const SLOT := "user://field_pilot.sav"
const CHAIN := ["pilot_brake","pilot_track","pilot_cruise","pilot_scan","pilot_lamp","pilot_roof","pilot_blade"]
var game
var run
var v:Dictionary
var pilot
var model
var group := ""
var checks := 0
var failed := 0
var loaded := 0
var last := ""

func _initialize():
	if DisplayServer.get_name() != "headless":
		root.unfocusable = true
		root.mouse_passthrough = true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("_test")

func _ok(flag:bool, text:String):
	checks += 1
	if not flag:
		failed += 1
		if failed < 36: printerr("Ошибка | ", group, " | ",text," | ",last)

func _frames(n:int):
	for i in n: await physics_frame

func _press(act:String):
	var ev := InputEventAction.new()
	ev.action = act
	ev.pressed = true
	game._input(ev)
	ev.pressed = false
	game._input(ev)

func _look(x:float,y:float):
	var e := InputEventMouseMotion.new()
	e.screen_relative = Vector2(x,y)
	game._input(e)

func _bind():
	pilot = game.fleet.pilot
	v = run.vehicle(run.d.riding)
	model = game.fleet.vehicles[v.kind].model

func _begin(label:String,k:int,station:int,side := 1.,active := true):
	group = label
	print("Проводник · ",label)
	_ok(game.begin(false),"новая партия")
	run.d.money = 9000000.
	var p := Vector3(side*7.7,.0,-C.STEP*station)
	game.player.warp(p+Vector3.RIGHT*2.7*side,.0,-.08)
	if station>2: game.route.sync(p,.15,true)
	var vehicle := S.device(k,p,k)
	vehicle.vehicle = true
	run.d.vehicles.append(vehicle)
	game.fleet.mount(k)
	_bind()
	_ok(run.d.riding == k,"в кабине")
	_ok(run.equip(1) and run.improve("speed") and run.improve("cargo"),"требования к проекту")
	if active: _ok(run.prototype("pilot"),"базовый проект")
	await _frames(8)

func _buy(key:String):
	var n:int = run.tier(key)
	var funds:float = run.d.money
	var price:int = run.quote(key)
	_ok(run.invest(key),"покупка "+key)
	_ok(run.tier(key) == n+1 and run.d.money == funds-price and run.enabled(key),"оплачено "+key)

func _map(to:int,cut := false):
	_press("map")
	_ok(game.ui.page=="map","открыта карта")
	game.ui._action("map_aim",to)
	game.ui._action("pilot_go",[game.ui.marker,cut])
	_ok(game.ui.page=="" and pilot.active() and pilot.status().target==to,"задание принято")

func _restore():
	_ok(game.begin(true),"загрузка отдельного слота")
	loaded += 1
	_bind()

func _cycle():
	var snapshot:Dictionary = run.d.pilot.duplicate(true)
	var at:Vector3 = v.pos
	var kg:float = run.d.mined
	_ok(game.save_game(),"запись")
	_restore()
	_ok(at == v.pos and snapshot == run.d.pilot,"положение и задание")
	_ok(kg == run.d.mined,"без повторной добычи")

func _mass():
	var moved := .0
	for i in v.stock.size():
		_ok(absf(v.stock[i]+run.d.processed[i]-run.d.production[i])<.0001,"баланс сорта "+str(i))
		moved += v.stock[i]
	_ok(absf(moved+run.d.melted-run.d.mined)<.0001,"суммарный баланс")
	_ok(run.room(v)>=.0 and moved <= C.VEHICLES[v.kind][2]*run.value("cargo")+.0001,"вместимость")

func _brake_distance() -> float:
	var fleet = game.fleet
	fleet.speed = 18.
	var meters := .0
	for tick in 95:
		var p:Vector3 = fleet.manual_motion(v,Vector2.ZERO,1./60.,25.)
		meters += absf(p.z-v.pos.z)
		if fleet.speed <= .0: break
	_ok(is_zero_approx(fleet.speed),"торможение до остановки")
	return meters

func _drive():
	await _begin("Установка во время смены",F.SKI,1,1.,false)
	_ok(not pilot.active() and not pilot.start(2) and pilot.scan().is_empty(),"раннее включение запрещено")
	_ok(not pilot.toggle_lamp() and not model.guide,"нет оборудования")
	for key in CHAIN+["pilot_snow"]: _ok(not run.invest(key),"ранняя покупка "+key)
	var lengths := [_brake_distance()]
	_ok(run.prototype("pilot") and not run.prototype("pilot"),"проект один раз")
	_ok(not pilot.start(-1) and not pilot.start(500),"границы карты")
	for level in 3:
		if level > 0:
			_buy("pilot_track")
			_buy("pilot_brake")
			lengths.append(_brake_distance())
		var fleet = game.fleet
		for i in 12: fleet.manual_motion(v,Vector2.UP,1./60.,26.)
		_ok(absf(fleet.speed-[16.,24.,36.][level]*.2)<.0005,"разгон "+str(level))
		fleet.speed = .0
	_ok(lengths[0]>lengths[1] and lengths[1]>lengths[2],"сокращение тормозного пути")
	print("Торможение с 18 м/с  ",lengths)
	_buy("pilot_cruise")
	_buy("pilot_cruise")
	_ok(not run.invest("pilot_cruise"),"верхняя ступень")
	await _frames(2)
	_ok(model.guide and model.guide.dial and model._dial_end==270.,"новая шкала")
	_ok(pilot.scan().is_empty(),"до оптики")
	_buy("pilot_scan")
	var scan:Dictionary = pilot.scan()
	_ok(not scan.is_empty() and scan.index==1 and scan.left == game.route.fields[1].remaining_kg(),"показания оптики")
	_ok(scan.point.distance_to(game.route.fields[1].next_target())<.005,"действительная точка")
	_buy("pilot_lamp")
	_press("light")
	await _frames(4)
	_ok(run.d.pilot_light and model.guide.lamp.visible and not game.player.lantern.visible,"дальний свет")
	_ok(model.guide.lamp.spot_range>game.player.lantern.spot_range and model.guide.sensor.visible,"дальность и оптика")
	_cycle()
	await _frames(4)
	_ok(run.d.pilot_light and model.guide.lamp.visible and not pilot.scan().is_empty(),"восстановлены свет и оптика")
	_press("light")
	await _frames(3)
	_ok(not run.d.pilot_light and not model.guide.lamp.visible,"свет выключен")
	_buy("pilot_roof")
	_buy("pilot_blade")
	_buy("pilot_snow")
	_ok(not pilot.start(4,true),"на снегоходе доступна только поездка")
	Input.action_press("primary")
	_map(6)
	await _frames(4)
	Input.action_release("primary")
	_ok(pilot.active(),"нажатая кнопка карты не включает ручной режим")
	await _frames(20)
	_ok(game.fleet.speed > 5. and model.guide.display.text=="007","движение и указатель")
	_press("map")
	game.ui._action("pilot_stop",null)
	await _frames(15)
	_ok(not pilot.active() and run.d.pilot.is_empty() and game.ui.page=="","отмена с карты")
	_map(5)
	await _frames(14)
	Input.action_press("east")
	await _frames(1)
	Input.action_release("east")
	_ok(not pilot.active(),"перехват рулём")
	_map(5)
	await _frames(7)
	game.player.gamepad_walk = Vector2(.27,.0)
	await _frames(1)
	game.player.gamepad_walk = Vector2.ZERO
	_ok(not pilot.active(),"перехват стиком")
	_map(6)
	await _frames(8)
	_press("primary")
	await _frames(2)
	_ok(not pilot.active(),"перехват насадкой")
	_map(0)
	await _frames(41)
	_cycle()
	await _frames(4)
	_ok(pilot.active(),"поворот в пути восстановлен")
	_press("interact")
	await _frames(12)
	_ok(run.d.riding<0 and not pilot.active() and run.d.pilot.is_empty(),"прерывание выходом")
	_ok(not pilot.start(5) and not pilot.toggle_lamp(),"снаружи нет автоматического управления")
	_ok(is_zero_approx(run.d.mined),"без самовольного скола на лёгкой машине")

func _roof(kind:int):
	await _begin("Портал · "+F.NAMES[kind],kind,2)
	for key in ["pilot_brake","pilot_scan","pilot_cruise"]: _buy(key)
	_ok(game.save_game(),"эталон до установки")
	_press("secondary")
	await _frames(2)
	var base:float = run.d.mined
	_ok(base>.0 and absf(game.fleet.target.y-4.52)<.02,"короткое нажатие крыши")
	_ok(model._arm._portal == Vector2.ZERO,"штатная насадка")
	_restore()
	_buy("pilot_roof")
	_ok(game.save_game(),"эталон после установки")
	_press("secondary")
	await _frames(16)
	var wide:float = run.d.mined
	_ok(wide > base*1.03,"увеличенный размах")
	_ok(model._arm._frame.size()==3 and model._arm._frame[0].visible and model._arm._portal.x>2.,"портал в движении")
	_mass()
	_restore()
	run.toggle_part("pilot_roof")
	_cycle()
	_press("secondary")
	await _frames(2)
	_ok(is_equal_approx(run.d.mined,base) and model._arm._portal==Vector2.ZERO,"возврат штатного режима после загрузки")
	print("Штатная крыша %.1f кг   портал %.1f кг" % [base,wide])

func _snow(side:float):
	await _begin("Нижний отвал · борт "+str(side),F.LYNX,2,side)
	for key in ["pilot_track","pilot_track","pilot_lamp"]: _buy(key)
	_ok(game.save_game(),"исходное состояние")
	Input.action_press("north")
	await _frames(32)
	Input.action_release("north")
	_ok(is_zero_approx(run.d.mined),"пока нет отвала")
	_restore()
	_buy("pilot_snow")
	await _frames(10)
	_ok(is_zero_approx(run.d.mined),"на стоянке нет добычи")
	var low := Vector3(1.72*side,.34,v.pos.z-2.0)
	var high := low+Vector3.UP*1.7
	var far := Vector3(-low.x,low.y,low.z)
	var ice = game.route.fields[2]
	_ok(ice.has_ice(low) and ice.has_ice(high) and ice.has_ice(far),"контрольные образцы льда")
	Input.action_press("north")
	await _frames(22)
	Input.action_release("north")
	_ok(run.d.mined>.0 and model.guide.shovel.visible,"подрезка при ручном ходе")
	_ok(not ice.has_ice(low) and ice.has_ice(high) and ice.has_ice(far),"снят только ближний нижний слой")
	_mass()
	var phase:float = v.plow_next
	_cycle()
	_ok(v.plow_next==phase,"ход зубьев восстановлен")
	var before:float = run.d.mined
	run.toggle_part("pilot_snow")
	_cycle()
	_map(3)
	await _frames(88)
	_ok(not run.enabled("pilot_snow") and run.d.mined==before,"отключённый отвал не режет")
	run.toggle_part("pilot_snow")
	_map(5)
	await _frames(78)
	_ok(run.d.mined>before+.001,"нижняя подрезка при автопоездке")
	_mass()

func _autocut(kind:int,backward:bool):
	var side := -1. if backward else 1.
	var to := 0 if backward else 2
	await _begin("Снятие трёх оболочек · "+F.NAMES[kind],kind,2 if backward else 0,side)
	game.prefs.opts.motion = true
	for key in CHAIN:
		if key == "pilot_blade": _ok(not pilot.start(to,true),"до автозахвата")
		_buy(key)
	var initial := .0
	for i in 3: initial += game.route.field_for_worker(i).total_kg()
	_map(to,true)
	var n := 0
	var cuts := 0
	var kg := .0
	var peak := .0
	var saved := false
	var manual := false
	var yaw := .0
	var max_seen := 0.
	while pilot.active() and n<13800:
		await physics_frame
		n += 1
		var scan:Dictionary = pilot.scan()
		if not scan.is_empty():
			_ok(absf(scan.left-game.route.fields[scan.index].remaining_kg())<.00001,"масса оптики")
		max_seen = maxf(max_seen,absf(pilot.gaze.x))
		peak = maxf(peak,absf(game.fleet.speed))
		if run.d.mined > kg:
			cuts += 1
			kg = run.d.mined
			_mass()
			if not saved and cuts>=2:
				var wait:float = game.fleet.cooldown
				var ray:Vector2 = pilot.gaze
				_cycle()
				saved = true
				_ok(wait==game.fleet.cooldown and ray==pilot.gaze and pilot.status().clearing,"ожидание, обзор и режим")
		if saved and not manual and kind==F.LYNX and n>160:
			_look(24.,-9.)
			await physics_frame
			yaw = game.player.yaw
			manual = true
			_ok(pilot.active() and pilot.gaze.is_zero_approx(),"ручной обзор сохранил рейс")
		if manual: _ok(absf(game.player.yaw-yaw)<.0001 and pilot.gaze.is_zero_approx(),"автомат не возвращает мышь")
	print("Время %.2f с   %.2f кг   %d сколов   максимум %.2f м/с   обзор %.1f°" % [n/60.,kg,cuts,peak,rad_to_deg(max_seen)])
	_ok(saved and not pilot.active() and n<13800,"самостоятельное завершение")
	_ok(max_seen>.38 and max_seen<.91,"плавное сопровождение")
	_ok(absf(v.pos.z+C.STEP*to)<.005 and is_zero_approx(game.fleet.speed),"точная остановка")
	# Остаток ниже порога поверхности не попадает в кузов. Сопоставляем
	# накопленную массу с полем, а каждую выемку выше с фактом начисления.
	_ok(kg<=initial+.0001 and kg>=initial*(1.-Field.RESIDUE) and run.d.cleared==3,"три очищенных оболочки")
	for i in 3:
		_ok(run.clear_fraction(i)>=1. and run.car_data(i).get("powered",false),"восстановлен № %03d"%(i+1))
	_mass()
	_cycle()
	await _frames(5)
	_ok(not pilot.active() and absf(run.d.mined-kg)<.00001,"повторное открытие без второго начисления")
	_map(2-to,true)
	var travel_frames := 0
	while pilot.active() and travel_frames<960:
		await physics_frame
		travel_frames += 1
	_ok(not pilot.active() and run.d.mined==kg and run.d.cleared==3,"пропуск полностью чистого участка")
	game.prefs.opts.motion = false

func _limits():
	await _begin("Остановка у полного кузова",F.LYNX,1)
	for key in CHAIN: _buy(key)
	v.stock[0] = run.room(v)-2.5
	_map(2,true)
	var n := 0
	while pilot.active() and n<400:
		await physics_frame
		n += 1
	_ok(not pilot.active() and run.room(v)<.001 and absf(2.5-run.d.mined)<.001,"сняты только свободные килограммы")
	_ok(not pilot.start(3,true),"запуск с полным кузовом отклонён")
	_cycle()
	_ok(not pilot.active() and not pilot.start(3,true),"заполненность при повторном входе")
	await _begin("Вывод модуля из работы",F.BOREAL,1)
	for key in CHAIN: _buy(key)
	_map(3,true)
	run.toggle_part("pilot_blade")
	await _frames(3)
	_ok(not pilot.active() and run.d.mined==.0,"отключение команд остановило машину")
	run.toggle_part("pilot_blade")
	_map(4,true)
	run.toggle_part("pilot_blade")
	_ok(game.save_game(),"старое задание")
	_restore()
	_ok(not pilot.active() and run.d.pilot.is_empty(),"нет возобновления у отключённого автозахвата")
	run.d.pilot = {"kind":v.kind,"step":1,"target":999,"speed":1.,"wait":.0,"direction":1,"clearing":false}
	_ok(game.save_game(),"проверка границ задания")
	_restore()
	_ok(run.d.pilot.is_empty(),"отклонён посторонний индекс")

func _test():
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	run = game.run
	run.save_path = SLOT
	run.notice.connect(func(label:String,_style:String):last=label)
	game.prefs.opts.autosave = false
	game.prefs.opts.motion = false
	game.prefs.opts.quality = 0
	game.prefs.opts.snow = false
	game.configure()
	var flags := OS.get_cmdline_user_args()
	if not flags.has("--cuts"):
		await _drive()
		for k in [F.LYNX,F.BOREAL,F.VORTEX]: await _roof(k)
		await _snow(1.)
		await _snow(-1.)
		await _limits()
	if not flags.has("--modules"):
		for k in [F.VORTEX,F.BOREAL,F.LYNX]: await _autocut(k,k==F.BOREAL)
	print("ПРОВОДНИК   ",checks-failed,"/",checks,"   загрузок ",loaded)
	quit(1 if failed>0 else 0)
