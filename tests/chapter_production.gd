extends "res://tests/chapter_flow.gd"
## Создаёт два маршрута обычными кнопками без test_mode, проверяет
## переназначение и смену окна на собственных файлах. Обычный профиль
## пользователя и запуск с выводом на экран для этой проверки запрещены.

func _event(code:int,down:bool):
	var ev:=InputEventKey.new()
	ev.keycode=code as Key
	ev.physical_keycode=code as Key
	ev.pressed=down
	Input.parse_input_event(ev)
	await frames(2)

func _tap(code:int):
	await _event(code,true)
	await _event(code,false)

func _boot():
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	m=scene.chapter
	await frames(12)
	check(not scene.test_mode and ui.page=="title","главное меню")
	check(not scene.audio.disabled,"внутренний микшер включён")
	check(scene.prefs.opts.voice==0.,"сохранено отключение речи")
	check(scene.prefs.keys.interact==KEY_C and scene.prefs.keys.worklog==KEY_L,"привязки в профиле")

func _unload():
	scene.audio.disabled=true
	scene.chapter.sound.hush()
	for player in scene.audio.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	scene.queue_free()
	var wait:=Time.get_ticks_msec()+220
	while Time.get_ticks_msec()<wait:
		await process_frame
		OS.delay_msec(3)
	await frames(5)

func go():
	var here:=OS.get_user_data_dir()
	if graphic or AudioServer.get_driver_name()!="Dummy" or "chapter_profile_" not in here or "/.cache/" not in here:
		printerr("Только изолированный свежий профиль .cache/.../chapter_profile_... и --headless --audio-driver Dummy")
		quit(2)
		return
	if FileAccess.file_exists("user://preferences.cfg") or FileAccess.file_exists("user://railway.sav"):
		printerr("Для проверки требуется пустой отдельный профиль")
		quit(2)
		return
	var cfg:=ConfigFile.new()
	cfg.set_value("game","sound",.0)
	cfg.set_value("game","music",.0)
	cfg.set_value("keys","interact",KEY_C)
	cfg.set_value("keys","worklog",KEY_L)
	cfg.save("user://preferences.cfg")
	await _boot()
	# В первой игре сохраняем момент до выезда на станцию.
	await action("new")
	check(m.cinematic and run.save_path=="user://railway.sav","первая сцена первого маршрута")
	if not m.cinematic:await _end_run();return
	await frames(123)
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var t:float=m.now
	await frames(10)
	check(m.paused and t==m.now,"пауза при потере фокуса")
	await _tap(KEY_F5)
	check(m.saved>0. and FileAccess.file_exists("user://railway.sav"),"быстрая запись")
	await action("home")
	check(ui.page=="title" and scene.slots.latest().size()==1,"выход в заголовок")
	var first:=FileAccess.get_file_as_bytes("user://railway.sav")
	await _unload()
	await _boot()
	await action("load")
	check(m.paused and m.loaded and absf(t-m.now)<.00001,"полный перезапуск")
	await _tap(KEY_E)
	check(m.paused,"старая клавиша не продолжает")
	await _tap(KEY_C)
	check(not m.paused and m.now>t,"новая клавиша продолжает")
	await _tap(KEY_ESCAPE)
	await action("home")
	first=FileAccess.get_file_as_bytes("user://railway.sav")
	await action("new")
	if ui.page=="confirm":await action("restart")
	check(run.save_path=="user://railway_002.sav" and not m.loaded,"новый свободный номер")
	await _event(KEY_SPACE,true)
	await frames(38)
	await _event(KEY_SPACE,false)
	check(ui.page=="" and run.d.chapter.introduced and run.d.chapter.skipped==["intro"],"пропуск на линии")
	check(scene.slots.latest().size()==2,"автосохранение после пропуска")
	check(first==FileAccess.get_file_as_bytes("user://railway.sav"),"первый маршрут не изменился")
	await _tap(KEY_L)
	check(ui.page=="casebook","новый журнал")
	await _tap(KEY_L)
	check(ui.page=="","возврат из журнала")
	await _tap(KEY_B)
	await action("tab","upgrades")
	check(ui.page=="upgrades","переход на ветви")
	await _tap(KEY_B)
	check(ui.page=="","закрытие депо")
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(ui.page=="pause","обычная пауза после фокуса")
	var before:float=run.d.elapsed
	await frames(32)
	check(before==run.d.elapsed,"экономика на паузе")
	await action("home")
	check(ui.page=="title" and first==FileAccess.get_file_as_bytes("user://railway.sav"),"два независимых маршрута")
	await _unload()
	print("Полный режим   ",good," проверок, кликов ",clicks,"   ошибок ",bad)
	quit(0 if bad==0 else 1)
