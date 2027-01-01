extends "res://tests/halts_run.gd"
## Два запуска с отдельным профилем. Позиции у собеседников подобраны
## лучом, разговоры и решения — игровым вводом. Поздние состояния
## основной линии в _orders заданы как контрольные примеры.
const Desk=preload("res://ui/dispatcher.gd")
const Text=preload("res://story/line_text.gd")
const Work=preload("res://core/line_work.gd")
var initial:={}
var later:=0
var local:
	get:return game.route.local

func _go()->void:
	resume="resume" in args
	var tag:="%dx%d"%[root.size.x,root.size.y] if render else "logic"
	profile="user://halt_returns/"+tag+"/"
	folder="res://.cache/halt_returns/"+tag+"/"
	for k in [profile,folder]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(k))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.prefs.opts.caption_scale=1.35
	game.configure()
	run.save_path=profile+"return.sav"
	expect(game.begin(resume) and not run.from_backup,"Своя партия")
	await step(6)
	_bind()
	if not resume:
		await _hello()
	else:
		var old:=FileAccess.open(profile+"before.dat",FileAccess.READ)
		if expect(old!=null,"Первые встречи записаны"):
			initial=old.get_var()
			old.close()
			await _revisit()
			if not failures:await _bus()
			if not failures:await _pit()
			if not failures:await _mountain()
			if not failures:await _orders()
	if failures>0:await shot("failure")
	print("HALT_RETURNS mode=",tag," resume=",resume," contacts=",initial.size()," updated=",later," checks=",checks," errors=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _arrive(n:int)->void:
	if failures:return
	if game.ui.page!="":game.close_menu()
	game.travel(H.SPOTS[n],-1,true)
	await step(6)
	_bind()
	expect(halt and halt.zone==n,"Двор "+str(n))

func _say(id:String)->String:
	if failures:return ""
	await open(id)
	if failures:return ""
	var words:String=local.card.body
	await answer("leave")
	return words

func _hello()->void:
	for n in 8:
		await _arrive(n)
		for id in H.CONTACTS[n]:
			if id in ["vera","timur"]:continue
			if id=="sonya":
				await open(id)
				expect(str(local.card.rows).contains("milk"),"Первая встреча раньше дела")
				await shot("hello")
				await answer("milk")
				await answer("back")
				expect(not str(local.card.rows).contains("milk"),"Повторный вопрос без знакомства по второму кругу")
				await answer("leave")
			else:initial[id]=await _say(id)
			if failures:return
		if n==7:
			await open("arkady")
			expect(not str(local.card.rows).contains("brother"),"До осмотра модели знакомство не выдаёт родства")
			await answer("story")
			await answer("leave")
		expect(not halt.state.done and not halt.state.returned and not halt.state.get("back",false),"Первый подход")
	game.travel(35,-1,true)
	await step(8)
	expect(initial.size()==10 and run.d.earned==.0 and H.completed(run.d)==0,"Десять второстепенных жителей без дел")
	var old:=FileAccess.open(profile+"before.dat",FileAccess.WRITE)
	old.store_var(initial)
	old.close()
	expect(game.save_game(),"Запись в стороне от всех дворов")

func _revisit()->void:
	var bag:Array=run.d.bag.duplicate()
	for n in 8:
		await _arrive(n)
		for id in H.CONTACTS[n]:
			if not initial.has(id):continue
			var words:=await _say(id)
			if failures:return
			if expect(initial[id]!=words,"Новая встреча "+id):later+=1
			if id=="grisha":
				expect(words.contains("говорил") and not words.contains("видал"),"Разговор не подменяет осмотр")
		expect(halt.state.get("back",false) and not halt.state.returned and not halt.state.done and halt.state.help==0,"Возврат без решения и помощи")
	expect(later==10 and bag==run.d.bag and run.d.earned==.0 and H.completed(run.d)==0,"Нет начисления за разговор")
	await _arrive(7)
	await _say("ship")
	await _arrive(3)
	var reply:=await _say("grisha")
	expect(reply.contains("видал"),"Сам осмотрел предмет")
	await _say("models")
	await _arrive(7)
	await open("arkady")
	expect(str(local.card.rows).contains("brother"),"О двух моделях можно поговорить и после раннего прибытия")
	await answer("brother")
	await answer("back")
	expect(not str(local.card.rows).contains("brother"),"Не спрашиваем о родстве повторно")
	await answer("leave")

func _lines(stage:int,page:int,parallel:=false)->Array:
	var q=game.dispatch
	var old:=[q.mode,q.model,q.parallel]
	q.mode="solve"
	q.parallel=parallel
	q.model=Work.new_board(stage,page)
	var lines:=Text.card(q)
	var space:=330. if q.kind() in Work.TRACKS else 428.
	var layout:=Desk.speech_layout(game.ui,lines,space)
	expect(layout.gap>=layout.tag+6. and layout.last<=space+.1,"Размер подписи "+q.kind())
	q.mode=old[0]
	q.model=old[1]
	q.parallel=old[2]
	return lines

func _bus()->void:
	await _arrive(2)
	expect(halt.state.at_window,"Запомнили встречу в окошке")
	expect(not str(_lines(3,0)).contains("Сонька?") and not str(_lines(7,2,true)).contains("Не узнал"),"После личной встречи")
	var first:=_lines(3,2)
	await _say("timetable")
	expect(H.journal(run.d,2).contains("18:19") and not H.journal(run.d,2).contains("На плане"),"Пока прочитано только расписание")
	await _say("map")
	expect(H.journal(run.d,2).contains("18:19") and not H.journal(run.d,2).contains("18:18"),"Нашли факты без ответа")
	await open("bus")
	await answer("turn_bus")
	await answer("send_bus")
	await answer("leave")
	expect(halt.state.done and not halt.state.returned,"Рейс утверждён")
	var reply:=await _say("anton")
	expect(not reply.contains("Все сели"),"До посадки")
	await _middle(2,"bus")
	await _arrive(4)
	await _arrive(2)
	await open("raya")
	expect(halt.state.returned and local.card.kicker.contains("автобусе") and game.ui._stop_member("raya")[1].contains("автобусе"),"Смена окна на место в автобусе")
	await shot("boarding")
	await answer("leave")
	reply=await _say("anton")
	expect(reply.contains("Все сели") and H.nearby(run.d,2)!=H.NEARBY[2],"После посадки")
	expect(first!=_lines(3,2),"Встреча после посадки")
	await _middle(2,"coach")
	expect(first!=_lines(3,2),"Сохранилось после загрузки")

func _pit()->void:
	await _arrive(4)
	await open("feed")
	await answer("flip1")
	await answer("leave")
	expect(halt.state.lights==6 and not halt.state.done,"Частичный свет")
	await _middle(4,"light")
	var lit:=await _say("foreman")
	var board:=await _say("board")
	expect(lit.contains("белая") and board.contains("белая"),"Свет есть у стола")
	await open("feed")
	await answer("dark")
	await answer("leave")
	expect(lit!=await _say("foreman") and board!=await _say("board"),"Свет выключен")
	await open("tins")
	await answer("new")
	await shot("lunch")
	await answer("leave")
	expect(halt.state.lunch and not halt.state.done,"Обед и свет независимы")
	await open("feed")
	await answer("flip1")
	await answer("flip2")
	await answer("leave")
	expect(H.journal(run.d,4).contains("два судка"),"Журнал знает оба результата")

func _mountain()->void:
	await _arrive(6)
	var a:Dictionary=run.d.chapter.line
	a.call_done=true
	expect((await _say("zoya")).contains("Рукавицы"),"Ранняя связь не закрыла местное дело")
	a.call_done=false
	expect(not H.journal(run.d,6).contains("Подача 3"),"До осмотра в блокноте нет надписи")
	await _say("ribbon")
	expect(H.journal(run.d,6).contains("Подача 3") and not H.journal(run.d,6).contains("засечки"),"Видели только ленту")
	await _say("ropes")
	await _middle(6,"clues")
	await open("vents")
	var memo:String=H.journal(run.d,6)
	expect(memo.contains("Подача 3") and memo.contains("две засечки") and memo.contains("подача 0, отток 0"),"Показания и наблюдения вместе")
	expect(local.card.body.contains("две засечки") and halt.state.help==0,"Без явной подсказки")
	await shot("observations")
	await answer("leave")
	await open("vents")
	for op in ["vent0","vent1","vent1","test","leave"]:await answer(op)
	var before:=await _say("linen")
	expect(halt.state.done and not halt.state.returned and before.contains("сушится"),"Первая пара на полке")
	expect(not H.nearby(run.d,6).contains("скрип"),"Карта учитывает починку")
	await _arrive(5)
	await _arrive(6)
	var after:=await _say("linen")
	expect(before!=after and after.contains("сухие"),"После возвращения бельё сухое")
	run.d.chapter.line.call_done=true
	expect((await _say("zoya")).contains("разобрала"),"Полка и разговор после звонка")

func _orders()->void:
	if game.ui.page!="":game.close_menu()
	expect(game.begin(false),"Начало новой партии")
	await _arrive(2)
	expect(str(_lines(3,0)).contains("Сонька?"),"Обычная последовательность")
	var a:Dictionary=run.d.chapter.line
	a.call_done=true
	expect(not str(_lines(3,0)).contains("Сонька?"),"Ранний звонок")
	await open("sonya")
	expect(not str(local.card.rows).contains("milk") and not halt.state.at_window,"После звонка у кассы")
	await answer("leave")
	a.visits=[{"stage":3},{"stage":7}]
	expect(str(_lines(3,0)).contains("Сонька?"),"Повтор сохраняет прежний порядок")
	a.visits.reverse()
	expect(not str(_lines(3,0)).contains("Сонька?"),"Повтор раннего вызова")
	a.done=2
	await step(2)
	expect(not halt.yard._copy.visible,"Касса до прихода снимка")
	a.done=3
	await step(2)
	await open("sonya")
	expect(halt.yard._copy.visible and str(local.card.rows).contains("тот самый снимок"),"Копия у окна")
	await answer("story")
	expect(local.card.body.contains("Копия"),"Вопрос про видимый снимок")
	await shot("copy")
	await answer("leave")
