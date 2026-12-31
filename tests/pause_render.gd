extends "res://tests/ui_game.gd"
## Один и тот же кадр с миром под планшетом и с его отсечением.
## Тестируем переключение, сохранность камеры и геометрии витрины.
var results:=[]
var count:=150

func go()->void:
	root.unfocusable=true
	Engine.max_fps=60
	var suffix:=str(root.size.y)
	folder="res://.cache/paused_"+suffix+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	run.save_path="user://workbook_"+suffix+".sav"
	scene.prefs.opts.quality=1
	scene.prefs.opts.snow=true
	scene.prefs.opts.scale=.92
	scene.prefs.opts.vsync=false
	scene.configure()
	Engine.max_fps=60
	check(not root.disable_3d,"в меню есть поезд")
	await frames(24)
	scene.open_menu("help")
	await frames(3)
	check(root.disable_3d,"полная справка поверх меню")
	scene.close_menu()
	check(not root.disable_3d,"возврат к поезду")
	check(scene.begin(false),"новая партия")
	await frames(40)
	check(scene.save_game(),"сохраняем у двери")
	scene.open_menu("pause")
	await frames(4)
	check(not root.disable_3d,"короткая пауза сохраняет фон")
	scene.close_menu()
	await frames(15)
	var point:Vector3=scene.player.position
	var ray:Vector3=scene.player.camera.global_basis.z
	await sample("game",false)
	_key(KEY_B)
	check(ui.page=="tools" and root.disable_3d,"депо закрывает весь мир")
	var data:Dictionary=run.d.duplicate(true)
	for tab in ["tools","upgrades","vehicles","network","map","pack","help","settings"]:
		if tab!="tools":scene.open_menu(tab)
		check(root.disable_3d,"отрисовка мира остановлена · "+tab)
		if tab in ["tools","vehicles","upgrades"]:
			for before in [true,false]:
				root.disable_3d=not before
				await sample(tab,before)
			if tab!="upgrades":
				var start:Basis=ui.preview.stand.basis
				ui.preview.rotate_view(Vector2(50.,-17.))
				await frames(2)
				check(not ui.preview.stand.basis.is_equal_approx(start),"вращение витрины · "+tab)
				await snap(tab+"_turn")
		elif tab=="map":await sample(tab,false)
		else:await frames(3)
		check(run.d==data,"идёт только осмотр · "+tab)
	scene.close_menu()
	await frames(9)
	check(not root.disable_3d and scene.player.camera.current,"выход из меню")
	check(scene.player.position.distance_to(point)<.022 and scene.player.camera.global_basis.z.distance_to(ray)<.01,"позиция и взгляд")
	await snap("returned")
	for k in [KEY_B,KEY_TAB,KEY_M,KEY_G,KEY_V,KEY_J]:
		_key(k)
		await frames(3)
		check(root.disable_3d,"горячая клавиша "+str(k))
		_key(k)
		await frames(3)
		check(not root.disable_3d and ui.page=="","повторное нажатие "+str(k))
	scene.prefs.save_path="user://workbook_"+suffix+".cfg"
	scene.open_menu("settings")
	for cap in [90,120,60]:
		await action("limit",cap)
		check(Engine.max_fps==cap and scene.prefs.opts.limit==cap,"ограничение "+str(cap))
	scene.prefs.save_options()
	var prefs=load("res://core/settings.gd").new()
	prefs.save_path=scene.prefs.save_path
	prefs.load_options()
	check(prefs.opts.limit==60,"выбор сохранён")
	var legacy:=ConfigFile.new()
	legacy.load(prefs.save_path)
	legacy.erase_section_key("game","limit")
	legacy.save(prefs.save_path)
	prefs.load_options()
	check(prefs.opts.limit==120,"предел прежней версии")
	await snap("settings")
	scene.open_menu("map")
	check(scene.begin(true),"загрузка с открытым планшетом")
	await frames(5)
	check(not root.disable_3d and scene.player.camera.current,"территория вернулась")
	await snap("loaded")
	var log_file:=FileAccess.open(folder+"results.json",FileAccess.WRITE)
	log_file.store_string(JSON.stringify({"rows":results,"checks":good+bad,"errors":bad,"n":count},"\t"))
	log_file.close()
	print("Планшет · ",good+bad," проверок, ошибок ",bad)
	quit(2 if bad else 0)

func sample(tag:String,with_view:bool)->void:
	var name_str:=tag+("_world" if with_view else "")
	await frames(21)
	await snap(name_str)
	await frames(6)
	var stamp:=Time.get_ticks_usec()
	var samples:=[]
	var calls:=[]
	var triangles:=[]
	for n in count:
		await process_frame
		var now:=Time.get_ticks_usec()
		samples.append((now-stamp)*.001)
		calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		triangles.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		stamp=now
	triangles.sort()
	samples.sort()
	calls.sort()
	var half:=floori(count*.5)
	var row:={"name":name_str,"triangles":triangles[half],"draws":calls[half],"p50":samples[half],"p95":samples[floori(count*.95)],"p99":samples[floori(count*.99)],"max":samples.back()}
	print(row)
	results.append(row)
	if tag=="game" or with_view:check(row.triangles>250000,"полный кадр · "+name_str)
	else:
		check(row.triangles<180000,"мир скрыт · "+name_str)
		if tag in ["tools","vehicles"]:check(row.triangles>1000 and ui.preview.model!=null,"модель на месте · "+tag)

