extends RefCounted
## Одинаковые детерминированные выемки для модульной и игровой проверки.
const HANDLE := [Vector3(1.862, 1.88, 5.8), Vector3(0.463, 0.32, 0.31)]
const PASSAGE := [Vector3(1.73, 1.98, 5.75), Vector3(0.97, 1.86, 1.17)]
const THRESHOLD := [Vector3(1.67, 0.33, 5.52), Vector3(0.97, 1.092, 0.94)]
const EDGE := [Vector3(1.66, 0.25, 6.467), Vector3(0.98, 0.91, 0.522)]
const CASES := [[HANDLE], [PASSAGE, THRESHOLD], [EDGE]]
const R = preload("res://train/ramp.gd")
const L = preload("res://train/layout.gd")
const STEPS := ["Только ручка", "Край ступеней", "Свободный трап"]

static func valid_state(car, free_path: bool) -> Dictionary:
	var stairs: MeshInstance3D = car._step
	var body: StaticBody3D = car._ramp
	var checks := {
		"дверь действительно открыта": absf(car._door.position.z - L.DOOR.z - L.LEAF) < 0.001,
		"индикатор препятствия": car.ramp_blocked() != free_path,
		"видимость ступеней": stairs.is_visible_in_tree() == free_path,
		"ход ступеней": absf(stairs.position.x - (R.END if free_path else R.HOME)) < 0.001,
		"слой уклона": body.collision_layer == (1 if free_path else 0),
		"сама форма уклона": body.is_shape_owner_disabled(car._ramp_owner) != free_path
	}
	var contact: Vector3 = car.get_ramp_obstacle()
	checks["маркер контакта"] = (contact == Vector3.ZERO) == free_path
	checks["повторный запрос контакта"] = contact == car.get_ramp_obstacle()
	if not free_path and car._hit_index >= 0:
		var part: Array = R._sweep[car._hit_index]
		var point: Vector3 = contact - car.global_position
		checks["маркер внутри запрещённой области"] = part[0].grow(0.001).has_point(point) and part[1].distance_to(point) < 0.001
		var vicinity := AABB(contact - Vector3.ONE * 0.036, Vector3.ONE * 0.072)
		checks["лёд рядом с отмеченной точкой"] = car._ramp_ice.get_ref().intersects_box(vicinity, part[1])
	# Лучи видят только слой твёрдых тел вагона. Перекрывающий проход
	# ледяной пласт не может спрятать ошибочно включённый коллайдер.
	for x in [2.26, 2.67, 3.054]:
		for z in [R.Z - 0.68, R.Z, R.Z + 0.68]:
			var p: Vector3 = car.global_position + Vector3(x, 1.197, z)
			var ray := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 1.336, 1)
			var hit: Dictionary = car.get_world_3d().direct_space_state.intersect_ray(ray)
			var success: bool = hit.get("collider") == body
			if free_path:
				var y: float = car.global_position.y + R.RISE * (1.0 - (x - R.THRESHOLD) / R.RUN)
				success = success and absf(hit.position.y - y) < 0.003
			checks["физический луч %.2f / %.2f" % [x, z]] = success == free_path
	return checks

static func stowed(car) -> bool:
	return car.ramp_blocked() and not car._step.visible and is_equal_approx(car._step.position.x, R.HOME) \
		and car._ramp.collision_layer == 0 and car._ramp.is_shape_owner_disabled(car._ramp_owner)
