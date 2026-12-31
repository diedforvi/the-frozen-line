extends "res://tests/cab_reading.gd"
## Сводка и дорожная справка после экспедиции. Для work нужны
## выбор после термопики и tests/working_route.gd -- work mixedStem.
func go()->void:
	var args:=OS.get_cmdline_user_args()
	var old:="old" in args
	graphical=DisplayServer.get_name()!="headless"
	stem=("old" if old else "actual")+"_"+str(root.size.x)
	folder="res://.cache/cab/book_"+stem+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	session=scene.run
	session.save_path="user://crossing_499.sav" if old else "user://choice_work.sav"
	started=Time.get_ticks_msec()
	if not scene.begin(true):
		printerr("Требуется исходная точка ",session.save_path)
		quit(2)
		return
	session.save_path="user://line_page_"+stem+".sav"
	player=scene.player
	smelter=session.d.stations[0]
	await _wait_ticks(26)
	var fin:Dictionary=session.finishers()
	if old:
		if session.d.cleared!=499 or fin.past!=499:_fail("Переписана чужая статистика")
	else:
		if not session.d.won or fin.line<1 or fin.machine<1 or session.d.comb_kg<=0. or session.d.rail_kg<=0.:_fail("Нет результатов поздней линии")
	var total:=0
	for k in fin:total+=fin[k]
	if total!=session.d.cleared:_fail("Способы и число вагонов расходятся")
	if graphical:
		scene.open_menu("stats")
		var before:Dictionary=session.d.duplicate(true)
		await _wait_ticks(16)
		await _snap("01_сводка")
		scene.open_menu("help")
		await _wait_ticks(12)
		var mouse:=InputEventMouseButton.new()
		mouse.button_index=MOUSE_BUTTON_LEFT
		for row in scene.ui.buttons:
			if row[1]=="help_page" and row[2]==0 and row[0].position.x<scene.ui.lx+220.:
				_fail("Вкладка закрывает заголовок")
			if row[1]=="help_page" and row[2]==7:
				mouse.position=row[0].get_center()
				mouse.pressed=true
				scene._input(mouse)
				mouse.pressed=false
				scene._input(mouse)
				break
		await _wait_ticks(14)
		if scene.ui.help_index!=7:_fail("Не открыть восьмой раздел справки")
		await _snap("02_линия")
		scene.open_menu("map")
		for car in [76,175,320,487]:
			scene.ui._action("map_aim",car)
			await _wait_ticks(10)
			await _snap("03_карта_"+str(car+1))
		if before!=session.d:_fail("Сведения изменили ход игры")
		scene.close_menu()
		if not old:
			await _aim(player.camera.global_position+L.IGNITION-Vector3(.0,1.8,-5.7))
			await _wait_ticks(16)
			await _snap("04_свободная")
	_inventory()
	await _check_save()
	if fin!=session.finishers():_fail("Изменилась сводка")
	print("Путевой лист ",stem," ",fin," ",failed," проверок ",verifications," отклонение ",balance_err)
	quit(2 if failed!="" else 0)

