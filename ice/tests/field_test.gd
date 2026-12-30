extends SceneTree
const IceField = preload("res://ice/field.gd")

func _init() -> void:
	for thickness in [0.35, 0.4, 0.8, 1.5, 2.5, 3.0]:
		var f := IceField.new()
		var tick := Time.get_ticks_usec()
		f.setup(0, thickness, {})
		print(thickness, " generated ", (Time.get_ticks_usec() - tick) / 1000.0, "ms initial ", f.initial_kg, "kg, dims ", f.dimensions)
		assert(f.contains(Vector3(1.63, 1.88, 5.80)))
		var hit := Vector3(1.62, 1.88, 5.8)
		while f.contains(hit):
			hit.x += 0.005
		tick = Time.get_ticks_usec()
		var kg := f.cut(hit, Vector3.ONE * 0.3, 80.0)
		print("  first hit ", kg, "kg at ", hit, " took ", (Time.get_ticks_usec() - tick) / 1000.0, "ms")
		assert(kg > 2.0 and kg < 8.0)
		assert(f.cut(hit, Vector3.ONE * 0.3, 80.0) < .001)
		tick = Time.get_ticks_usec()
		var saved := f.snapshot()
		print("  save ", saved.field.size(), " bytes ", (Time.get_ticks_usec() - tick) / 1000.0, "ms")
		var f2 := IceField.new()
		f2.setup(0, thickness, saved)
		assert(f2.values == f.values)
		assert(f2.left_kg == f.left_kg)
		var small := f.cut(f.next_target(), Vector3.ONE * 0.7, 1.0)
		assert(absf(small - 1.0) < 0.001)
		print("  clipped ", small, "kg")
		tick = Time.get_ticks_usec()
		var n := 0
		while not f.cleared and n < 100:
			kg = f.cut(f.next_target(), Vector3(6,5,4), 50000.0)
			assert(kg > 0.0)
			n += 1
		print("  robot completed ", n, " hits, ", (Time.get_ticks_usec() - tick) / 1000.0, "ms")
		assert(f.cleared)
	print("field_test success")
	quit()
