extends SceneTree
## Полноценный перегон по карте в главной сцене с выгрузкой и загрузкой по пути.
const S = preload("res://core/session.gd")
const C = preload("res://core/catalog.gd")
const F = preload("res://fleet/layout.gd")
const Machine = preload("res://works/machine.gd")
const SLOT := "user://field_pilot_route.sav"
const KIND := F.VORTEX
var game
var checks := 0
var failed := 0
var last_notice := ""
var obstacles := []
var side := 1.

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
		if failed < 20: printerr("Ошибка | ",text," | ",last_notice)

func _test():
	var options := OS.get_cmdline_user_args()
	side = -1. if options.has("--west") else 1.
	var far := 26 if options.has("--quick") else C.COUNT-1
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	var run = game.run
	run.save_path = SLOT
	game.prefs.opts.autosave = false
	game.prefs.opts.motion = false
	game.prefs.opts.quality = 0
	game.prefs.opts.snow = false
	game.configure()
	_ok(game.begin(false),"новая партия")
	run.notice.connect(func(label:String,_style:String):last_notice=label)
	run.d.money = 9000000.
	_ok(run.equip(1) and run.improve("cargo") and run.improve("speed") and run.improve("speed"),"трансмиссия")
	_ok(run.prototype("pilot"),"автопилот")
	for key in ["pilot_brake","pilot_track","pilot_cruise"]:
		_ok(run.invest(key) and run.invest(key),"две ступени "+key)
	if side < .0: game.player.warp(Vector3(-4.18,.05,7.15),-1.05,.094)
	game.fleet.call_vehicle(KIND)
	var v:Dictionary = run.vehicle(KIND)
	_ok(not v.is_empty(),"выдача машины")
	game.fleet.mount(KIND)
	_ok(run.d.riding == KIND,"водитель в кабине")
	for item in [[1,7.82,-46.],[0,9.15,-61.],[0,5.6,-112.],[1,8.85,-122.],[1,8.91,-125.],[0,8.78,-212.]]:
		var p := Vector3(side*item[1],0.,item[2])
		_ok(game.logistics.valid_position(p,item[0]),"позиция "+str(item))
		var s:Dictionary = run.new_device(item[0],p)
		obstacles.append([s.pos,Machine.BOUNDS[s.kind]])
	var parked := S.device(F.TOW,Vector3(side*7.7,.0,-146.),F.TOW)
	parked.vehicle = true
	run.d.vehicles.append(parked)
	obstacles.append([parked.pos,F.BODY_SIZE[F.TOW]])
	game.logistics.layout_changed.emit()
	for i in 7: await physics_frame
	await _ride(far,1)
	if failed == 0: await _ride(0,-1)
	_ok(is_zero_approx(run.d.mined) and run.d.ice.is_empty(),"поездка без самовольной добычи")
	_ok(run.d.visited.size() == C.zone(far)+1 and run.d.best == far,"посещение участков")
	print("ПРОВОДНИК   ",checks-failed,"/",checks,"   участков ",run.d.visited.size())
	quit(1 if failed else 0)

func _ride(index:int, direction:int):
	var run = game.run
	var v:Dictionary = run.vehicle(KIND)
	var dt := 1./Engine.physics_ticks_per_second
	var t0 := Time.get_ticks_msec()
	var start:Vector3 = v.pos
	var old := start
	var cap:float = C.VEHICLES[KIND][3]*run.value("speed")*run.amount("pilot_cruise")
	var frames := 0
	var peak := .0
	var max_dx := .0
	var gap := INF
	var loaded := false
	var touched := {}
	var lag := .0
	game.open_menu("map")
	game.ui._action("map_aim",index)
	game.ui._action("pilot_go",[game.ui.marker,false])
	_ok(game.ui.page=="" and game.fleet.pilot.active(),"кнопка карты")
	while game.fleet.pilot.active() and frames < 19000:
		await physics_frame
		frames += 1
		var now:Vector3 = v.pos
		var id := C.index_at(now.z)
		if not touched.has(id):
			touched[id] = true
			if id%100 == 0: print("№ %03d   кадр %d   %.2f м/с   X %.2f" % [id+1,frames,game.fleet.speed,now.x])
		peak = maxf(peak,absf(game.fleet.speed))
		max_dx = maxf(max_dx,absf(now.x-old.x)/dt)
		lag = maxf(lag,absf(game.route.current-id))
		_ok(absf(now.z-old.z) <= dt*cap+.013 and (now.z-old.z)*direction <= .001,"непрерывный ход по Z")
		_ok(game.player.position == now and game.fleet.vehicles[KIND].node.position == now,"камера с машиной")
		_ok(signf(now.x)==side and absf(now.x-old.x) <= dt*5.5+.003,"объезд по X")
		if now.z > -255.:
			for o in obstacles:
				var d:Vector3 = (now-o[0]).abs() - (F.BODY_SIZE[KIND]+o[1])*.5
				gap = minf(gap,maxf(d.x,d.z))
		if not loaded and absf(now.z-start.z) > absf(start.z+C.STEP*index)*.37:
			var vel:float = game.fleet.speed
			var segment:Dictionary = run.d.pilot.duplicate()
			game.open_menu("map")
			for j in 4: await physics_frame
			_ok(v.pos == now and run.d.pilot == segment,"пауза на карте")
			_ok(game.save_game() and game.begin(true),"загрузка в пути")
			v = run.vehicle(KIND)
			_ok(game.fleet.pilot.active() and v.pos == now and absf(game.fleet.speed-vel)<.0001,"восстановлены положение и скорость")
			loaded = true
		old = now
	var real := (Time.get_ticks_msec()-t0)*.001
	print("ПЕРЕГОН № %03d   %.2f м   %.2f с   %.2f с расчёт   %.3f м/с   поперёк %.3f   габарит %.3f м   отставание %.0f   %s" %
		[index+1,absf(v.pos.z-start.z),frames*dt,real,peak,max_dx,gap,lag,last_notice])
	_ok(not game.fleet.pilot.active() and loaded,"маршрут завершён")
	_ok(touched.size() == absi(index-C.index_at(start.z))+1,"учтён каждый вагон в пути")
	_ok(absf(v.pos.z+C.STEP*index)<.005 and is_zero_approx(game.fleet.speed),"остановка в центре")
	_ok(signf(cos(v.rot)) == direction,"ориентация кабины")
	_ok(absf(cap-peak)<.002,"предел скорости")
	_ok(gap>.035,"габарит построек")
	_ok(lag<=1.,"карта не отстаёт")
