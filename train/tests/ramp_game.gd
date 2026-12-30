extends SceneTree
# Проверка живой сцены с тестовыми файлами. Выемки воспроизводимы по геометрии.
# Взаимодействие с дверью проходит через прицел и штатное действие игрока.
const Cases = preload("res://train/tests/ramp_cases.gd")
const R = preload("res://train/ramp.gd")
const L = preload("res://train/layout.gd")
const FOLDER := "/tmp/fg_train_ramp"
const KEYS := ["handle", "edge", "free"]
var game
var graphical := false
var checks := 0
var failures := 0

func _initialize():
	graphical = DisplayServer.get_name() != "headless"
	if graphical:
		root.unfocusable = true
		root.mouse_passthrough = true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		DirAccess.make_dir_recursive_absolute(FOLDER)
	call_deferred("_test")

func _check(success: bool, label: String):
	checks += 1
	if not success:
		failures += 1
		printerr("Ошибка | ", label)

func _frames(count: int):
	for j in count:
		await physics_frame

func _press():
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	game._input(e)
	e.pressed = false
	game._input(e)

func _face(point: Vector3, target: Vector3):
	var delta := (target - point - Vector3.UP * 1.619).normalized()
	game.player.warp(point, atan2(-delta.x, -delta.z), asin(delta.y))
	game.player.hands.show_hands(false)
	game.ui.visible = false
	game.player.camera.fov = 63.0
	await _frames(6)

func _photo(label: String):
	if not graphical:
		return
	await _face(Vector3(5.340, 0.008, 4.273), Vector3(1.634, 1.194, 5.79))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	_check(pic.save_png(FOLDER + "/" + label + ".png") == OK, "снимок " + label)

func _inspect(free_path: bool, label: String):
	var result := Cases.valid_state(game.route.cars[0], free_path)
	for key: String in result:
		_check(result[key], label + " • " + key)

func _walk(free_path: bool, label: String):
	await _face(Vector3(4.102, 0.006, R.Z), Vector3(1.753, 1.371, R.Z))
	game.player.gamepad_walk = Vector2(0, -1)
	await _frames(51)
	game.player.gamepad_walk = Vector2.ZERO
	await _frames(4)
	var p: Vector3 = game.player.position
	var entered := p.x < 1.424 and p.y > 0.763
	print(label, " • позиция после движения ", p)
	_check(entered == free_path, label + " • проход капсулы")

func _test():
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game.run.save_path = "user://door_ramp_test.sav"
	game.prefs.opts.autosave = false
	game.prefs.opts.motion = false
	game.prefs.opts.quality = 2 if graphical else 0
	game.prefs.opts.scale = 1.0
	game.configure()
	if not game.begin(false):
		quit(2)
		return
	await _face(Vector3(4.269, 0.008, R.Z), L.HANDLE)
	_check(game.player.probe.get("collider") and game.player.probe.collider.has_meta("ice_id"), "ручка перекрыта льдом")
	await _photo("00_closed")
	for stage in Cases.CASES.size():
		var label: String = Cases.STEPS[stage]
		var free_path := stage == 2
		var amount := 0.0
		await _face(Vector3(4.269, 0.008, R.Z), L.HANDLE)
		for brush in Cases.CASES[stage]:
			amount += game.route.mine(0, brush[0], brush[1], 1200, "player", Vector3.RIGHT)
		_check(amount > 0, label + " • выемка")
		var before: float = game.route.fields[0].remaining_kg()
		var mined: float = game.run.d.mined
		if stage == 0:
			await _frames(10)
			_check(not game.player.cross.is_empty() and game.player.cross.collider.get_meta("action","") == "door",
				"под прицелом ручка")
			_press()
		var car = game.route.cars[0]
		var stable := true
		var moving := false
		for i in 55:
			await physics_frame
			if not free_path:
				stable = stable and Cases.stowed(car)
			elif car._step.position.x > R.HOME and car._step.position.x < R.END - 0.005:
				moving = true
				stable = stable and car._ramp.collision_layer == 0 and car._ramp.is_shape_owner_disabled(car._ramp_owner)
		_check(stable and moving == free_path, label + " • анимация без преждевременной коллизии")
		_check(game.run.d.mined == mined and game.route.fields[0].remaining_kg() == before,
			label + " • открытие не добыло лёд")
		_inspect(free_path, label)
		var filename := "0%d_%s" % [stage + 1, KEYS[stage]]
		await _photo(filename)
		await _walk(free_path, label)
		await _face(Vector3(4.269, 0.008, R.Z), L.HANDLE)
		game.run.save_path = "user://door_ramp_test_" + KEYS[stage] + ".sav"
		if not game.save_game() or not game.begin(true):
			printerr(label, " • ошибка сохранения или загрузки")
			quit(2)
			return
		var restored = game.route.cars[0]
		_check(restored != car and restored._step_move == null, label + " • восстановление без повторного запуска")
		await _frames(7)
		_check(game.run.d.mined == mined and game.route.fields[0].remaining_kg() == before,
			label + " • масса при загрузке")
		_inspect(free_path, label + " после загрузки")
		await _photo(filename + "_reload")
		await _walk(free_path, label + " после загрузки")
		print("Сохранение ", ProjectSettings.globalize_path(game.run.save_path))
	print("ПРОВЕРКА ТРАПА В ИГРЕ ", checks - failures, "/", checks)
	quit(1 if failures else 0)
