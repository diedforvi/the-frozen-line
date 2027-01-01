extends "res://tests/ui_game.gd"
## Изолированная копия настоящего сохранения после пуска.
## Пересмотр не служит обходом решений и не изменяет историю соединений.
const InputPanel=preload("res://tests/line_input.gd")
const W=preload("res://core/line_work.gd")
var q
var before:=[]
var loads:=0
var pages_seen:=0
var invalid:=0

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	if DisplayServer.get_name()!="headless":DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	go.call_deferred()

func _fingerprint()->Array:
	var d:Dictionary=run.d
	var a:Dictionary=d.chapter.line
	return [d.elapsed,d.money,d.earned,d.sold,d.mined,d.melted,d.production,d.processed,d.bag,d.ledger,d.tools,
		d.hits,d.cleared,d.progress,d.vehicles,d.stations,a.posts,a.visits,a.first,a.side,a.doors,a.drive,
		a.credits,a.done,a.board,a.rescue,a.pieces,a.mistakes,a.stage_help,a.held,a.ending,a.queued,
		a.get("replies",{})].duplicate(true)

func _read(broken:=false):
	var kind:String=q.kind()
	var now:Dictionary=q.model.duplicate(true)
	check(scene.save_game(),"запись кадра")
	if broken:
		var old:Dictionary=run.d.duplicate(true)
		# Остальные поля корректны, но такой страницы у этого аппарата нет.
		run.d.chapter.line.retake.page=110
		check(not S.Chapter.valid(run.d.chapter),"валидация рабочего стола")
		check(run.write_save(),"имитация порчи")
		run.d=old
	check(scene.begin(true) and run.from_backup==broken,"источник после перезапуска")
	loads+=1
	check(ui.page=="line" and q.kind()==kind and q.model==now and q.replaying,"точка пересмотра "+kind)
	check(before==_fingerprint(),"баланс, развилки и решения на месте")
	await frames(2)

func _probe(n:int):
	scene.menu_command("line_note",n)
	check(q.mode=="record" and q.review==n,"запись %d"%n)
	scene.menu_command("line_review",n)
	check(q.replaying and q.mode=="replay","просмотр %d"%n)
	for step in 18:
		if not q.replaying or bad:break
		pages_seen+=1
		var field:String=q.kind()
		if field in ["clock","telegraph","feed","beam","jack","horn","edge","motion"]:
			if field=="motion":await frames(14)
			if field=="clock":
				scene.menu_command("line_pick",0)
				scene.menu_command("line_next")
				check(q.kind()==field and q.message!="","ошибка во время повтора")
			await _read(field=="horn")
			if field=="motion":check(q.timer>.08,"время внутри кадра")
		if field=="feed":
			check(q.model.a==q.state().first,"повтор открыл исходное подключение")
			scene.menu_command("line_pick",1-q.state().first)
			check(q.model.a==q.state().first,"нельзя поменять в архиве первое подключение")
			scene.menu_command("line_next")
		else:check(await InputPanel.one(self,scene)=="","событие повтора "+field)
		check(before==_fingerprint(),"без повторных выплат, света, решений или наград "+field)
	check(q.mode=="archive" and not q.replaying,"возврат к просмотру")

func _reject():
	for n in W.ORDER:
		for j in W.ORDER[n].size():
			var b:=W.new_board(n,j)
			check(W.good(b),"допустимая позиция")
			for key in ["n","page","x","y","tap","flag"]:
				var row:=b.duplicate(true)
				row[key]=null
				check(not W.good(row),"восстановление поля "+key)
				invalid+=1

func go()->void:
	Engine.max_fps=0
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	q=scene.dispatch
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	run.save_path="user://route_all_test.sav"
	if not scene.begin(true) or run.from_backup or not run.d.won or not run.d.chapter.line.credits:
		printerr("Требуется полное прохождение в тестовом профиле")
		quit(2)
		return
	run.save_path="user://line_retake.sav"
	_reject()
	InputPanel.press(scene,"dispatch")
	await frames(2)
	before=_fingerprint()
	scene.menu_command("line_archive")
	for n in range(3,11):
		await _probe(n)
		if bad:break
	if not bad:
		scene.menu_command("line_review",6)
		scene.menu_command("line_close")
		check(q.mode=="archive" and not q.replaying,"прервали пересмотр")
		scene.menu_command("line_close")
		check(ui.page=="","возврат в свободную игру")
		check(scene.save_game() and scene.begin(true) and not run.from_backup,"восстановленная основа")
		check(ui.page=="" and before==_fingerprint(),"итог после пересмотра всех материалов")
	print("ПОВТОР   ",good," проверок   ",bad," ошибок  ·   ",loads," загрузок  ·  ",pages_seen," кадров  ·  ",invalid," неверных полей")
	scene.queue_free()
	await frames(5)
	quit(1 if bad else 0)
