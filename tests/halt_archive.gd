extends SceneTree
## Пять вариантов порядка встреч в Ольховой. Материалы и привод подготовлены.
## Кнопки связи и выборы работают в сцене игры, архив повторяем и после
## загрузки посреди реплики. Второй процесс запускается с -- resume.
const H=preload("res://core/halts.gd")
const R=preload("res://core/route_line.gd")
const Text=preload("res://story/line_text.gd")
const F=preload("res://tests/line_fixture.gd")
const Keys=preload("res://tests/line_input.gd")
const CASES:=["early","break","bus","known","order"]
var game
var q
var checks:=0
var bad:=0
var copies:=0
var rows:={}
var mode:=""
var folder:=""

func _initialize()->void:
	root.unfocusable=true
	root.mouse_passthrough=true
	_go.call_deferred()

func _test(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		bad+=1
		push_error("%s · %s"%[mode,what])
	return ok

func _prepare()->void:
	var d:Dictionary=game.run.d
	F.clearances(d)
	var a:Dictionary=d.chapter.line
	a.done=0
	a.side=-1
	a.first=-1
	a.call_done=false
	a.drive=true
	for n in 3:R.record(d,n)
	if mode=="bus":
		var s:=H.state(d,2)
		s.at_window=true
		s.bus_first=true
		s.visited=true
		s.done=true
		s.returned=true
		s.seen.sonya=true
	_test(game.run.Chapter.valid(d.chapter) and H.valid(d.halts),"Подготовленные сведения")

func _before()->Array:
	var d:Dictionary=game.run.d
	var a:Dictionary=q.state()
	return [d.elapsed,d.money,d.mined,d.earned,d.bag,d.cleared,d.ledger,d.halts,
		a.done,a.replies,a.visits,a.call_done,a.drive,a.posts,a.board,a.rescue].duplicate(true)

func _advance()->void:
	if bad:return
	var k:String=q.kind()
	if R.REPLIES.has(k):
		if not q.replaying:
			rows[k]=Text.card(q).duplicate(true)
		else:
			if not _test(rows.get(k,[])==Text.card(q),"Дословное совпадение "+k):return
			copies+=1
	_test(await Keys.one(self,game)=="","Команда "+k)

func _pass()->void:
	for j in 10:
		if bad or not q.active_board():break
		await _advance()
	_test(not q.active_board(),"Разговор закончен")

func _check_answers()->void:
	var a:Dictionary=q.state()
	var variants:Dictionary=a.replies
	_test(variants.size()==5 and rows.size()==5,"Пять переменных страниц")
	_test(variants.get("meet")=={"early":"call","bus":"counter"}.get(mode,""),"Первое знакомство")
	_test(variants.get("picture")==("bus" if mode=="bus" else ""),"Ранний рейс")
	_test(variants.get("jack")=={"early":"intro","order":""}.get(mode,"known"),"Обращение")
	_test(variants.get("lift")==("early" if mode!="order" else ""),"Порядок вызовов")
	_test(variants.get("exit")==("called" if mode!="order" else ""),"Учитывать только прошлое")
	var v:Dictionary=game.run.d.chapter.duplicate(true)
	for x in [null,7,[],{"meet":1},{"jack":"counter"},{"u":"bus"}]:
		v.line.replies=x
		_test(not R.valid(v),"Отклонён испорченный вариант")
	v.line.erase("replies")
	_test(R.valid(v),"Архив старого формата")

func _early()->void:
	q.open("gates")
	q.cmd("line_rescue")
	if not _test(q.kind()=="lift" and q.parallel,"Досрочный вызов"):return
	await _advance()
	await _advance()
	if not _test(q.kind()=="jack","Посреди вызова"):return
	var first:Array=Text.card(q)
	_test(game.save_game() and game.begin(true) and not game.run.from_backup,"Возврат к прямой связи")
	_test(not q.replaying and q.parallel and q.kind()=="jack" and first==Text.card(q),"Реплика сохранилась")
	await _pass()
	q.close()

func _live()->void:
	if mode=="break":
		q.open("solve")
		await _advance()
		_test(q.kind()=="clock","Ушли из кассы")
		q.close()
	if mode in ["early","break","bus"]:await _early()
	for n in range(3,8):
		if bad:return
		if n==7 and mode!="order":continue
		q.open("solve")
		if not _test(q.task==n and not q.replaying,"Разговор %d"%n):return
		await _pass()
		q.close()
		if mode=="known" and n==3:await _early()
	if bad:return
	_check_answers()
	var before:=_before()
	q.open("archive")
	q.cmd("line_review",7)
	if not _test(q.replaying,"Повтор"):return
	await _advance()
	await _advance()
	if not _test(q.kind()=="jack" and rows["jack"]==Text.card(q),"Прерванный повтор"):return
	_test(game.save_game(),"Запись посреди повтора")
	_test(before==_before(),"Без изменений партии")
	var f:=FileAccess.open(folder+mode+".dat",FileAccess.WRITE)
	f.store_var(rows)
	f.close()

func _later()->void:
	var f:=FileAccess.open(folder+mode+".dat",FileAccess.READ)
	if not _test(f!=null,"Первые реплики"):return
	rows=f.get_var(false)
	f.close()
	if not _test(q.replaying and q.kind()=="jack","Перезапуск посреди повтора"):return
	_check_answers()
	var before:=_before()
	await _pass()
	for n in [3,6,7]:
		if bad:return
		q.cmd("line_review",n)
		_test(q.replaying,"Архив %d"%n)
		await _pass()
		_test(before==_before(),"Повтор без последствий")
	if mode in ["order","early"]:
		# В 1.5.0 о двух разговорах остаётся порядок завершения.
		var a:Dictionary=q.state()
		a.erase("replies")
		for n in [3,6,7]:
			if bad:return
			q.cmd("line_review",n)
			await _pass()
		_test(not a.has("replies"),"Архив не дописывает встречу")

func _go()->void:
	var resume:=OS.get_cmdline_user_args().has("resume")
	folder="user://halt_archive/"+("logic/" if DisplayServer.get_name()=="headless" else "screen/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	q=game.dispatch
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.caption_scale=1.35
	for variant in CASES:
		mode=variant
		rows={}
		game.run.save_path=folder+mode+".sav"
		if not _test(game.begin(resume) and not game.run.from_backup,"Открыта партия"):break
		if resume:await _later()
		else:
			_prepare()
			await _live()
		if bad:break
		await process_frame
	game.queue_free()
	for i in 12:await process_frame
	print("HALT_ARCHIVE resume=",resume," matches=",copies," checks=",checks," errors=",bad)
	quit(1 if bad else 0)
