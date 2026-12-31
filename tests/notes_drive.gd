extends "res://tests/dockets.gd"
## Три обычные сдачи, новый инструмент и проезд мимо вагонов.
## В графическом прогоне загружаются сохранения из логического прогона.
var names:=["before","after","fast"]
var report:=[]

func go()->void:
	graphical=DisplayServer.get_name()!="headless"
	folder="res://.cache/advisor/"+str(root.size.x)+"/" if graphical else "res://.cache/advisor/logic/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	session=scene.run
	ui=scene.ui
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	goal=9
	if not graphical:await _drive()
	if failed=="":await _inspect()
	_release()
	print("Проверено ",checks," ",failed," ",report)
	FileAccess.open(folder+"review.json",FileAccess.WRITE).store_string(JSON.stringify({"routes":report,"checks":checks,"error":failed},"\t"))
	if failed!="":printerr("НЕВЕРНО ",failed)
	quit(2 if failed!="" else 0)

func _advance(n:int=1)->void:
	for tick in n:
		if failed!="":return
		frames+=1
		await physics_frame

func _drive()->void:
	session.save_path="user://notes_before.sav"
	scene.begin(false)
	player=scene.player
	smelter=session.d.stations[0]
	await _advance(20)
	_press("store")
	ui._action("tab","upgrades")
	expect(ui.recommendation.is_empty(),"до первой работы нет выдуманных рейсов")
	_press("store")
	expect(ui.page=="","депо закрыто с вкладки")
	for j in range(10):
		await _manual()
		if failed!="":return
		await _sales(280)
		if failed!="":return
		if j==2:expect(scene.save_game(),"срез до скребка")
		if session.d.money>=280.:break
	scene.open_menu("tools")
	expect(session.equip(1),"скребок")
	scene.close_menu()
	session.save_path="user://notes_after.sav"
	expect(scene.save_game(),"срез после скребка")
	session.save_path="user://crossing_138.sav"
	expect(scene.begin(true),"загружается рейс из версии 1.2.2")
	session.save_path="user://notes_fast.sav"
	player=scene.player
	smelter=session.d.stations[0]
	await _advance(24)
	Input.action_press("north")
	Input.action_press("primary")
	await _advance(490)
	Input.action_release("primary")
	Input.action_release("north")
	await _advance(104)
	expect(scene.save_game(),"срез из кабины")

func _inspect()->void:
	for label in names:
		if failed!="":return
		session.save_path="user://notes_"+label+".sav"
		if not scene.begin(true):printerr("Сначала запустите tests/notes_drive.gd без графики");quit(2);return
		player=scene.player
		smelter=session.d.stations[0]
		title=label
		await _advance(10)
		var prev:=session.d.duplicate(true) as Dictionary
		_press("store")
		await tap("tab","upgrades")
		await _shot(label+"_ветка")
		expect(ui.page=="upgrades" and not ui.recommendation.is_empty(),"появился разбор рейсов")
		if failed!="":return
		expect(ui.recommendation.key==("skip" if label=="fast" else "full"),"вид совета")
		await tap("review_trips")
		await _shot(label+"_советы")
		if failed!="":return
		expect(ui.report_open and ui.picks.size()>0,"предложения")
		var first_key:String=ui.picks[0][0]
		expect(first_key=={"before":"scraper","after":"bag","fast":"pilot"}[label],"доступный следующий шаг "+first_key)
		report.append({"name":label,"jobs":ui.picks.duplicate(true),"evidence":ui.recommendation.fact,"caption":ui.recommendation.heading,"time":prev.elapsed})
		await tap("tech_node",first_key)
		expect(not ui.report_open and ui.picked==first_key,"переход к ближайшему узлу")
		await tap("branch",ui.INDEX_PAGE)
		await _shot(label+"_схема")
		await tap("review_trips")
		await _advance(25)
		expect(ui.report_open,"из общей схемы")
		expect(prev==session.d,"пауза и отсутствие списания")
		_press("store")
		expect(ui.page=="","клавиша раздела закрывает даже карточку")
		var stub:=session.d.duplicate(true) as Dictionary
		stub.elapsed+=310.
		expect(S.Notes.window(stub).last.is_empty(),"старые наблюдения не возвращаются")
		_inventory()
