extends SceneTree
## Измеряет реальный путь от вызова dig до обновления физики.
const Ice = preload("res://ice/ice.gd")

func _init() -> void:
	run.call_deferred()

func run() -> void:
	for thickness in [0.4,1.8,3.0]:
		var ice := Ice.new()
		root.add_child(ice)
		var init := Time.get_ticks_usec()
		ice.setup(0,0,thickness,{},true)
		print("Глубина ", thickness, " м, подготовка ", (Time.get_ticks_usec()-init)*0.001, " мс")
		await physics_frame
		var point := Vector3(1.70 + thickness, 1.88, 5.80)
		for p in [[Vector3(.31,.30,.3), 34.], [Vector3(.29,.40,.65), 34.], [Vector3(1,1,1),500.],
				[Vector3(2.5,1.2,1.3),1500.], [Vector3(6,5,4), 50000.], [Vector3(6,5,4), 5000.],
				[Vector3(8,7,6),14000.], [Vector3(8,7,6),14000.], [Vector3(8,7,6),14000.]]:
			if ice.is_clear():
				break
			var start := Time.get_ticks_usec()
			var kg := ice.dig(point,p[0],p[1])
			var tick := Time.get_ticks_usec() - start
			var frames := 0
			while ice.is_rebuilding():
				frames += 1
				await process_frame
			print("  ", p[0], "  %.2f кг, расчёт %.3f мс, сетка через %d кадров" % [kg, tick*.001,frames])
			if kg < .001 or p[0].x >= 2.5:
				point = ice.next_target()
			await physics_frame
		ice.queue_free()
		await physics_frame
	quit()
