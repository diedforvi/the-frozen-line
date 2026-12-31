extends "res://tests/station_trip.gd"
## Первый путь начинается с лопатки. Остальные получают собственную копию
## того же порога перед сдачей. Только clear и legacy меняют поля вручную.
var endings:=0
var root_slot:=""
var skip_count:=0

func go()->void:
	graphical=DisplayServer.get_name()!="headless"
	profile="tutorial_"+(str(root.size.y) if graphical else "logic")
	folder="res://.cache/"+profile+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	root_slot="user://"+profile+"_start.sav"
	scene.run.save_path=root_slot
	scene.prefs.defaults()
	scene.prefs.save_path="user://"+profile+".cfg"
	scene.begin(false)
	scene.run.notice.connect(func(label,tone):
		if label=="Обучение завершено" and tone=="good":endings+=1
		if label=="Обучение пропущено":skip_count+=1)
	_update()
	started=Time.get_ticks_msec()
	await _advance(20)
	goal=2
	if "repeat" not in OS.get_cmdline_user_args():
		await _tour()
		if failed=="":await prepare_cache()
		if failed=="":expect(scene.save_game(),"контрольная точка седьмого шага")
	for mode in ["port","melter","skip","clear","legacy","legacy_port"]:
		if failed!="":break
		await branch(mode)
	_release()
	print("Урок ",tests," проверок, ",saved_count," загрузок, подтверждений ",endings," и ",skip_count,", ",failed)
	if failed!="":
		await _snap("error")
		quit(2)
	else:scene._exit_clean()

func _update()->void:
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]

func prepare_cache()->void:
	if not expect(session.d.cars[0].get("switched",false) and session.d.cars[0].get("loot",false),"шесть этапов доступны после первого рейса"):return
	await _walk(STAND)
	if S.weight(session.d.bag)>.001:
		await _walk(smelter.pos+Vector3(-.10,0.,-2.14))
		if not expect(scene.logistics.port_at(player.position)<0,"сдача вне радиуса лотка"):return
		_press("transfer")
		await _advance(13)
		await _walk(STAND)
	await _walk(Vector3(0.,0.,5.8))
	await _walk(Vector3(.0,.0,-4.52))
	await _use("latch",L.latch(0),"secret","secret")
	await _walk(Vector3(.0,.0,-6.64))
	await _use("bonus",L.bonus(0),"bonus","bonus")
	if not expect(S.weight(session.d.bag)<.0001 and session.d.tutorial=="","вышли на 7/7 с пустым рюкзаком"):return
	await _walk(Vector3(0.,0.,5.79))
	await _walk(STAND)
	await _advance(26)
	await _snap("empty")
	expect(S.Power.intro(session,0)[0]==6,"задание осталось на месте")
	_press("transfer")
	await _advance(20)
	expect(session.d.tutorial=="" and not _local().shipped(),"пустая сдача без зачёта")
	await _aim(Vector3(1.84,1.35,4.23))
	await _advance(12)
	await _hit()
	if not expect(S.weight(session.d.bag)>.001 and scene.logistics.port_at(player.position)==0,"последний скол у входа"):return
	await _aim(Vector3(1.54,1.4,5.86))
	await _advance(64)
	await _snap("loaded")
	expect(session.d.tutorial=="" and S.Power.intro(session,0)[0]==6,"7/7 видно вплоть до реальной сдачи")
	await _walk(Vector3(6.89,0.,5.8))
	expect(session.d.tutorial=="" and S.Power.intro(session,0)[0]==6,"не завершено при отходе")
	await _walk(STAND)
	await _advance(16)

