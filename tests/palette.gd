extends "res://tests/ui_game.gd"
## Для сверки с палитрой заранее задан кошелёк и один неполный рюкзак.
## Кнопки нажимаются в окне. Цифры не участвуют в проверках экономики.
func go()->void:
	root.unfocusable=true
	seed(70219)
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	run.save_path="user://palette_%d.sav"%root.size.y
	folder="res://.cache/palette_%d/"%root.size.y
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene.prefs.defaults()
	await snap("title",52)
	scene.begin(false)
	await frames(24)
	ui.notes.clear()
	await snap("first")
	_key(KEY_B)
	await action("tab","upgrades")
	await snap("locked")
	check(_has("equip",1).is_empty(),"неактивная покупка при нуле")
	_key(KEY_B)
	check(ui.page=="","выход B в мир")
	run.d.money=371.
	run.d.crystals=3
	run.d.bag[0]=23.8
	run.d.hits=1
	await snap("signal")
	var here:Vector3=scene.player.position
	var time:float=run.d.elapsed
	_key(KEY_B)
	await snap("shop")
	await action("tab","upgrades")
	await snap("upgrades")
	check(not _has("equip",1).is_empty(),"доступно при 371")
	await action("tab","vehicles")
	await snap("vehicle")
	_key(KEY_B)
	check(ui.page=="" and here==scene.player.position and run.d.elapsed==time,"B из транспорта и пауза")
	await snap("back")
	_key(KEY_B)
	await action("tab","upgrades")
	await action("equip",1)
	check(run.d.money==91. and run.d.tool==1,"покупка")
	await snap("bought")
	_key(KEY_B)
	await snap("spent")
	for page in ["pack","map","orders","settings","pause"]:
		scene.open_menu(page)
		await snap(page)
		scene.close_menu()
	var previous:=Vector3.ZERO
	for hour in [22.9,10.5]:
		run.d.clock=hour
		scene.route.air.update_sky(hour,run.d.weather)
		scene.player.warp(Vector3(7.84,.06,-1.),.38,-.2)
		await frames(36)
		var time_of_day:="night" if hour>18. else "day"
		await snap("walk_"+time_of_day)
		if previous!=Vector3.ZERO:check(scene.player.position.distance_to(previous)<.001,"один ракурс днём и ночью")
		previous=scene.player.position
		_key(KEY_B)
		await action("tab","upgrades")
		await snap("tree_"+time_of_day)
		_key(KEY_B)
		await snap("return_"+time_of_day)
		check(ui.page=="" and not root.disable_3d,"мир после депо")
	print("Палитра ",root.size," · ",good," проверок, ",bad," ошибок, ",clicks," кликов, ",screenshot_count," кадров")
	if bad:quit(2)
	else:scene._exit_clean()
