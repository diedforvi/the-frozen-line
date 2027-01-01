extends "res://tests/ui_game.gd"
## Реальные действия настроек и вкладок. Физические события даёт сценарий.
## Не затрагиваем сохранённые назначения игрока.
var before:=false

func go():
	root.unfocusable=true
	before="before" in OS.get_cmdline_user_args()
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	scene.prefs.save_path="user://shortcuts%d.cfg"%root.size.y
	scene.prefs.defaults()
	run.save_path="user://shortcuts%d.sav"%root.size.y
	folder="res://.cache/contact140/shortcuts_%d/"%root.size.y
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene.begin(false)
	await frames(9)
	_key(KEY_B)
	check(ui.page=="tools","магазин с B")
	await action("tab","upgrades")
	await snap("start")
	_key(KEY_B)
	print("B после улучшений оставляет страницу «",ui.page,"»")
	if before:
		check(ui.page=="tools","повтор исходной ошибки")
		await finish()
		return
	check(ui.page=="","B закрывает всё депо")
	if ui.page!="":_key(KEY_ESCAPE)
	await verify_group(KEY_B)
	_key(KEY_B)
	_key(KEY_V)
	check(ui.page=="vehicles","быстрый переход к технике из инструментов")
	_key(KEY_V)
	check(ui.page=="","повторное V закрывает технику")
	_key(KEY_V)
	_key(KEY_B)
	check(ui.page=="","B закрывает и прямой вход в транспорт")
	_key(KEY_G)
	await action("tab","network")
	_key(KEY_G)
	check(ui.page=="","G закрывает управление в цехе")
	_key(KEY_J)
	check(ui.page=="casebook" and run.d.chapter.pinned,"закреплённое дело по J")
	_key(KEY_J)
	check(ui.page=="","повторное J закрывает дело")
	_key(KEY_J)
	await action("case_pin")
	check(not run.d.chapter.pinned,"цель снята через кнопку дела")
	if ui.page!="":_key(KEY_J)
	_key(KEY_J)
	check(ui.page=="orders","наряды без закреплённого дела")
	_key(KEY_J)
	check(ui.page=="","наряды закрыты")
	_key(KEY_TAB)
	check(ui.page=="pack","рюкзак")
	_key(KEY_M)
	check(ui.page=="map","переход на карту")
	_key(KEY_B)
	check(ui.page=="tools","переход из карты")
	_key(KEY_ESCAPE)
	check(ui.page=="","Escape по-прежнему закрывает раздел")
	_key(KEY_ESCAPE)
	check(ui.page=="pause","пауза")
	_key(KEY_B)
	check(ui.page=="pause","в паузе не попадаем в магазин")
	_key(KEY_ESCAPE)
	await configure_store(KEY_I)
	check(scene.prefs.keys.store==KEY_I,"смена B на I")
	_key(KEY_B)
	check(ui.page=="","старое назначение снято")
	await verify_group(KEY_I)
	check(scene.save_game() and scene.begin(true),"загрузка партии")
	scene.prefs.defaults()
	scene.prefs.load_options()
	check(scene.prefs.keys.store==KEY_I,"загрузка привязок")
	await verify_group(KEY_I)
	await configure_store(KEY_V)
	check(scene.prefs.keys.store==KEY_V and scene.prefs.keys.tech==KEY_I,"обмен с транспортом")
	_key(KEY_I)
	check(ui.page=="vehicles","быстрый вызов техники после обмена")
	_key(KEY_V)
	check(ui.page=="","новая клавиша депо закрывает технику")
	await configure_store(-MOUSE_BUTTON_XBUTTON1)
	_click_side()
	await action("tab","upgrades")
	_click_side()
	check(ui.page=="","боковая кнопка закрывает улучшения")
	scene.prefs.defaults()
	var miner=scene.player.miner
	_mouse(Vector2.ZERO,1)
	_mouse(Vector2.ZERO,2)
	check(miner.windup>0 and miner.queued==1,"есть замах и следующий замах")
	Input.action_press("primary")
	_key(KEY_B)
	await action("tab","vehicles")
	check(miner.windup<0 and miner.queued==-1,"очередь ударов снята")
	_key(KEY_B)
	check(ui.page=="" and scene.player.wait_release,"ждём отпускания удерживаемой кнопки")
	await frames(12)
	check(miner.windup<0 and miner.queued==-1,"нет лишнего удара")
	Input.action_release("primary")
	_mouse(Vector2.ZERO,1,false)
	_mouse(Vector2.ZERO,2,false)
	await frames(2)
	_mouse(Vector2.ZERO,1)
	_mouse(Vector2.ZERO,1,false)
	check(miner.windup>0,"новый удар проходит")
	var origin:Vector3=scene.player.position
	Input.action_press("east")
	await frames(15)
	Input.action_release("east")
	check(scene.player.position.distance_to(origin)>.03,"персонаж идёт после закрытия")
	await finish()

func _click_side():
	_mouse(Vector2.ZERO,MOUSE_BUTTON_XBUTTON1)
	_mouse(Vector2.ZERO,MOUSE_BUTTON_XBUTTON1,false)

func verify_group(code:int):
	for tab in ["tools","upgrades","vehicles"]:
		var t:float=run.d.elapsed
		var point:Vector3=scene.player.position
		_key(code)
		check(ui.page=="tools","открытие раздела")
		if tab!="tools":await action("tab",tab)
		else:await frames(6)
		var e:=InputEventKey.new()
		e.pressed=true
		e.echo=true
		e.physical_keycode=code as Key
		e.keycode=code as Key
		scene._input(e)
		check(ui.page==tab,"длинное нажатие без повтора")
		check(run.d.elapsed==t and point==scene.player.position,"мир на паузе")
		_key(code)
		check(ui.page=="","возврат в мир из "+tab)
		if ui.page!="":_key(KEY_ESCAPE)
		await frames(4)
		check(run.d.elapsed>t and scene.player.camera.current,"возврат камеры и времени")

func configure_store(code:int):
	_key(KEY_B if scene.prefs.keys.store==KEY_B else KEY_TAB)
	await action("tab","settings")
	await action("cfg_tab",1)
	await action("bind","store")
	_key(KEY_ESCAPE)
	check(ui.page=="settings" and ui.capture=="","отмена захвата не закрывает настройки")
	await action("bind","store")
	if code<0:_click_side()
	else:_key(code)
	check(ui.page=="settings" and ui.capture=="","захват не срабатывает на мир")
	_key(KEY_ESCAPE)
	check(ui.page=="","выход из настроек")

func finish():
	print("Горячие клавиши  ",good," проверок, ",bad," ошибок, ",clicks," нажатий мыши")
	scene.queue_free()
	await frames(4)
	quit(0 if bad==0 else 1)