func branch(mode:String)->void:
	var pre:=endings
	session.save_path=root_slot
	if not expect(scene.begin(true),"загрузка до отправки"):return
	_update()
	saved_count+=1
	session.save_path="user://"+profile+"_"+mode+".sav"
	await _advance(23)
	expect(session.d.tutorial=="" and S.Power.intro(session,0)[0]==6,"загрузка на 7/7")
	var label:=mode
	var post:=false
	var evidence:=mode in ["port","melter","skip"]
	var mass:=all_mass()
	var initial:float=session.d.money
	match mode:
		"port":
			scene.prefs.bind("transfer",KEY_U)
			await _advance(18)
			await _snap("before_r")
			var ev:=InputEventKey.new()
			ev.pressed=true
			ev.physical_keycode=KEY_U
			ev.keycode=KEY_U
			scene._input(ev)
			ev.pressed=false
			scene._input(ev)
			await _advance(13)
			post=true
			expect(session.d.cars[0].get("shipped",false) and S.weight(session.d.bag)<.001,"с порога назначенной клавишей")
			scene.prefs.defaults()
		"melter":
			await _walk(smelter.pos+Vector3(-.10,0.,-2.14))
			await _aim(smelter.pos+Vector3.UP)
			expect(scene.logistics.port_at(player.position)==-1 and not scene.logistics.nearest(player.position,[0],5.).is_empty(),"прямая сдача без лотка")
			_press("transfer")
			await _advance(13)
			expect(S.weight(session.d.bag)<.001,"вся партия ушла в печь")
		"skip":
			_press("menu")
			await _advance(10)
			await _snap("pause")
			await click("skip_intro",null)
			expect(scene.ui.page=="" and skip_count==1 and scene.prefs.opts.hints and session.d.objective,"пропуск отдельно от подсказок")
			expect(not session.d.cars[0].get("shipped",false),"без фиктивной отправки")
		"clear":
			# Обработчик 100% на подготовленном рубеже. Полная реальная
			# расчистка проверяется в end_to_end.
			session.progress(0,1.)
			post=true
			expect(not session.d.cars[0].get("shipped",false),"нет выдуманной посылки")
		"legacy","legacy_port":
			session.d.erase("tutorial")
			if mode=="legacy":
				session.d.progress[0]=1.
				label="clear"
			else:
				session.d.cars[0].shipped=true
				label="port"
			expect(scene.save_game() and scene.begin(true),"миграция предыдущего формата")
			_update()
			saved_count+=1
			post=true
			await _advance(20)
			expect(initial==session.d.money,"миграция без выплат")
	if not expect(session.d.tutorial==label,"верная причина завершения "+label):return
	expect(_local().shipped()==post,"штамп Инея сверяется отдельно")
	expect(S.Power.intro(session,0).is_empty() and S.Power.intro(session,1).is_empty(),"обучение выключено на обоих вагонах")
	expect(endings-pre==int(mode in ["port","melter","clear"]),"однократное подтверждение")
	if evidence:
		await _snap("done_"+mode)
		check_mass(mass)
		await _walk(Vector3(5.47,0.,5.811))
		await _walk(Vector3(5.47,0.,-14.14))
		expect(C.index_at(player.position.z)==1 and S.Power.intro(session,1).is_empty(),"пешком в № 002")
	await reload_game()
	if not expect(session.d.tutorial==label and _local().shipped()==post,"причина и статус почты после загрузки"):return
	if evidence:
		await _aim(Vector3(1.78,1.82,-14.2))
		await _advance(15)
		await _snap("two_"+mode)
		await _walk(Vector3(5.47,0.,5.811))
		await _walk(STAND)
		await reload_game()
		expect(C.index_at(player.position.z)==0 and S.Power.intro(session,0).is_empty(),"пешком назад, без повторного урока")
		check_mass(mass)
		_press("transfer")
		await _advance(20)
		expect(session.d.tutorial==label,"повторная сдача не меняет отметку")
	expect(endings-pre==int(mode in ["port","melter","clear"]),"подтверждение не дублируется")
	print("Урок ",mode," → ",session.d.tutorial,"  лоток ",post,"  переход ",evidence,"  сообщений ",endings-pre)

