extends SceneTree
# Контроль размеров, уровня ресурсов и положений приводов.
const Machine = preload("res://works/machine.gd")

var failures := PackedStringArray()

func test(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)
		push_error(what)

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var unit := Machine.new()
	root.add_child(unit)
	for id in [0,1,3,4,5,0]:
		unit.position = Vector3.ZERO
		unit.setup(id)
		await process_frame
		var limits := unit.size_box()
		var box := unit._hull.mesh.get_aabb()
		var allowed := AABB(Vector3(-limits.x*0.5,-0.001,-limits.z*0.5),limits+Vector3.UP*0.002)
		test(allowed.encloses(box),"Нарушен габарит %d"%id)
		test(unit._hull.mesh.get_surface_count()==1,"Слишком много поверхностей %d"%id)
		test(limits.x<=(1.5 if id>=3 else 2.5),"Ширина модели %d"%id)
		for j in 121:
			unit.tick(1.0/60,true,j/120.0,true,(120.0-j)/120.0)
		test(is_equal_approx(unit._body.get_shader_parameter("supply"),1.0),"Загрузка %d"%id)
		if id==0:
			test(unit._fire.visible and unit._steam.visible,"Котёл погашен")
			test(is_zero_approx(unit._body.get_shader_parameter("water_fraction")),"Вода и лёд должны быть независимы")
			unit.tick(1.0,true,0.88,false)
			test(is_equal_approx(unit._body.get_shader_parameter("water_fraction"),0.88),"Старый интерфейс")
		if id in [3,5]:
			test(not unit._drive_view._jets.visible,"Робот на земле %d"%id)
			unit.position = Vector3(7,3.8,-9133)
			var target := Vector3(5,2.1,-9134)
			unit.aim_at(target)
			for j in 12:
				unit.tick(1.0/60,true,0.7,true)
			test(unit._drive_view._jets.visible,"Воздушный ход %d"%id)
			for tip in unit._drive_view._tips:
				test(tip.visible and tip.to_global(Vector3.UP).distance_to(target)<0.004,"Наведение %d"%id)
			unit.tick(1.0,false,0.2,false)
			for tip in unit._drive_view._tips:
				test(not tip.visible,"Рабочий ход не завершён %d"%id)
			test(unit._hull.transform.is_equal_approx(Transform3D.IDENTITY),"Не вернулась ориентация %d"%id)
		unit.tick(1.1,false,-0.11,false)
		test(is_zero_approx(unit._body.get_shader_parameter("supply")),"Минимум загрузки %d"%id)
		if id==0:
			test(not unit._fire.visible and not unit._steam.visible,"Горелка ещё работает")
		if id==4:
			test(is_zero_approx(unit._lift),"Курьер не сел")
	unit.queue_free()
	await process_frame
	print("Проверка оборудования. Пять моделей, повторное создание и полёт. Ошибок ",failures.size())
	quit(failures.size())
