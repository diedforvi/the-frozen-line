extends SceneTree
# Реальные парковочные коллизии и команда взаимодействия без ввода в ОС.
const V = preload("res://fleet/layout.gd")
const S = preload("res://core/session.gd")
var game
var checked := 0
var failed := 0

func _initialize():
	call_deferred("_test")

func _check(condition: bool, label: String):
	checked += 1
	if not condition:
		failed += 1
		printerr("Ошибка | ", label)

func _advance(count: int):
	for j in count:
		await physics_frame

func _use():
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	game._input(e)
	e.pressed = false
	game._input(e)
	await _advance(3)

func _test():
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game.run.save_path = "user://fleet_cab_test.sav"
	game.prefs.opts.autosave = false
	game.prefs.opts.quality = 0
	if not game.begin(false):
		quit(2)
		return
	for id in 6:
		var device := S.device(id, Vector3.ZERO, id)
		device.vehicle = true
		game.run.d.vehicles.append(device)
		var machine: Dictionary = game.fleet._vehicle(device)
		game.fleet.vehicles[id] = machine
		for side: float in [1, -1]:
			var p := Vector3(7.46 * side, 0, -3.2)
			device.pos = p
			machine.node.position = p
			game.player.warp(p + Vector3(side * (machine.size.x * 0.5 + 0.99), 0.031, 0), side * PI * 0.5, -0.417)
			await _advance(12)
			var label := "%s, X = %.2f" % [V.NAMES[id], p.x]
			_check(not game.player.cross.is_empty() and game.player.cross.collider == machine.body, label + " • луч стоянки")
			await _use()
			_check(game.run.d.riding == id, label + " • посадка")
			_check(game.player.camera.global_position.distance_to(machine.model.to_global(machine.model.eye())) < 0.006,
				label + " • глаза в точке водителя")
			_check(game.player.collision_layer == 0 and machine.body.collision_layer == 0, label + " • исключены взаимные толчки")
			game.player.yaw = side * 1.17
			await _advance(3)
			_check(absf(game.player.camera.rotation.y) > 1.0, label + " • взгляд вбок")
			await _use()
			await _advance(13)
			_check(game.run.d.riding == -1, label + " • выход")
			_check(game.player.collision_mask == 3 and game.player.collision_layer == 4 and machine.body.collision_layer == 1,
				label + " • восстановлены коллизии")
			_check(is_zero_approx(game.player.camera.rotation.y) and not machine.model._occupied, label + " • возврат камеры")
			_check(absf(game.player.position.x - p.x) > machine.size.x * 0.5 + 0.315 and game.player.is_on_floor(),
				label + " • опора на снегу за габаритом")
		machine.node.free()
		game.fleet.vehicles.erase(id)
		game.run.d.vehicles.clear()
	print("ПРОВЕРКА КАБИН  ", checked - failed, "/", checked)
	quit(1 if failed else 0)
