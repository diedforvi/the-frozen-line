extends SceneTree
## Кнопки карты, приборы в реальной кабине, прожектор и сколы. Снимки
## в отдельном SubViewport. Команды поступают прямо главной сцене.
const S = preload("res://core/session.gd")
const C = preload("res://core/catalog.gd")
const F = preload("res://fleet/layout.gd")
const SLOT := "user://field_pilot_view.sav"
const FOLDER := "/tmp/fg_pilot/"
var game
var view:SubViewport
var run
var v:Dictionary
var model
var graphical := false
var args:PackedStringArray
var checks := 0
var failed := 0
var eye:Camera3D

func _initialize():
	args = OS.get_cmdline_user_args()
	graphical = DisplayServer.get_name() != "headless"
	if graphical:
		root.unfocusable = true
		root.mouse_passthrough = true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		if args.has("--offscreen"): process_frame.connect(_render)
		DirAccess.make_dir_recursive_absolute(FOLDER)
	call_deferred("_test")

func _render():
	RenderingServer.force_draw(false,1./60.)

func _ok(flag:bool, text:String):
	checks += 1
	if not flag:
		failed += 1
		printerr("Ошибка | ",text)

func _frames(n:int):
	for i in n: await physics_frame

func _press(action:String):
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	game._input(e)
	e.pressed = false
	game._input(e)

func _button(id:String,argument=null) -> bool:
	for b in game.ui.buttons:
		if b[1] != id or (argument!=null and b[2]!=argument): continue
		var e := InputEventMouseButton.new()
		e.position = b[0].get_center()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		game._input(e)
		e.pressed = false
		game._input(e)
		return true
	return false

func _snap(name:String) -> float:
	if not graphical: return .0
	var frame := view.get_texture().get_image()
	_ok(frame and not frame.is_empty() and frame.save_png(FOLDER+name+".png")==OK,"кадр "+name)
	var value := .0
	var count := 0
	for y in range(310,590,7):
		for x in range(520,920,7):
			value += frame.get_pixel(x,y).get_luminance()
			count += 1
	return value/count

func _vehicle(k:int,id:int,clock:float,mods:=true):
	_ok(game.begin(false),"новая партия")
	run.d.money = 9000000.
	run.d.clock = clock
	run.d.weather = 0
	run.d.sky_timer = 220.
	run.d.objective = false
	game.route.air.update_sky(clock,0)
	var p := Vector3(7.7,.0,-C.STEP*id+1.03)
	game.player.warp(p+Vector3.RIGHT*2.7,.0,-.08)
	if id>1: game.route.sync(p,.15,true)
	v = S.device(k,p,k)
	v.vehicle = true
	run.d.vehicles.append(v)
	game.fleet.mount(k)
	model = game.fleet.vehicles[k].model
	game.ui.visible = true
	_ok(run.equip(1) and run.improve("speed") and run.improve("speed") and run.improve("cargo"),"грузовой модуль")
	if mods: _upgrade()
	await _frames(18)

func _upgrade():
	_ok(run.prototype("pilot"),"базовый проект")
	for key in ["pilot_brake","pilot_track","pilot_cruise","pilot_scan","pilot_lamp","pilot_roof","pilot_blade","pilot_track","pilot_brake","pilot_cruise"]:
		_ok(run.invest(key),key)

func _enter(to:int,cut:bool,name:String):
	_press("map")
	game.ui._action("map_aim",to)
	await _frames(5)
	_ok(game.ui.page=="map" and game.ui.marker==to,"вагон на карте")
	_snap(name)
	if graphical: _ok(_button("pilot_go",[to,cut]),"кнопка управления на карте")
	else: game.ui._action("pilot_go",[to,cut])
	_ok(game.ui.page=="" and game.fleet.pilot.active(),"передача управления")

func _trip():
	await _vehicle(F.VORTEX,1,9.21,false)
	game.ui.visible = false
	await _frames(3)
	_snap("before")
	_upgrade()
	await _frames(10)
	_snap("after")
	game.ui.visible = true
	await _enter(24,false,"map")
	await _frames(135)
	_ok(game.fleet.speed > 65. and model.guide.display.text=="025","регулятор и табло")
	_snap("cruise")
	_press("map")
	await _frames(4)
	_snap("map_stop")
	if graphical: _ok(_button("pilot_stop"),"кнопка отмены")
	else: game.ui._action("pilot_stop",null)
	await _frames(74)
	_ok(not game.fleet.pilot.active() and absf(game.fleet.speed)<.001,"торможение после отмены")
	await _enter(0,false,"map_back")
	await _frames(129)
	_ok(cos(v.rot)<-.99 and game.fleet.speed>9.,"обратный путь")
	_snap("return")
	var saved:Vector3 = v.pos
	_ok(game.save_game() and game.begin(true),"загрузка в пути")
	v = run.vehicle(F.VORTEX)
	_ok(v.pos==saved and game.fleet.pilot.active(),"восстановление на месте")
	await _frames(7)
	_snap("return_loaded")

