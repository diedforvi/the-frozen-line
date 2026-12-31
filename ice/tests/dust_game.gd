extends SceneTree
## Отдельная партия с реально открытой дверью, двумя сохранениями и проходом
## персонажа. Скриншоты снимаются только в графическом запуске без фокуса.
const Case = preload("res://ice/tests/dust_case.gd")
const Ramp = preload("res://train/ramp.gd")
const Ice = preload("res://ice/ice.gd")
const S = preload("res://core/session.gd")
const OUTPUT := "res://ice/tests/qa.tmp/dust/"
var game
var graphical := false
var baseline := false
var checks := 0
var failures := 0
var slot: String

func _initialize() -> void:
	graphical = DisplayServer.get_name()!="headless"
	if graphical:
		root.unfocusable = true
		root.mouse_passthrough = true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	baseline = OS.get_cmdline_user_args().has("control")
	var path := ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(path)
	slot = OUTPUT+"ice-old-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _look(at: Vector3, target: Vector3) -> void:
	var direction := (target-at-Vector3.UP*1.619).normalized()
	game.player.warp(at,atan2(-direction.x,-direction.z),asin(direction.y))
	game.player.hands.show_hands(false)
	game.ui.visible = false
	game.player.camera.fov = 64.
	await _frames(6)

func _picture(label: String) -> void:
	if not graphical:
		return
	game.run.d.clock = 9.2
	for j in 3:
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	var prefix := "control-" if baseline else "after-"
	_check(pic.save_png(OUTPUT+prefix+label+".png")==OK,"Снимок "+label)

func _start() -> void:
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game.run.save_path = slot+".sav"
	game.prefs.save_path = slot+".cfg"
	game.prefs.opts.autosave = false
	game.prefs.opts.motion = false
	game.prefs.opts.snow = false
	game.prefs.opts.quality = 2 if graphical else 0
	game.prefs.opts.scale = 1.
	game.configure()

func _install(state: Dictionary, open: bool) -> bool:
	var run = game.run
	run.reset()
	run.d.tools = [0,1]
	run.d.levels.tank = Case.C.UPGRADES.tank[2].size()-1
	run.d.player = Vector3(4.21,.008,Ramp.Z)
	run.car_data(0).open = open
	run.d.ice[0] = state
	run.progress(0,state.progress)
	var amount: float = state.total_kg-state.remaining_kg
	run.charge(0,amount,"player")
	run.d.stations[0].active = false
	run.d.stations[0].stock[0] = amount
	return run.write_save() and game.begin(true)

func _run() -> void:
	_start()
	var proof := Case.legacy()
	if not _install(proof.before,true):
		_check(false,"Загрузка остатка перед сколом")
		await _finish()
		return
	await _look(Vector3(2.57,.008,6.48),Vector3(1.34,.04,6.18))
	_check(game.route.ramp_blocked(0),"Лёд у направляющей пропустил ступени")
	await _picture("edge")
	if graphical:
		await _frames(29)
		await _picture("edge-light")
	var state: Dictionary = proof.after
	if not _install(state,true):
		_check(false,"Загрузка старой игры")
		await _finish()
		return
	var initial_money: float = game.run.d.money
	var initial_mined: float = game.run.d.mined
	for pass_id in 2:
		if pass_id == 1:
			_check(game.save_game() and game.begin(true),"Повторная загрузка")
		if baseline:
			var old: Ice = game.route.fields[0]
			old._configure(0,0,Case.C.thickness(0),state)
			old._field_type = Case.Legacy
			old._show(true)
			game.route.check_ramp(0)
		await _look(Vector3(4.15,.008,5.8),Vector3(1.64,.976,5.8))
		var ice: Ice = game.route.fields[0]
		var car = game.route.cars[0]
		var p := Case.POINT
		var query := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.11,p-Vector3.UP*.11,2,[game.player.get_rid()])
		var hit := root.world_3d.direct_space_state.intersect_ray(query)
		print("Загрузка ",pass_id," • осталось ",ice.remaining_kg()," кг • контакт ",car.get_ramp_obstacle(),
			" • луч Jolt ",hit.get("position","свободно")," • камера ",game.player.camera.global_position,
			" • взгляд ",-game.player.camera.global_basis.z)
		_check(car.ramp_blocked()==baseline and car._step.visible!=baseline,"Положение ступеней")
		_check(hit.is_empty()!=baseline,"В проходе осталась физика пылинки")
		_check(ice.get_state()==state,"При загрузке изменилось поле")
		_check(game.run.d.mined==initial_mined and game.run.d.money==initial_money,"За загрузку начислена награда")
		if pass_id==0:
			await _picture("ramp")
		game.player.gamepad_walk = Vector2(0,-1)
		await _frames(51)
		game.player.gamepad_walk = Vector2.ZERO
		await _frames(4)
		var final: Vector3 = game.player.position
		print("Положение после прохода ",final)
		_check((final.x<1.424 and final.y>.763)!=baseline,"Капсула в дверном проёме")
		await _look(Vector3(4.15,.008,5.8),Vector3(1.64,.976,5.8))
	if not baseline:
		await _low_grain(state)
		await _door(state,true)
		await _door(state,false)
	await _finish()

