extends "res://tests/chapter_play.gd"
## Первые удары после заставки. Не подменяем позицию, коллизию или выемку.
## При сохранении в момент передачи сравниваем и костюм, и лист.
var worst:=.0
var when:=.0
var stage
var shots:=0

func _capture(id:String):
	if graphical:
		await _snap(id)
		shots+=1

func go()->void:
	Engine.max_fps=0
	graphical=DisplayServer.get_name()!="headless"
	profile="pass_paper_"+("restore" if "restore" in args else "continuous")+str(root.size.y)
	folder="res://.cache/episode/views/"+profile+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.run.save_path="user://"+profile+".sav"
	scene.prefs.defaults()
	scene.menu_command("restart")
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	scene.menu_command("skip")
	await _advance(25)
	await _capture("wait")
	var first:=false
	var reloaded:=false
	for i in 200:
		if failed!="":break
		if i in [1,54] or i==77 and not session.d.chapter.ribbon:_press("primary")
		await _advance()
		var shift=scene.route.land.station.residents.vera
		stage=shift.pickup
		if not stage:break
		var timer:float=shift.who.timer
		if stage.miss>worst:
			worst=stage.miss
			when=timer
		if timer>=.0 and not first:
			first=true
			print("Ручка видна после ",session.d.hits," попаданий, ",session.d.elapsed)
		if timer>.4 and timer<1.82:
			check(stage.slip.origin.distance_to(stage.piece.to_global(stage.EDGE))<.001,"бумага в руке")
			check(stage.open<.01,"бумага прижата пальцем")
		if timer>.0 and roundi(timer*60.) in [3,9,15,20,24,32,49,65,88,102,114]:
			await _capture("t%03d"%[timer*100.])
		if timer>.54 and "restore" in args and not reloaded:
			reloaded=true
			var before:Dictionary=session.d.chapter.duplicate(true)
			var place:Transform3D=stage.piece.global_transform
			var sheet:Transform3D=stage.slip
			var after:Dictionary=shift.who.duplicate(true)
			check(scene.save_game() and scene.begin(true),"загрузка в руке")
			session=scene.run
			player=scene.player
			smelter=session.d.stations[0]
			shift=scene.route.land.station.residents.vera
			stage=shift.pickup
			check(session.d.chapter==before and stage!=null,"после загрузки бумага")
			if not stage:break
			print("Возврат к бумаге ",after.timer," → ",shift.who.timer)
			check(stage.piece.global_transform.origin.distance_to(place.origin)<.005 and stage.slip.origin.distance_to(sheet.origin)<.005,"кисть и лента после загрузки")
			accounting()
	print("Максимум у манжеты ",worst*1000," мм   t ",when)
	check(first and session.d.chapter.ribbon and not session.d.chapter.panel,"лента добыта")
	await _advance(90)
	await _capture("after")
	await _advance(60*32)
	var lady=scene.route.land.station.residents.vera
	print("У поста ",lady.who.pos,"   ",lady.who.job)
	check(not lady.pickup and lady.person.contact.collision_layer!=0 and lady.who.pos.x>10.9,"после подхвата вернулась на пост")
	check(worst<.006,"запястье совпадает с краем перчатки")
	accounting()
	print(profile,"  ",checks," проверок, снимков ",shots,"   ",failed)
	scene.queue_free()
	await process_frame
	await process_frame
	quit(0 if failed.is_empty() else 2)