func _light():
	await _vehicle(F.BOREAL,321,23.72)
	game.ui.visible = false
	game.player.yaw = .72
	game.player.pitch = -.081
	await _frames(12)
	var dark := _snap("dark")
	_press("light")
	await _frames(6)
	var lit := _snap("lit")
	_ok(model.guide.lamp.visible,"включён прожектор")
	if graphical:
		print("Освещённость окна %.3f → %.3f" % [dark,lit])
		_ok(lit>dark+.028,"прожектор освещает место скола")
	game.ui.visible = true
	await _frames(3)
	_snap("light_hud")

func _outside():
	eye = Camera3D.new()
	game.add_child(eye)
	eye.fov = 57.
	eye.current = true
	game.ui.visible = false

func _cut(k:int):
	await _vehicle(k,2,10.23)
	await _enter(4,true,"cut_map")
	var ticks := 0
	while run.d.mined < .001 and ticks < 130:
		await physics_frame
		ticks += 1
	_ok(game.fleet.pilot.active() and run.d.mined>.0,"работа автозахвата")
	await _frames(11)
	_snap("%d_cut"%k)
	game.ui.visible = false
	await _frames(4)
	_snap("%d_glass"%k)
	_ok(model._arm._portal.x>2. and model._arm._frame[0].visible,"рамный механизм")
	_outside()
	for n in 9:
		eye.position = v.pos+Vector3(3.2,4.87,-9.41)
		eye.look_at(v.pos+Vector3(-3.81,2.44,0.),Vector3.UP)
		await physics_frame
	_snap("%d_frame"%k)
	game.player.camera.current = true
	eye.queue_free()
	await _frames(30)
	_snap("%d_cut2"%k)
	game.ui.visible = true
	await _frames(3)
	_snap("%d_cut_hud"%k)

func _plow():
	await _vehicle(F.VORTEX,1,11.02)
	_ok(run.invest("pilot_snow"),"путевой отвал")
	game.ui.visible = false
	game.player.yaw = 1.14
	game.player.pitch = -.388
	Input.action_press("north")
	await _frames(26)
	_snap("plow")
	_ok(model.guide.shovel.visible and run.d.mined>.0,"ручной ход с отвалом")
	_outside()
	for n in 17:
		eye.position = v.pos+Vector3(2.42,3.8,-8.29)
		eye.look_at(v.pos+Vector3(-2.39,1.52,-1.03),Vector3.UP)
		await physics_frame
	_snap("plow_out")
	Input.action_release("north")
	game.player.camera.current = true
	eye.queue_free()

func _use(id:String,data=null):
	if graphical: _ok(_button(id,data),"кнопка "+id)
	else: game.ui._action(id,data)
	await _frames(3)

func _shift():
	await _vehicle(F.BOREAL,2,9.3)
	_press("interact")
	run.d.permits.shift = true
	var other := S.device(F.VORTEX,Vector3(-7.7,.0,-110.),F.VORTEX)
	other.vehicle = true
	run.d.vehicles.append(other)
	var p:Vector3 = v.pos + Vector3(2.07,.03,-13.21)
	var point:Vector3 = v.pos + Vector3(-3.3,2.44,-4.)
	var d:Vector3 = point-(p+Vector3.UP*1.619)
	game.player.warp(p,atan2(-d.x,-d.z),asin(d.y/d.length()))
	await _frames(7)
	var here:Vector3 = game.player.position
	_ok(run.d.riding==-1,"водитель снаружи")
	_press("map")
	await _frames(5)
	await _use("station_tab",2)
	await _use("shift_pick",F.VORTEX)
	await _use("shift_pick",F.BOREAL)
	game.ui._action("map_aim",5)
	await _frames(3)
	_snap("shift_order")
	await _use("shift_go",[F.BOREAL,5])
	_ok(game.ui.page=="" and game.fleet.pilot.shift_active(),"заказ через карту")
	var t := 0
	while run.d.mined < .001 and t<150:
		await physics_frame
		t += 1
	_ok(run.d.mined>.0 and model._driver and not model._driver.visible,"исполнитель без водителя")
	await _frames(12)
	_snap("shift_walk")
	game.ui.visible = false
	game.player.hands.show_hands(false)
	await _frames(7)
	_snap("shift_world")
	game.ui.visible = true
	_ok(here.distance_to(game.player.position)<.01,"позиция наблюдателя")
	_press("map")
	await _frames(4)
	await _use("station_tab",2)
	_snap("shift_active")
	await _use("shift_cancel")
	_ok(not game.fleet.pilot.shift_active(),"отмена заказа с карты")
	run.d.won = true
	_press("map")
	await _frames(2)
	_press("map")
	await _frames(4)
	await _use("station_tab",3)
	_ok(game.ui.group==3,"вкладка свободной игры")
	_snap("shift_free")