func _reserve(free: float) -> void:
	var run = game.run
	var delta: float = run.value("bag")-free-run.d.bag[0]
	run.d.stations[0].stock[0] -= delta
	run.d.bag[0] += delta

func _strike() -> float:
	var p = game.player
	p.update_cursor()
	var amount: float = game.run.d.mined
	p._impact(false)
	return game.run.d.mined-amount

func _low_grain(state: Dictionary) -> void:
	# Под ступенями остаётся исходная точка из старой партии. При
	# убранном трапе её можно забрать, направив лопатку к самой земле.
	if not _install(state,false):
		_check(false,"Загрузка остатка у земли")
		return
	var ice: Ice = game.route.fields[0]
	var cell := Case.id(ice._field,Case.CELL)
	await _look(Vector3(3.21,.008,6.297),Case.POINT+Vector3.UP*.036)
	game.player.update_cursor()
	var hit: Dictionary = game.player.probe
	print("Под ступенью • ",hit.get("position",Vector3.INF),", слой ",-1 if hit.is_empty() else hit.collider.collision_layer)
	_check(not hit.is_empty() and hit.collider.has_meta("loose_ice"),"Крупинка у земли вне прицела")
	await _picture("low")
	var initial := ice.remaining_kg()
	var amount := _strike()
	_check(amount>.154 and not ice._field.loose.has(cell),"Лопатка не собирает кристалл у земли")
	_check(absf(initial-amount-ice.remaining_kg())<.00001,"Неверный учёт кристалла у земли")

func _door(state: Dictionary, joined: bool) -> void:
	if not _install(Case.door(state,joined),false):
		_check(false,"Загрузка поля перед ручкой")
		return
	var eye := Vector3(3.78,.008,5.8)
	_reserve(.0)
	await _look(eye,Case.HANDLE_GRAIN)
	var p = game.player
	p.update_cursor()
	var layer: int = -1 if p.probe.is_empty() else p.probe.collider.collision_layer
	var action: String = "" if p.cross.is_empty() else p.cross.collider.get_meta("action","")
	print("Лёд перед ручкой • слой ",layer,", действие ",action,", рюкзак ",game.run.d.bag[0])
	_check(layer==(2 if joined else 8),"Прицел не видит остаток")
	_check((action=="door")!=joined,"Приоритет ручки и слоя льда")
	await _picture("layer" if joined else "grain")
	var amount: float = game.run.d.mined
	_check(_strike()==0.,"Удар с полным рюкзаком")
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	game._input(e)
	e.pressed = false
	game._input(e)
	await _frames(35)
	_check(game.run.car_data(0).get("open",false)!=joined,"Действие у ручки при полном рюкзаке")
	_check(game.run.d.mined==amount,"Списан лёд за открытие двери")
	if joined:
		return
	var ice: Ice = game.route.fields[0]
	var cell := Case.id(ice._field,Case.HANDLE_CELL)
	var initial := ice._field.values[cell]*Case.Field.SAMPLE_MASS
	_reserve(.11)
	var first := _strike()
	print("Часть кристалла • исходно ",initial,", взяли ",first,", осталось ",ice._field.values[cell]*Case.Field.SAMPLE_MASS)
	_check(first<=.110001 and first>.109999,"Частичный сбор кристалла")
	_check(ice._field.loose.has(cell) and ice._field.values[cell]<.5,"Исчезла неполная крупинка")
	_check(game.save_game() and game.begin(true),"Загрузка после частичного сбора")
	await _look(eye,Case.HANDLE_GRAIN)
	ice = game.route.fields[0]
	_check(ice._field.loose.has(cell),"Лёд под порогом поверхности потерян после загрузки")
	_reserve(.5)
	var second := _strike()
	print("После загрузки • взяли ",second,", осталось ",ice._field.values[cell]*Case.Field.SAMPLE_MASS)
	_check(absf(first+second-initial)<.00001,"Неверная суммарная масса кристалла")
	_check(absf(game.run.d.mined-amount-initial)<.00001,"Неверный зачёт кристалла")
	_check(not ice._field.loose.has(cell) and ice._field.values[cell]==.0,"Крупинка не убрана")

func _finish() -> void:
	game.queue_free()
	await process_frame
	await process_frame
	for suffix: String in [".sav",".sav.bak",".cfg"]:
		if FileAccess.file_exists(slot+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	print("Дверь и пыль • проверок ",checks,", ошибок ",failures)
	quit(1 if failures else 0)
