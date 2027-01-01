extends "res://tests/halts_run.gd"
## Бумажный журнал Веры, запись эфира, блокнот и вопрос при возвращении.
## В первом запуске остаются два независимых сохранения. Параметр
## -- resume читает их без подготовки в новом процессе с тем же размером окна.
const Course=preload("res://station/course.gd")
const Buttons=preload("res://tests/line_input.gd")
var cues:=[]

func _go()->void:
	resume=args.has("resume")
	var label:="%dx%d"%[root.size.x,root.size.y] if render else "logic"
	profile="user://halt_ledger/"+label+"/"
	folder="res://.cache/ledger/"+label+("/resume/" if resume else "/first/")
	for path in [profile,folder]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	run.sound.connect(func(cue:String):cues.append(cue))
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.prefs.opts.caption_scale=1.35
	game.configure()
	run.save_path=profile+"first.sav"
	_topics()
	if not resume and expect(game.begin(false),"Начало новой партии"):
		await step(6)
		_bind()
		await _visit("first",false,false)
		if not failures:await _connect()
	if not failures:
		await _restore("pending",false)
		if not failures and not resume:
			game.dispatch.open("gates")
			var error:=await Buttons.gates(self,game)
			expect(error.is_empty(),error)
			expect(run.d.chapter.line.doors and run.d.chapter.line.done==0,"Ранний ответ")
			await _visit("answer",true,true)
			run.save_path=profile+"ink.sav"
			expect(game.save_game(),"Запись после ответа")
	if not failures:await _restore("ink",true)
	if not failures and render:
		# Только для снимка. Штамп не должен перекрывать новую строку.
		game.route.local.state.signed=true
		await _at("log")
		await shot("stamp")
		await answer("leave")
	if failures:await shot("failure")
	print("HALT_LEDGER mode=",label," resume=",resume," checks=",checks," failures=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _topics()->void:
	# Остальные порядки прохождения задаём отдельно от игровой проверки.
	var trial:=S.new()
	var local:=Course.new(trial)
	var line:Dictionary=trial.d.chapter.line
	trial.d.halts[0]={"done":true}
	local.open("vera")
	expect(_option(local,"return_question").contains("Лида"),"Местное дело не открывает вопрос про графу")
	trial.d.halts.erase(0)
	for phase in range(8):
		for result in 3:
			line.done=phase
			line.call_done=result>=1
			line.doors=result==2
			trial.d.restored[0]=phase%2==0
			local.state.signed=phase%2==0
			local.open("vera")
			var question:=_option(local,"return_question")
			var known:=phase>0 or result>0
			expect(question.is_empty()!=known,"Состояние вопроса %d / %d"%[phase,result])
			expect(question.contains("графу")==line.doors,"Вопрос о графе только после ответа")
			if known and not line.doors:
				expect(question.contains("звук" if phase>=6 else "Соня"),"Доступная тема до ответа")
			expect(local.reply("return_question")==known,"Доступность вопроса")
			if known:
				expect(local.card.body.contains("Слышу")==line.doors,"Реплика по факту")
				expect(not local.reply("return_question") and local.reply("again"),"Защита повторного нажатия")
			expect(local.reply("air") and local.reply("listen"),"Архив из разговора")
			_archive(local)
			local.open("log")
			expect(local.card.body.contains("Слышу")==line.doors,"Состояние листа")
			expect(str(local.notes(2)).contains("Слышу")==line.doors,"Запись в блокноте")
			expect(not str(local.notes(3)).contains("пустыми"),"Штамп не зависит от ответа")
			if _option(local,"read_rule")!="":
				expect(local.reply("read_rule") and local.reply("from_rule"),"Возврат с полей")
				expect(local.card.body.contains("Слышу")==line.doors,"Состояние после возврата")
			expect(local.reply("listen"),"Вызов со страницы")
			_archive(local)
	line.offline=true
	for mode in ["gates","rescued","last"]:
		line.screen=mode
		local.open("vera")
		expect(not local.reply("return_question"),"Нет местной реплики во время сцены "+mode)

func _option(local,code:String)->String:
	for row in local.card.get("rows",[]):
		if row[1]==code:return row[0]
	return ""

func _archive(local)->void:
	expect(local.card.get("air_archive",false) and local.card.extra=="log","Отдельная архивная страница")
	expect(local.card.body.contains("ни голоса") and not str(local.card).contains("Слышу"),"В старой записи тишина")

func _connect()->void:
	# Только доступ к механизму подготовлен. Разговор и ключ — через меню игры.
	var line:Dictionary=run.d.chapter.line
	line.pieces[249]=true
	game.dispatch.check_gates()
	game.menu_command("line_rescue")
	var error:=await Buttons.solve(self,game)
	if not expect(error.is_empty(),error):return
	expect(line.call_done and not line.doors,"Две линии ещё не равны ответу на посту")
	Buttons.press(game,"interact")
	await step(5)
	Buttons.press(game,"interact",false)
	expect(not line.doors,"Короткое нажатие не меняет журнал")
	game.menu_command("line_close")
	await step(2)
	run.save_path=profile+"pending.sav"
	expect(game.save_game(),"Запись перед ответом")

func _restore(key:String,answered:bool)->void:
	run.save_path=profile+key+".sav"
	if not expect(game.begin(true) and not run.from_backup,"Чтение "+key):return
	await step(5)
	_bind()
	expect(run.d.chapter.line.call_done and run.d.chapter.line.doors==answered,"Хронология после загрузки "+key)
	await _visit(key,true,answered)

func _at(id:String)->void:
	if failures:return
	var p:Vector3={"log":Vector3(14.206,.01,-.374),"radio":Vector3(14.029,.01,1.192),"vera":Vector3(10.131,.01,7.534)}[id]
	var aim:Vector3=game.route.land.station.residents.vera.person.global_position+Vector3.UP*1.438 if id=="vera" else Course.NODES[id]
	var dir:Vector3=(aim-p-Vector3.UP*1.619).normalized()
	player.warp(p,atan2(-dir.x,-dir.z),asin(dir.y))
	await step(5)
	if not expect(player.cross.has("collider") and player.cross.collider.get_meta("point","")==id,"Луч к "+id):return
	press("interact")
	await process_frame
	expect(game.ui.page=="dialogue" and game.route.local.object==id,"Открыта карточка "+id)

func _visit(tag:String,met:bool,answered:bool)->void:
	if failures:return
	var local=game.route.local
	var line:Dictionary=run.d.chapter.line
	var before:=[line.done,line.doors,line.call_done,run.d.earned,run.d.crystals,local.state.calls]
	await _at("log")
	if failures:return
	expect(local.card.body.contains("Слышу")==answered and not local.card.has("air_archive"),"Живой журнал "+tag)
	expect(_option(local,"listen").contains("старый")==answered,"Подпись старого вызова")
	expect(str(local.notes(2)).contains("Слышу")==answered,"Блокнот "+tag)
	await shot(tag+"_log")
	cues.clear()
	await answer("listen")
	_archive(local)
	expect(cues.count("radio")==1,"Один сигнал приёмника")
	await shot(tag+"_archive")
	await answer("leave")
	await _at("radio")
	if failures:return
	expect(_option(local,"listen").contains("старую")==answered,"Приёмник показывает источник")
	await answer("listen")
	_archive(local)
	await answer("leave")
	await _at("vera")
	if failures:return
	expect(_option(local,"return_question").is_empty()!=met,"Условие новой темы "+tag)
	await shot(tag+"_vera")
	if met:
		await answer("return_question")
		expect(local.card.body.contains("Слышу")==answered,"Ответ Веры "+tag)
		await shot(tag+"_question")
		await answer("again")
	await answer("air")
	expect(not str(local.card).contains("Соня"),"Нет преждевременного знакомства")
	await answer("listen")
	_archive(local)
	await answer("leave")
	expect(before==[line.done,line.doors,line.call_done,run.d.earned,run.d.crystals,local.state.calls],"Без повторных событий и наград")
