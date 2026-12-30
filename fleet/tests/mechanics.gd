extends SceneTree
# Выполняется автономно через --headless --script res://fleet/tests/mechanics.gd.
const V = preload("res://fleet/vehicle.gd")
const F = preload("res://fleet/layout.gd")
const STEP := 1.0 / 60.0
const TARGET := Vector3(-3.23, 1.71, -1.164)
var attempts := 0
var failures := 0
var bounds := AABB()
var asset_points := {}
var vehicle := V.new()

func _initialize():
	call_deferred("_run")

func check(ok: bool, label: String):
	attempts += 1
	if not ok:
		failures += 1
		push_error("%d. %s" % [vehicle.kind, label])

func _extend(model: ArrayMesh, t: Transform3D):
	if not asset_points.has(model):
		var points := PackedVector3Array()
		for j in model.get_surface_count():
			points.append_array(model.surface_get_arrays(j)[Mesh.ARRAY_VERTEX])
		asset_points[model] = points
	for point: Vector3 in asset_points[model]:
		bounds = bounds.expand(t * point)

func _traverse(node: Node3D):
	if not node.is_visible_in_tree() or node == vehicle._steam:
		return
	var t := vehicle.global_transform.affine_inverse() * node.global_transform
	if node is MeshInstance3D:
		_extend(node.mesh, t)
	# Заглушка рендера в headless возвращает только единичные матрицы.
	# Точное положение траков проверяется при запуске с реальным рендером.
	if node is MultiMeshInstance3D and DisplayServer.get_name() != "headless":
		var batch: MultiMesh = node.multimesh
		for i in batch.instance_count:
			_extend(batch.mesh, t * batch.get_instance_transform(i))
	for child in node.get_children():
		_traverse(child)

func _dimensions():
	bounds = AABB()
	_traverse(vehicle)
	var ext := bounds.position.abs().max(bounds.end.abs()) * Vector3(2, 1, 2)
	var size := vehicle.size_box()
	print(F.NAMES[vehicle.kind], "  габариты, м  ", ext.snapped(Vector3.ONE * 0.001), "  от ", bounds.position, " до ", bounds.end)
	check(ext.x <= size.x + 0.001, "ширина кузова превышает коллизию")
	check(ext.y <= size.y + 0.001, "высота кузова превышает коллизию")
	check(ext.z <= size.z + 0.001, "длина кузова превышает коллизию")
	check(size.x <= 2.401 and (size.z <= 5.201 or vehicle.kind == F.TOW), "размер парковочного места")
	check(bounds.position.y >= -0.02 and bounds.position.y < 0.025, "высота опор")

func _gears():
	var gear := vehicle._gear
	var screws := vehicle.kind == F.VORTEX
	var a: Transform3D = gear._screws[0].transform if screws else gear._links.get_instance_transform(0)
	var b: Transform3D = gear._screws[1].transform if screws else gear._hubs.get_instance_transform(0)
	vehicle.tick(0.125, 3.27, false, 0)
	if screws:
		check(not gear._screws[0].transform.is_equal_approx(a), "обороты винта")
		check(is_equal_approx(gear._screws[0].basis.y.x, -gear._screws[1].basis.y.x), "противовращение винтов")
	elif DisplayServer.get_name() == "headless":
		check(gear._travel > 0.40, "длина проката")
		check(gear._hubs.instance_count >= 4 and gear._links.instance_count >= 34, "ролики и траки")
	else:
		check(not a.is_equal_approx(gear._links.get_instance_transform(0)), "движение траков")
		check(not b.is_equal_approx(gear._hubs.get_instance_transform(0)), "движение роликов")
	vehicle.tick(0.125, -3.27, false, 0)
	var c: Transform3D = gear._screws[0].transform if screws else gear._links.get_instance_transform(0)
	var d: Transform3D = gear._screws[1].transform if screws else gear._hubs.get_instance_transform(0)
	check(a.is_equal_approx(c) and b.is_equal_approx(d) and is_zero_approx(gear._travel), "реверс")
	check(vehicle._meter.text == "012", "скорость в км/ч")

func _arm(side: float):
	vehicle.position.x = side * 5.31
	vehicle.position.z = -9980.0
	var arm := vehicle._arm
	var target := TARGET * Vector3(side, 1, 1)
	for i in 45:
		vehicle.tick(STEP, 0, true, 0.65, target)
	check(arm._spread > 0.999 and arm._rpm > 0.999, "выход на режим")
	check(arm.head.position.is_finite(), "ориентация захвата")
	if vehicle.kind != F.VORTEX:
		check(arm.head.position.distance_to(target) < 0.31, "подвод головки")
		check(arm._links[2].visible == (side < 0), "дополнительное плечо при работе с обратной стороны")
		if vehicle.kind == F.BOREAL:
			check(vehicle._steam.visible, "подача пара")
			check(absf(arm._rotor.rotation.z) > 0.10, "вращение фрезы")
	else:
		var a: Vector3 = arm._frame[1].global_position
		var b: Vector3 = arm._frame[2].global_position
		check(a.x * b.x < -4.0, "охват обоих бортов")
		check(a.y > 4.12 and b.y > 4.12, "высота захвата")
		check(arm._cutters[0].transform.basis.is_finite(), "ориентация резцов")
	for i in 160:
		vehicle.tick(STEP, 0, false, 0.0)
	check(arm.head.position.distance_to(F.STOWED[vehicle.kind]) < 0.002, "возврат в транспортное положение")
	check(arm._rpm <= 0.001 and not vehicle._rotating.visible, "остановка привода")

func _run():
	vehicle.setup(F.VORTEX) # Сборка до добавления в дерево сцены.
	root.add_child(vehicle)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	for id in 6:
		vehicle.position = Vector3(5.31, 0.0, 0.0)
		vehicle.setup(id)
		vehicle.set_driver(false)
		vehicle.tick(STEP, 0, false, 1.15)
		check(vehicle._cargo.visible and is_equal_approx(vehicle._fill, 1.0), "полный кузов")
		_dimensions()
		vehicle.tick(STEP, 0, false, -0.3)
		check(not vehicle._cargo.visible, "пустой кузов")
		camera.position = vehicle.to_global(vehicle.eye())
		vehicle.set_driver(true, 0.076)
		check(vehicle._driver.visible and vehicle._occupied, "посадка")
		if id != F.SLED:
			check(vehicle._light.visible and vehicle._light.light_energy >= 1.0, "фары ночью")
			_gears()
			vehicle.set_driver(true, 1)
			check(not vehicle._light.visible, "дневное освещение")
		vehicle.set_driver(false, 0.5)
		check(not vehicle._driver.visible and not vehicle._occupied, "выход")
		if id >= F.LYNX:
			_arm(1)
			_arm(-1)
	vehicle.free()
	camera.free()
	print("Проверки парка  %d/%d" % [attempts - failures, attempts])
	quit(1 if failures else 0)
