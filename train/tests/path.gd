extends SceneTree
# godot --headless --path . --fixed-fps 60 --script res://train/tests/path.gd
# Не использует сохранения. Капсула проходит каждый проверяемый отрезок без телепортации.
const Car = preload("res://train/car.gd")
const L = preload("res://train/layout.gd")
var player: CharacterBody3D
var car
var errors := 0
var checks := 0

func _initialize():
	call_deferred("_test")

func _check(condition: bool, what: String):
	checks += 1
	if not condition:
		errors += 1
		printerr("Не пройдено | ", L.SIGNS[car.kind], " • ", what, " у ", player.position - car.position)

func _make_rig():
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.position = Vector3(0, -0.5, -4990)
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(20, 1, 10020)
	ground.add_child(shape)
	root.add_child(ground)
	player = CharacterBody3D.new()
	player.floor_snap_length = 0.28
	player.collision_layer = 4
	player.collision_mask = 3
	var pawn := CollisionShape3D.new()
	pawn.shape = CapsuleShape3D.new()
	pawn.shape.radius = 0.32
	pawn.shape.height = 1.78
	pawn.position.y = 0.89
	player.add_child(pawn)
	root.add_child(player)

func _test():
	_make_rig()
	for k in 8:
		var id: int = [0, 1, 2, 5, 3, 4, 6, 499][k]
		var state := {}
		var origin := Vector3(0, 0, id * -20.0)
		car = Car.new()
		root.add_child(car)
		car.position = origin
		car.setup(id, k, state, true)
		player.position = origin + Vector3(3.95, 0.01, 5.8)
		player.velocity = Vector3.ZERO
		for i in 4:
			await physics_frame
		_check(_action(car.handle_pos()) == "door", "ручка")
		await _walk(Vector3(0, 0, 5.8))
		_check(player.position.x > 1.79, "закрытая дверь")
		# В том числе открытие стоя вплотную к ручке.
		state.open = true
		car.refresh()
		car.update_ramp(null)
		await _stay(44)
		await _walk(Vector3(0, 0, 5.8))
		_check(absf(player.position.x) < 0.18 and player.position.y > 0.875, "вход по трапу")
		_check(_action(car.breaker_pos()) == "breaker", "автомат у входа доступен")
		_check(not car._fixtures[0].visible and car._breaker_lever.rotation.x > 0.6, "обесточенный щиток")
		state.powered = true
		car.refresh()
		await physics_frame
		_check(car._fixtures[0].visible and car._breaker_lever.rotation.x > 0.6, "автоматическое включение света")
		_check(_action(car.breaker_pos()) == "breaker", "ручное включение после автоматического")
		state.switched = true
		car.refresh()
		await _stay(21)
		_check(car._breaker_lever.rotation.x < -0.6, "рукоять поднялась")
		_check(_action(car.breaker_pos()) == "breaker", "доступ к справке")
		var loot: Vector3 = car.loot_pos() - origin
		await _walk(Vector3(0, 0, loot.z))
		_check(absf(player.position.z - origin.z - loot.z) < 0.13, "проход до находки")
		_check(_action(car.loot_pos()) == "loot", "луч до находки")
		state.loot = true
		car.refresh()
		await physics_frame
		_check(_action(car.loot_pos()) != "loot", "изъятие находки")
		if k == L.ENGINE:
			await _walk(Vector3(0, 0, -6.88))
			_check(_action(car.ignition_pos()) == "ignition", "кнопка пуска")
		var side := L.direction(k)
		await _walk(Vector3(0, 0, side * 5.92))
		_check(_action(car.secret_pos()) == "secret", "поворотная роза архива")
		_check(_action(car.bonus_pos()) != "bonus", "тайник недоступен до открытия")
		state.secret = true
		car.refresh()
		await _stay(48)
		await _walk(Vector3(0, 0, side * 7.539))
		_check(absf(player.position.z - origin.z) > 7.386, "проход в архив")
		_check(_action(car.bonus_pos()) == "bonus", "получение компаса")
		state.bonus = true
		car.refresh()
		await physics_frame
		_check(_action(car.bonus_pos()) != "bonus", "повторное получение компаса исключено")
		await _walk(Vector3(0, 0, 5.8))
		await _walk(Vector3(3.94, 0, 5.8))
		_check(player.position.x > 3.75, "выход по трапу")
		car.free()
		car = Car.new()
		root.add_child(car)
		car.position = origin
		car.setup(id, k, state, true)
		car.update_ramp(null)
		await _stay(3)
		_check(_action(car.handle_pos()) == "door", "ручка сдвинутой двери")
		_check(_action(origin + L.HANDLE) == "", "открытый проход после выгрузки")
		_check(car._fixtures[0].visible and car._breaker_lever.rotation.x < -0.6, "после загрузки свет и связь включены")
		_check(car.state.loot and car.state.secret and car.state.bonus and car.state.open, "словарь после загрузки")
		car.free()
		print(L.SIGNS[k], "  ", checks, " проверок, ошибок ", errors)
	print("ПРОВЕРКА ВАГОНОВ  ", checks - errors, "/", checks)
	quit(1 if errors else 0)

func _action(goal: Vector3) -> String:
	var p := player.position + Vector3.UP * 1.63
	var q := PhysicsRayQueryParameters3D.create(p, goal, 3)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		return str(hit.collider.get_meta("action",""))
	return ""

func _walk(local: Vector3):
	var dest: Vector3 = car.position + local
	var last := player.position
	var stopped := 0
	for i in 341:
		await physics_frame
		var delta := dest - player.position
		delta.y = 0
		if delta.length() < 0.055:
			return
		var v := delta.normalized() * 4.6
		player.velocity = Vector3(v.x, minf(-0.15, player.velocity.y - 0.34), v.z)
		player.move_and_slide()
		if last.distance_to(player.position) < 0.0007:
			stopped += 1
		else:
			stopped = 0
		last = player.position
		if stopped > 5:
			return

func _stay(count: int):
	for i in count:
		await physics_frame
		player.velocity = Vector3(0, minf(-0.15, player.velocity.y - 0.34), 0)
		player.move_and_slide()
