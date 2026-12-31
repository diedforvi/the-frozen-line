extends "res://tests/station_trip.gd"
## Дополнение к походу station_trip. В этом стенде состояния сети, известный
## путь и варианты втулки заданы намеренно. Записи, кнопки и загрузка настоящие.

func go()->void:
	graphical=DisplayServer.get_name()!="headless"
	profile="relay_notes_"+(str(root.size.y) if graphical else "logic")
	folder="res://.cache/"+profile+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.prefs.save_path="user://"+profile+".cfg"
	scene.run.save_path="user://"+profile+".sav"
	scene.begin(false)
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	_matrix()
	if failed=="":await _journal()
	_release()
	print("Реле ",tests," проверок, ",saved_count," загрузок, ",menu_clicks," действий, ",failed)
	if failed!="":quit(2)
	else:scene._exit_clean()

func _matrix()->void:
	for stamp in 3:
		for phrase in 6:
			for engraving in [1,2]:
				var copy:=S.new()
				var c:=Course.new(copy)
				var s:=c.state
				s.seal=stamp
				s.phrase=phrase
				s.winding=engraving
				c.open("tower")
				c.reply("leave")
				var seal:String=s.sources.plate
				var wrong:=(stamp+2)%3
				expect(not c.compare(wrong) and s.crossed.has(wrong),"отметка ошибки")
				expect(c.compare(stamp) and s.sources.plate==seal,"повтор без смены клейма")
				for object in (["log","bench"] if phrase%2==0 else ["bench","log"]):
					c.open(object)
					c.reply("leave")
				s.part=true
				s.grid=true
				c.open("bench")
				expect(c.reply("fit"),"обмотка")
				c.open("key")
				expect(c.reply("call"),"вызов")
				var original:Dictionary=s.sources.duplicate(true)
				var raw:String=c.message()
				var reply_bits:=raw
				var n:=0 if s.sources.sleeve.contains("одна глубокая риска") else 2
				reply_bits=raw.left(n)+("0" if raw[n]=="1" else "1")+raw.substr(n+1)
				expect(c.assistance(2)==0 and c.destination(2)=="" and s.sources.rule==Course.ENTRY,"документ без указателя")
				expect(not str(c.notes(2)).contains(c.spells(reply_bits)),"нет ответа в оригиналах")
				expect(not c.status(2).contains(c.spells(reply_bits)),"нет ответа в цели")
				for pulse in raw:expect(c.reply("pulse"+pulse),"ввод прямого повтора")
				expect(c.reply("confirm_key") and not s.verified and s.input==raw,"ошибка не решает задачу")
				expect(c.reply("clear_key"),"начать другую попытку")
				for pulse in reply_bits:expect(c.reply("pulse"+pulse),"свой ответ")
				expect(c.reply("confirm_key") and c.reply("signal"),"проба без подсказок")
				expect(not c.reply("signal") and copy.d.crystals==2 and s.sources==original,"оригиналы и награда")
			var old:=S.new()
			var first:=Course.new(old)
			var snapshot:=first.state
			snapshot.phrase=phrase
			snapshot.seal=stamp
			snapshot.grid=true
			snapshot.coil=true
			snapshot.part=true
			snapshot.heard=true
			snapshot.input=first.message().left(1)
			for key in ["winding","sources","help_for"]:snapshot.erase(key)
			var restored:=Course.new(old)
			restored.open("key")
			expect(restored.state.winding==0 and restored.state.input==first.message().left(1),"вызов из прежней сборки")
			for pulse in first.message().substr(1):expect(restored.reply("pulse"+pulse),"продолжение начатой пробы")
			expect(restored.reply("confirm_key") and restored.reply("signal") and old.d.crystals==2,"по старой инструкции")
	var main:=Course.new(S.new())
	for job in 5:
		var seen:=[]
		for level in 3:
			main.suggest(job)
			var message:=main.suggest_text(job)
			expect(not message.is_empty() and message not in seen,"у каждого шага отдельная подсказка")
			seen.append(message)
			expect((main.destination(job)!="")==(level==2),"маркер только по запросу")
	main.open("tower")
	expect(main.assistance(1)==0 and main.destination(1)=="","путь до башни не выдаёт следующий шаг")
	main.reply("leave")

func _journal()->void:
	var c=_local()
	c.open("log")
	expect(c.reply("read_rule") and c.card.body==Course.ENTRY,"карандашная пометка дословно")
	c.reply("leave")
	c.open("bench")
	expect(c.card.body.contains(c.state.sources.sleeve),"состояние втулки записано дословно")
	c.reply("leave")
	expect(not c.state.accepted.has(2) and c.notes(2).size()>=2,"улики до разговора")
	var original:Dictionary=c.state.sources.duplicate(true)
	session.d.best=45
	scene.travel(45)
	await _advance(50)
	expect(_district()==null,"участок вне дистанции")
	await checkpoint("remote")
	c=_local()
	expect(c.state.sources==original and not c.state.accepted.has(2),"блокнот уехал с игроком")
	_press("worklog")
	await _advance(8)
	await click("tab","station_book")
	expect(scene.ui.page=="station_book","те же записи в журнале")
	await click("station_entry",2)
	await mark("far_journal")
	_press("worklog")
	expect(scene.ui.page=="","повторное нажатие закрывает журнал")
	scene.travel(0)
	await _advance(45)
	expect(_district()!=null and c.state.sources==original,"возвращение на станцию")
	c.state.grid=true
	c.state.part=true
	c.open("bench")
	expect(c.reply("fit"),"монтаж")
	c.open("key")
	expect(c.reply("call"),"лента")
	c.reply("leave")
	var answer:String=c.spells(c.answer())
	var docs:Dictionary=c.state.sources.duplicate(true)
	_press("map")
	await _advance(8)
	await click("station_tab",1)
	await click("station_entry",2)
	var elapsed:float=session.d.elapsed
	for n in 4:
		if n>0:await click("station_help",null)
		expect(c.assistance(2)==n and (c.destination(2)=="key")== (n==3),"ступень помощи "+str(n))
		expect(c.suggest_text(2).contains(answer)==(n==3),"ответ только в последней подсказке")
		await mark("step"+str(n))
	expect(session.d.elapsed==elapsed,"пауза во время чтения")
	_press("map")
	await checkpoint("advice")
	c=_local()
	expect(c.assistance(2)==3 and c.suggest_text(2).contains(answer) and c.state.sources==docs,"подсказка отдельно от исходного документа")
	c.suggest(2)
	expect(c.destination(2)=="" and c.assistance(2)==0 and c.state.sources==docs,"скрытие подсказки не стирает документы")
	c.open("key")
	c.reply("call")
	var input:String=c.answer()
	for pulse in input:expect(c.reply("pulse"+pulse),"ключ после загрузки")
	expect(c.reply("confirm_key") and c.reply("signal"),"тест")
	await checkpoint("earned")
	c=_local()
	c.open("key")
	expect(c.fixed() and c.state.sources==docs and not c.reply("signal") and session.d.crystals==2,"без повторной награды")
