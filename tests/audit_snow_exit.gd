extends SceneTree
## Повторное создание и удаление снега в окне и без окна. При запуске также
## проверить код выхода и stderr движка после последнего кадра.
var checks:=0
var failures:=0

func _initialize()->void:
	root.unfocusable=true
	root.mouse_passthrough=true
	_check_snow.call_deferred()

func _expect(condition:bool,reason:String)->void:
	checks+=1
	if not condition:
		failures+=1
		printerr("Снег · ",reason)

func _frames(count:int)->void:
	for frame in count:await process_frame

func _check_snow()->void:
	var graphical:=DisplayServer.get_name()!="headless"
	if AudioServer.get_driver_name()!="Dummy":
		printerr("Для проверки нужен виртуальный аудиодрайвер Dummy")
		quit(2)
		return
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.position=Vector3(0,1.5,3)
	camera.current=true
	for cycle in 3:
		var air=load("res://world/atmosphere.gd").new(true)
		_expect(air.particles.process_material==air.snow_settings,"До входа в сцену привязан материал снега")
		_properties(air.snow_settings)
		air.particles.use_fixed_seed=true
		air.particles.seed=317
		root.add_child(air)
		# У перрона в одном кадре стартуют и снег, и простые эмиттеры пара.
		var steam:=GPUParticles3D.new()
		steam.process_material=ParticleProcessMaterial.new()
		steam.draw_pass_1=QuadMesh.new()
		root.add_child(steam)
		var lifetime:WeakRef=weakref(air.snow_settings)
		_expect(air.particles.process_material==air.snow_settings,"Привязан материал снежинок")
		air.settings(cycle,true)
		_expect(air.particles.amount==[490,1250,2380][cycle],"Количество частиц по качеству")
		await _frames(20)
		if graphical:await RenderingServer.frame_post_draw
		if graphical and cycle==1:
			var picture:=root.get_texture().get_image()
			_expect(picture!=null and not picture.is_empty(),"Отрисован кадр")
			if picture!=null and OS.get_cmdline_user_args().has("кадр") and "/.cache/" in OS.get_user_data_dir():
				_expect(picture.save_png("user://audit_snow.png")==OK,"Кадр записан в тестовый профиль")
		air.queue_free()
		steam.queue_free()
		await _frames(5)
		_expect(lifetime.get_ref()==null,"Материал освобождён")
	await _independent()
	camera.queue_free()
	await _frames(8)
	print("Снег · циклов 3, проверок ",checks,", ошибок ",failures)
	quit(1 if failures else 0)

func _properties(snow:ParticleProcessMaterial)->void:
	_expect(snow.emission_shape==ParticleProcessMaterial.EMISSION_SHAPE_BOX and snow.emission_box_extents.is_equal_approx(Vector3(13,6,13)),"Объём снега")
	_expect(snow.direction.is_equal_approx(Vector3(.32,-1.,-.12)) and is_equal_approx(snow.spread,24.),"Направление и разброс")
	_expect(is_equal_approx(snow.initial_velocity_min,.64) and is_equal_approx(snow.initial_velocity_max,1.66),"Начальная скорость")
	_expect(is_equal_approx(snow.scale_min,.008) and is_equal_approx(snow.scale_max,.038),"Размер снежинок")
	_expect(snow.turbulence_enabled and is_equal_approx(snow.turbulence_noise_scale,4.),"Турбулентность")
	_expect(is_equal_approx(snow.turbulence_influence_min,.06) and is_equal_approx(snow.turbulence_influence_max,.28),"Влияние турбулентности")

func _independent()->void:
	var other_view:=SubViewport.new()
	other_view.own_world_3d=true
	root.add_child(other_view)
	var air=load("res://world/atmosphere.gd")
	var first=air.new(true)
	var second=air.new(true)
	root.add_child(first)
	other_view.add_child(second)
	var original:Vector3=second.snow_settings.gravity
	first.wind=.95
	first.update_sky(12.,2)
	_expect(first.snow_settings!=second.snow_settings,"Два мира получили разные экземпляры")
	_expect(not first.snow_settings.gravity.is_equal_approx(original) and second.snow_settings.gravity.is_equal_approx(original),"Ветер одного мира не затронул другой")
	var first_ref:WeakRef=weakref(first.snow_settings)
	var second_ref:WeakRef=weakref(second.snow_settings)
	first.queue_free()
	other_view.queue_free()
	await _frames(5)
	_expect(first_ref.get_ref()==null and second_ref.get_ref()==null,"Оба экземпляра освобождены")
