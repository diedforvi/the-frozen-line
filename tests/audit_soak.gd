extends SceneTree
## Повтор одного состояния базы, карты и главного меню. Запуск через scripts/audit_soak.py.
const SEED := "user://soak_seed.sav"
const SLOT := "user://soak_current.sav"
var game
var cycle := 0
var cycles := 0
var work_seconds := 40
var trace_render:=false
var compare_pacing:=false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var profile := OS.get_user_data_dir().replace("\\","/")
	compare_pacing=args.size()==3 and args[2]=="pacing"
	trace_render=compare_pacing or (args.size()==3 and args[2]=="render")
	if not "/.cache/audit_soak/" in profile or (args.size()!=2 and not trace_render) or not FileAccess.file_exists(SEED):
		printerr("Требуется отдельная контрольная точка в каталоге audit_soak.")
		quit(2)
		return
	cycles = int(args[0])
	work_seconds = int(args[1])
	if compare_pacing and (cycles<8 or cycles%4!=0):
		printerr("Для чередования настроек нужны полные группы по четыре цикла, минимум две группы.")
		quit(2)
		return
	if cycles<1 or work_seconds<2 or DisplayServer.get_name()=="headless" or AudioServer.get_driver_name()!="Dummy":
		printerr("Нужны окно, Dummy и положительная продолжительность.")
		quit(2)
		return
	root.unfocusable = true
	root.mouse_passthrough = true
	_run.call_deferred()

func _snapshot() -> Dictionary:
	return {
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"static_bytes": OS.get_static_memory_usage(),
		"video_bytes": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	}

func _emit(event:String, values:Dictionary) -> void:
	values["event"] = event
	values["cycle"] = cycle
	values["ticks_ms"] = Time.get_ticks_msec()
	print("SOAK ",JSON.stringify(values))

func _demand(ok:bool, why:String) -> bool:
	if not ok:
		_emit("fault",{"reason":why})
		_finish_failed.call_deferred()
	return ok

func _finish_failed() -> void:
	game.queue_free()
	await process_frame
	await process_frame
	quit(1)

func _phase(label:String, duration:int) -> void:
	var viewport:=root.get_viewport_rid()
	var trace:={}
	var bins:=[]
	if trace_render:
		for key in ["gpu_ms","cpu_ms","process_ms","physics_ms","calls","primitives"]:trace[key]=PackedFloat64Array()
		if label=="title":
			for i in duration:bins.append({"frames":0,"over34":0,"max_ms":0.})
	var previous := Time.get_ticks_usec()
	var start := previous
	var samples := PackedFloat64Array()
	_emit("begin",{"phase":label})
	var long_frames := 0
	while Time.get_ticks_usec()-start < duration*1000000:
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := (now-previous)/1000.0
		previous = now
		samples.append(dt)
		if dt>34.0: long_frames+=1
		if trace_render:
			# Время рендерера может поступать с задержкой в несколько кадров.
			# Сопоставляем распределения за этап целиком.
			trace.gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
			trace.cpu_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
			trace.process_ms.append(1000.*Performance.get_monitor(Performance.TIME_PROCESS))
			trace.physics_ms.append(1000.*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
			trace.calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			trace.primitives.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			if not bins.is_empty():
				var index:=mini(duration-1,floori((now-start)*.000001))
				bins[index].frames+=1
				if dt>34.:bins[index].over34+=1
				bins[index].max_ms=maxf(bins[index].max_ms,dt)
	samples.sort()
	var data := _snapshot()
	data.merge({"phase":label,"frames":samples.size(),"p50":samples[ceili(samples.size()*.50)-1],
		"p95":samples[ceili(samples.size()*.95)-1],"p99":samples[ceili(samples.size()*.99)-1],
		"max":samples[-1],"over34":long_frames})
	if trace_render:
		data.render={}
		data.window={"size":[root.size.x,root.size.y],"focused":root.has_focus(),
			"vsync":DisplayServer.window_get_vsync_mode(),"max_fps":Engine.max_fps}
		if not bins.is_empty():data.seconds=bins
		for key in trace:
			var items:PackedFloat64Array=trace[key]
			items.sort()
			data.render[key]={"p50":items[ceili(items.size()*.50)-1],"p95":items[ceili(items.size()*.95)-1],
				"p99":items[ceili(items.size()*.99)-1],"max":items[-1]}
	_emit("end",data)

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game.prefs.defaults()
	game.prefs.opts.autosave = false
	game.prefs.opts.vsync = false
	game.prefs.opts.fullscreen = false
	game.prefs.opts.quality = 1
	game.prefs.opts.scale = .92
	game.configure()
	game.audio.setup(game.prefs.opts,false)
	Engine.max_fps = 60
	if trace_render:RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	game.run.save_path = SLOT
	_emit("setup",{"gpu":RenderingServer.get_video_adapter_name(),"engine":Engine.get_version_info().string,
		"size":[root.size.x,root.size.y],"scale":root.scaling_3d_scale,"msaa":root.msaa_3d,"max_fps":Engine.max_fps})
	for index in cycles:
		cycle=index+1
		if compare_pacing:
			# В каждой четвёрке обе настройки занимают по одной ранней
			# и поздней позиции. Файл настроек игрока не используется.
			game.prefs.opts.vsync=index%4 in [1,2]
			game.prefs.apply(root)
			var expected:=DisplayServer.VSYNC_ENABLED if game.prefs.opts.vsync else DisplayServer.VSYNC_DISABLED
			if not _demand(DisplayServer.window_get_vsync_mode()==expected,"Режим вывода не переключился"):return
		# Восстанавливаем тот же снимок, чтобы усталость базы и ход часов не меняли нагрузку.
		if not _demand(DirAccess.copy_absolute(ProjectSettings.globalize_path(SEED),
			ProjectSettings.globalize_path(SLOT))==OK,"Копирование снимка"):return
		var transition := Time.get_ticks_usec()
		game.menu_command("load")
		await process_frame
		if not _demand(game.playing and game.ui.page=="","Продолжение партии"):return
		var d:Dictionary=game.run.d
		var mined:float=d.auto_kg
		_emit("load",{"ms":(Time.get_ticks_usec()-transition)/1000.0,
			"stations":d.stations.size(),"vehicles":d.vehicles.size(),"auto_kg":mined,"pos":str(d.player)})
		if not _demand(d.stations.size()==23 and d.vehicles.size()==3,"Оснащение производственного стенда"):return
		await _phase("base",work_seconds)
		var gain:float=d.auto_kg-mined
		if not _demand(gain>0.0,"В ходе замера база не добывала лёд"):return
		game.open_menu("map")
		await _phase("map",2)
		if not _demand(is_equal_approx(d.auto_kg,mined+gain),"Добыча продолжилась в карте"):return
		var money:float=d.money
		transition=Time.get_ticks_usec()
		game.menu_command("home")
		await process_frame
		if not _demand(not game.playing and game.ui.page=="title","Возврат в главное меню"):return
		_emit("home",{"ms":(Time.get_ticks_usec()-transition)/1000.0,"добыто_кг":gain})
		await _phase("title",6)
		# Проверяем запись, которая реально была сделана при возврате в меню.
		var written=game.run.get_script().new()
		written.save_path=SLOT
		if not _demand(written.load_save() and not written.from_backup and written.d.money==money and
				is_equal_approx(written.d.auto_kg,mined+gain),"Повторное чтение рабочего слота"):return
	if trace_render:RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),false)
	_emit("close",_snapshot())
	game.menu_command("quit")
	await create_timer(10.0).timeout
	_demand(false,"Обработчик выхода не завершил приложение")
