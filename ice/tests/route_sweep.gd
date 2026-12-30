extends SceneTree
## Проверка всего каталога вне зоны отрисовки. Сохранение партии не затрагивается.
const Ice = preload("res://ice/ice.gd")
const C = preload("res://core/catalog.gd")
const L = preload("res://train/layout.gd")

func _init() -> void:
	var total := 0.0
	var collected := 0.0
	var minimum := INF
	var maximum := 0.0
	var strokes := 0
	var restored := 0
	var timer := Time.get_ticks_usec()
	for i in C.COUNT:
		var solver := Ice.new()
		solver.position.z = -C.STEP * i
		solver.setup_robot(i, C.sort_id(i), C.thickness(i), {})
		if not solver.has_ice(solver.position + L.HANDLE) or solver.has_ice(solver.position + Vector3.UP * 1.8):
			_failure(i, "Ручка или салон не соответствует профилю")
			return
		var stock := solver.total_kg()
		minimum = minf(minimum, stock)
		maximum = maxf(maximum, stock)
		var harvested := 0.0
		var n := 0
		while not solver.is_clear():
			var chunk := solver.dig(solver.next_target(), Vector3(6,5,4), 4200.)
			if chunk <= 0.0 or chunk > 4200.0 or n >= 180:
				_failure(i, "Робот остановился или перегружен")
				return
			harvested += chunk
			n += 1
			if n == 4 and i % 17 == 0:
				var record := solver.get_state()
				solver.free()
				solver = Ice.new()
				solver.position.z = -C.STEP * i
				solver.setup_robot(i, C.sort_id(i), C.thickness(i), record)
				restored += 1
		if n <= 1 or harvested < stock * (1.0 - Ice.IceField.RESIDUE) - 0.001 or harvested > stock + 0.001:
			_failure(i, "Нарушен баланс массы")
			return
		if solver.get_state().has("field") or solver.progress() != 1.0:
			_failure(i, "Осталась геометрия после зачистки")
			return
		solver.free()
		total += stock
		collected += harvested
		strokes += n
	print("Готово ", C.COUNT, " вагонов, ", strokes, " операций, ", restored, " повторных загрузок")
	print("Начальный запас ",total, " кг, извлечено ", collected, " кг, выход ", collected / total * 100.0, "%")
	print("Запас на вагон ",minimum, " … ",maximum, " кг")
	print("Тест занял %.3f с" % ((Time.get_ticks_usec()-timer)*.000001))
	quit()

func _failure(i: int, reason: String) -> void:
	push_error("%s, вагон %d" % [reason, i + 1])
	quit(1)
