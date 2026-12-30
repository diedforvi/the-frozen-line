extends "res://train/tests/path.gd"
# Реальные ледяные поля и физика. Для контрольных снимков на диске есть ramp_game.gd.
const Ice = preload("res://ice/ice.gd")
const Cases = preload("res://train/tests/ramp_cases.gd")
const R = preload("res://train/ramp.gd")
var ice
var origin := Vector3.ZERO

func _spawn(data := {}, field := {}):
	car = Car.new()
	root.add_child(car)
	car.position = origin
	car.setup(0, L.MAIL, data, true)
	ice = Ice.new()
	root.add_child(ice)
	ice.position = origin
	ice.setup(0, 0, 0.4, field, true)
	car.update_ramp(ice)
	player.position = origin + Vector3(3.964, 0.005, 5.8)
	player.velocity = Vector3.ZERO
	await _stay(5)

func _dig(brush: Array) -> float:
	var amount: float = ice.dig(origin + brush[0], brush[1], 1200)
	car.update_ramp(ice)
	ice.flush_mesh()
	return amount

func _inspect(free_path: bool, label: String):
	var result := Cases.valid_state(car, free_path)
	for key: String in result:
		_check(result[key], label + " • " + key)

func _mesh_covered():
	# Проверяем геометрию запечённого шаблона, включая рифление и крепёж.
	var points: PackedVector3Array = car._step.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var solids := []
	for part: Array in R._sweep:
		solids.append([part[0].grow(0.00002), part[1]])
	for t: float in [0.0, 0.14, 0.4, 0.685, 0.9, 1.0]:
		var translation := Vector3(lerpf(R.HOME, R.END, t), 0, R.Z)
		var outside := 0
		for vertex: Vector3 in points:
			var q := vertex + translation
			var matched := false
			for solid: Array in solids:
				if solid[0].has_point(q) and solid[1].distance_to(q) <= 0.00002:
					matched = true
					break
			if not matched:
				outside += 1
		_check(outside == 0, "ход %.1f %% • вне зоны %d вершин" % [t * 100.0, outside])

func _reload(free_path: bool, label: String):
	# Пересоздаём оба узла из сериализованных данных, без живых ссылок.
	var saved: Dictionary = bytes_to_var(var_to_bytes({"car":car.state, "ice":ice.get_state()}))
	var before: float = ice.remaining_kg()
	ice.free()
	car.free()
	await _spawn(saved.car, saved.ice)
	_check(is_equal_approx(before, ice.remaining_kg()), label + " • масса при загрузке")
	_inspect(free_path, label + " после загрузки")

func _crossing(free_path: bool):
	await _walk(Vector3(0, 0, R.Z))
	if free_path:
		_check(absf(player.position.x) < 0.15 and player.position.y > 0.87, "вход по трапу")
	else:
		_check(player.position.x > 1.55 and player.position.y < 0.09, "нет подъёма на невидимый трап")
	await _walk(Vector3(3.94, 0, R.Z))
	_check(player.position.x > 3.75, "обратный путь к точке осмотра")

func _test():
	_make_rig()
	await _spawn()
	_check(_action(car.handle_pos()) == "", "ручка подо льдом")
	for stage in Cases.CASES.size():
		var label: String = Cases.STEPS[stage]
		var free_path := stage == 2
		var amount := 0.0
		for d in Cases.CASES[stage]:
			amount += _dig(d)
		var before: float = ice.remaining_kg()
		_check(amount > 0.0 and not ice.is_clear(), label + " • изменён только локальный объём")
		if stage == 0:
			await _stay(4)
			_check(_action(car.handle_pos()) == "door", "локальная расчистка ручки")
			car.state.open = true
			car.refresh()
			car.update_ramp(ice)
			_mesh_covered()
		elif stage == 1:
			_check(not ice.intersects_box(AABB(Vector3(1.1, -0.07, 5.44), Vector3(2.13, 1.04, 0.72))),
				"по оси движения лёд отсутствует")
			_check(ice.intersects_box(AABB(Vector3(1.1, -0.07, 6.37), Vector3(2.13, 0.75, 0.14))),
				"выступ у боковины остался")
		var clean := true
		var moving := false
		for j in 49:
			await _stay(1)
			if not free_path:
				clean = clean and Cases.stowed(car)
			elif car._step.position.x > R.HOME and car._step.position.x < R.END - 0.005:
				moving = true
				clean = clean and car._ramp.collision_layer == 0 and car._ramp.is_shape_owner_disabled(car._ramp_owner)
			if j == 6:
				car.refresh()
				car.update_ramp(ice)
		_check(clean and moving == free_path, label + " • привод и коллизия на промежуточных кадрах")
		_check(before == ice.remaining_kg(), label + " • нет самопроизвольной добычи")
		_inspect(free_path, label)
		await _crossing(free_path)
		await _reload(free_path, label)
		await _crossing(free_path)
		print(label, "  выемка %.2f кг • прогресс %.2f %%" % [amount, ice.progress() * 100.0])
	# Обратная проверка. Низ свободен, но неповреждённая верхняя часть льда
	# мешает игроку войти. Всё равно обязаны работать и ступени, и уклон.
	car.free()
	ice.free()
	origin.z = -9980.0
	await _spawn()
	_dig(Cases.HANDLE)
	car.state.open = true
	car.refresh()
	car.update_ramp(ice)
	_dig([Vector3(1.67, 0.33, 5.8), Vector3(1.15, 1.20, 1.38)])
	await _stay(48)
	_check(ice.has_ice(origin + Vector3(1.78, 2.42, R.Z)), "лёд над площадкой")
	_inspect(true, "свободный трап при закупоренном проёме")
	await _walk(Vector3(0, 0, R.Z))
	_check(player.position.x > 1.65 and player.position.y > 0.16, "подъём к закупоренному проёму")
	await _reload(true, "непроходимая дверь с выдвинутым трапом")
	# Редкая граница. Ширина 1,076 оставляет именно участок под внешней
	# направляющей. Он расположен уже за плоскостью физического уклона.
	car.free()
	ice.free()
	origin.z = 0.0
	await _spawn({"open":true})
	_dig(Cases.HANDLE)
	_dig(Cases.PASSAGE)
	_dig([Cases.THRESHOLD[0], Vector3(0.97, 1.092, 1.076)])
	await _stay(45)
	var center_clear := true
	for j in 4:
		var part: Array = R._sweep[j]
		center_clear = center_clear and not ice.intersects_box(part[0], part[1])
	_check(center_clear and R.intersects(ice, origin), "боковина выступает за центральный уклон")
	_inspect(false, "зацеп только за боковину")
	_dig(Cases.EDGE)
	await _stay(8)
	car.state.open = false
	car.refresh()
	car.update_ramp(ice)
	await _stay(48)
	_check(not car._step.visible and car._ramp.collision_layer == 0 and not car.ramp_blocked(),
		"закрытие отменяет прерванную анимацию и отложенное включение коллизии")
	print("ВХОД ЧЕРЕЗ ЛЁД ", checks - errors, "/", checks)
	quit(1 if errors else 0)
