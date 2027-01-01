extends SceneTree
## Два действия у подоконника и их закладки проверяются в работающем окне.
## В отдельный пользовательский каталог заранее скопирован завершённый тестовый рейс.
const W=preload("res://core/line_work.gd")
const Text=preload("res://story/line_text.gd")
var game
var q
var checks:=0
var failures:=0
var photos:=0
var place:String
var baseline:=false
var resume:=false
var first_frame:Image

func _initialize()->void:
	root.unfocusable=true
	root.mouse_passthrough=true
	if not "/.cache/audit_staging/" in OS.get_user_data_dir().replace("\\","/"):
		printerr("Требуется отдельный профиль audit_staging")
		quit(2)
		return
	var args:=OS.get_cmdline_user_args()
	baseline=args.has("base")
	resume=args.has("resume")
	place="user://audit_note/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(place))
	_run.call_deferred()

func _check(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)
	return ok

func _snap(name:String)->void:
	if DisplayServer.get_name()=="headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if _check(pic.save_png(place+name+".png")==OK,"Кадр "+name):photos+=1
	if name=="start" or name=="pause":
		var scale:Vector2=Vector2(pic.get_size())/game.ui.size
		var clip:Rect2=q.clip
		var crop:=Rect2i(Vector2i(clip.position*scale),Vector2i(clip.size*scale))
		var detail:=pic.get_region(crop)
		if name=="start":first_frame=detail
		else:
			var changed:=0
			for y in range(0,detail.get_height(),3):
				for x in range(0,detail.get_width(),3):
					var pixel:=detail.get_pixel(x,y)
					var before:=first_frame.get_pixel(x,y)
					if absf(pixel.r-before.r)+absf(pixel.g-before.g)+absf(pixel.b-before.b)>.16:
						changed+=1
			print("Изменившихся точек в плане ",changed)
			_check(changed>40 if game.prefs.opts.motion else changed==0,"Движение руки и неподвижный общий кадр")

func _click_next()->void:
	if DisplayServer.get_name()=="headless":
		game.menu_command("line_next")
	else:
		await process_frame
		await RenderingServer.frame_post_draw
		var clicked:=false
		for row in game.ui.buttons:
			if row[1]!="line_next":continue
			var press:=InputEventMouseButton.new()
			press.button_index=MOUSE_BUTTON_LEFT
			press.pressed=true
			press.position=row[0].get_center()
			game._input(press)
			press.pressed=false
			game._input(press)
			clicked=true
			break
		_check(clicked,"Кнопка продолжения доступна")
	await process_frame

func _save(name:String)->void:
	game.run.save_path=place+name+".sav"
	_check(game.save_game(),"Записана текущая реплика")

func _load(name:String,kind:String)->void:
	game.run.save_path=place+name+".sav"
	_check(game.begin(true) and not game.run.from_backup,"Чтение основной партии")
	_check(game.ui.page=="line" and q.kind()==kind,"Продолжение с той же реплики")

func _money()->Array:
	var d:Dictionary=game.run.d
	return [d.money,d.earned,d.crystals,d.progress.duplicate(true),q.state().visits.duplicate(true)]

func _run()->void:
	var main_script=load("res://main.gd")
	if main_script==null or not main_script.can_instantiate():
		printerr("Не удалось загрузить игровую сцену")
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	q=game.dispatch
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.caption_scale=1.35
	game.prefs.opts.sound=0.
	game.prefs.opts.music=0.
	game.prefs.opts.motion=not OS.get_cmdline_user_args().has("still")
	if resume:
		_load("moving","notebook")
		_check(q.timer>=.45 and q.timer<1.3,"После загрузки продолжается движение карандаша")
		var before_leave:float=q.timer
		game.menu_command("line_close")
		_check(game.ui.page=="" and not q.state().credits,"После закрытия план доступен вновь")
		q.open()
		_check(q.kind()=="notebook" and absf(q.timer-before_leave)<.1,"Положение руки после возвращения из поля")
		_load("first","notebook")
		_check(q.timer>=1.66,"После завершённого жеста рука остаётся неподвижна")
		await _click_next()
		_check(q.kind()=="window","После паузы доступен ответ")
		_load("second","window")
		_load("old","window")
		_check(not q.state().credits,"Выход в середине не завершил просмотр")
		await _finish()
		return
	game.run.save_path="user://route_all_test.sav"
	if not _check(game.begin(true) and game.run.d.won,"Нужна копия пройденного рейса"):
		await _finish()
		return
	var before:=_money()
	var a:Dictionary=q.state()
	a.credits=false
	a.board={}
	a.ending=0
	q.open("last")
	_check(q.kind()=="folder","Перед началом — заключение")
	await _click_next()
	if baseline:
		_check(q.kind()=="window" and "Я его видела" in str(Text.card(q)),"До правки ответ виден сразу")
		await _snap("before")
		await _finish()
		return
	_check(q.kind()=="notebook","Есть переход до ответа")
	_check("Папа погиб" in str(Text.card(q)) and not "Я его видела" in str(Text.card(q)),"Известие предшествует ответу")
	var old:=W.new_board(10,1)
	old.erase("notebook")
	_check(W.good(old) and W.part(old)=="window","Страница исходной партии")
	var invalid:=old.duplicate()
	invalid.notebook="да"
	_check(not W.good(invalid),"Неверный тип отметки")
	invalid=W.new_board(10,3)
	invalid.notebook=true
	_check(not W.good(invalid),"Отметка на чужой странице")
	await _snap("start")
	for frame in 35:await process_frame
	_save("moving")
	for frame in 90:await process_frame
	_check(q.kind()=="notebook","Можно задержаться без таймера")
	await _snap("pause")
	_save("first")
	await _click_next()
	_check(q.kind()=="window" and "Я его видела" in str(Text.card(q)),"Ответ после жеста игрока")
	_save("second")
	await _snap("answer")
	await _click_next()
	_check(q.kind()=="sign","После ответа доступна плёнка")
	q._place(old)
	_save("old")
	for part in ["horn","commission","flip","kitchen"]:
		q.replaying=true
		q._place(W.new_board(8,W.ORDER[8].find(part)))
		var layout:Dictionary=preload("res://ui/dispatcher.gd").speech_layout(game.ui,Text.card(q),428.)
		_check(layout.last<=428.5 and layout.gap>=layout.tag+6.,"Помещается обмен репликами")
		await _snap(part)
	_check(before==_money(),"Счёт и события сохранены")
	await _finish()

func _finish()->void:
	game.queue_free()
	await process_frame
	await process_frame
	print("STORY_PAUSE base=",baseline," resume=",resume," checks=",checks," errors=",failures," screens=",photos)
	quit(0 if failures==0 else 1)
