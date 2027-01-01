extends SceneTree
## Создание контрольных файлов старым исполняемым пакетом и чтение
## в новом. Поза камеры и промежуток фильма подготовлены сценарием.
const Ch=preload("res://core/chapter.gd")
const PATH:="user://bridge130_"
const TAGS:=["hood","pull","other","silence","replay","radio"]
var game
var session
var bad:=0
var checks:=0

func _initialize():
	root.unfocusable=true
	_run.call_deferred()

func _assert(ok:bool,what:String):
	checks+=1
	if not ok:
		printerr("НЕВЕРНО  ",what)
		bad+=1

func _wait(n:int):
	for j in n:await process_frame

func _prepare(key:String):
	session.save_path=PATH+key+".sav"
	_assert(game.begin(false,key=="hood"),"новая контрольная партия")
	var d:Dictionary=session.d
	var v:Dictionary=d.chapter
	if key!="hood":
		Ch.note_edge(d,true)
		if key!="pull":
			Ch.finish(d,"switch",false)
			if key in ["radio","replay"]:Ch.finish(d,"phone",false)
	if key=="radio":
		v.radio=["complete"]
		v.cursor=.54
	else:
		if key=="pull":game.chapter.start("switch")
		elif key!="hood":game.chapter.start("phone",key=="replay")
		var pos:={"hood":[0,1.75],"pull":[1,.77],"other":[2,2.1],"silence":[3,1.45],"replay":[1,2.84]}
		var frame:Array=pos[key]
		game.chapter._take(frame[0],frame[1])
		_assert(game.chapter.cinematic and v.film.shot==frame[0],"активная сцена "+key)
		game.chapter.pause(true)
	_assert(v.v==1 and game.save_game(),"запись "+key)
	print("Сохранено в 1.3.0   ",key,"   ",v.film)
	await _wait(3)

func _resume(key:String):
	var path:=PATH+key+".sav"
	var file=FileAccess.open(path,FileAccess.READ)
	if not file:
		_assert(false,"нужна копия "+key)
		return
	file.seek(4)
	var original:Dictionary=file.get_var(false)
	file.close()
	var old:Dictionary=original.chapter
	session.save_path=path
	_assert(old.v==1 and game.begin(true),"чтение "+key)
	session.save_path=PATH+"new_"+key+".sav"
	var v:Dictionary=session.d.chapter
	_assert(v.v==2 and Ch.valid(v),"подняли формат "+key)
	_assert(v.panel==old.panel and v.answer==old.answer and v.film==old.film,"старые отметки "+key)
	_assert(session.d.bag==original.bag and session.d.money==original.money,"кошелёк и масса "+key)
	var m=game.chapter
	if key=="radio":
		_assert(not m.cinematic and "lead" in v.radio and "complete" not in v.radio,"прошлый ответ сохранён")
	else:
		await _wait(5)
		_assert(m.cinematic and m.paused and is_equal_approx(m.now,old.film.time),"пауза в том же кадре")
		m.pause(false)
		await _wait(4)
		if key=="pull":
			_assert(m.cinematic and m.now==old.film.time and m.lever(),"рычаг ещё удерживается")
			m.pulling=true
			await _wait(47)
		_assert(m.cinematic and (m.now>old.film.time or m.shot=="lamp"),"продолжение "+key)
		m.skip()
		await _wait(4)
		if key=="replay":_assert(game.ui.page=="casebook" and v.skipped==old.skipped,"повтор без выплат")
		if key=="hood":_assert(v.introduced and not v.panel and not v.answer,"вступление")
		if key=="pull":_assert(v.panel and not v.answer and not v.trace.has(20),"без ложного вскрытия")
	if key in ["other","silence","replay","radio"]:
		_assert(v.trace.has(6) and v.trace.has(20) and v.answer and not v.exchange,"сохранён разговор")
		_assert(Ch.target(session.d) in [52,65] and not Ch.may_start(session.d),"следующая ветвь без ложного пуска")
	var copy:=v.duplicate(true)
	_assert(game.save_game() and game.begin(true),"второй вход "+key)
	_assert(session.d.chapter==copy and session.d.money==original.money,"повторная миграция без изменений")
	print("Проверено   ",key,"   текущий вагон дела ",Ch.target(session.d)+1)
	await _wait(4)

func _run():
	var legacy:bool=OS.get_cmdline_user_args().has("seed")
	var version:String=ProjectSettings.get_setting("application/config/version","")
	if "/.cache/" not in OS.get_user_data_dir() or not (version=="1.3.0" if legacy else version in ["1.4.0","1.5.0"]):
		printerr("Нужен изолированный каталог проверки и подходящая версия   ",version)
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	session=game.run
	game.prefs.opts.autosave=false
	for k in TAGS:
		if legacy:await _prepare(k)
		else:await _resume(k)
		if bad:break
	game.queue_free()
	await _wait(7)
	print(version,"   проверок ",checks,"   ошибок ",bad)
	quit(1 if bad else 0)