func _meeting():
	await _vehicle(F.VORTEX,0,10.8)
	var pilot = game.fleet.pilot
	var worker := S.device(F.BOREAL,Vector3(7.7,.0,-120.),F.BOREAL)
	worker.vehicle = true
	run.d.vehicles.append(worker)
	game.logistics.layout_changed.emit()
	run.d.permits.shift = true
	_ok(pilot.shift_start(F.BOREAL,12),"смена на одном борту")
	_ok(pilot.start(14,false),"обгон по карте")
	var closest := INF
	var shot := false
	var next := false
	var ticks := 0
	while pilot.active() and ticks < 1300:
		await physics_frame
		ticks += 1
		var gap:Vector3 = (worker.pos-v.pos).abs()-.5*(F.footprint(v)+F.footprint(worker))
		closest = minf(closest,maxf(gap.z,gap.x))
		if not shot and gap.z< -1.7:
			# Стоп-кадр только для смены точки съёмки. Оба маршрута
			# продолжаются с тех же координат по возвращении в кабину.
			game.set_physics_process(false)
			await _frames(3)
			_snap("meet_cab")
			game.set_physics_process(true)
			await _frames(7)
			game.set_physics_process(false)
			_outside()
			var middle:Vector3 = worker.pos.lerp(v.pos,.5)+Vector3.UP*1.41
			eye.position = middle+Vector3(-1.43,2.88,-7.65)
			eye.look_at(middle,Vector3.UP)
			await _frames(5)
			_snap("meet_side")
			eye.position = middle+Vector3(1.34,9.12,3.83)
			eye.look_at(middle,Vector3.UP)
			await _frames(5)
			_snap("meet_above")
			shot = true
			game.player.camera.current = true
			game.ui.visible = true
			eye.queue_free()
			game.set_physics_process(true)
		if shot and pilot.shift_active() and pilot.shift_status().phase!="Уступает дорогу": next = true
	_ok(shot and closest > .02,"визуальный разъезд %.3f м"%closest)
	_ok(next and not pilot.active() and C.index_at(v.pos.z)==14,"обе машины продолжают движение")
	print("Разъезд в кабине   %.3f м   %d кадров"%[closest,ticks])

func _test():
	view = SubViewport.new()
	view.size = Vector2i(1440,900)
	view.world_3d = World3D.new()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	view.add_child(game)
	run = game.run
	run.save_path = SLOT
	game.prefs.opts.autosave = false
	game.prefs.opts.quality = 1 if graphical else 0
	game.prefs.opts.snow = true
	game.prefs.opts.hints = true
	game.prefs.opts.motion = true
	game.prefs.opts.scale = 1.
	game.prefs.opts.fov = 76.
	game.prefs.opts.vsync = false
	game.configure()
	if args.has("--traffic"):
		await _meeting()
		print("РАЗЪЕЗД В ИГРЕ   ",checks-failed,"/",checks)
		quit(1 if failed>0 else 0)
		return
	if not args.has("--cuts") and not args.has("--shift"): await _trip()
	if not args.has("--trip") and not args.has("--shift"):
		await _light()
		await _cut(F.BOREAL)
		await _cut(F.VORTEX)
		await _plow()
	if not args.has("--trip") and not args.has("--cuts"): await _shift()
	print("ВИД ИЗ КАБИНЫ   ",checks-failed,"/",checks)
	quit(1 if failed>0 else 0)
