extends SceneTree
## Вход из копии записи, сделанной игрой после поездки (halt_interruption/trip.sav).
## В отдельный пользовательский каталог episode_pause/ положить original.sav.
## Порядок запуска: legacy для прежней сборки, write и reopen для исправленной.
var game
var link
var checks:=0
var bad:=0
var phase:=""
var folder:="user://episode_pause/"

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if not "/.cache/" in OS.get_user_data_dir().replace("\\","/") or args.size()!=1 or args[0] not in ["legacy","write","reopen"]:
		printerr("Требуются отдельный тестовый профиль и режим legacy, write или reopen")
		quit(2)
		return
	phase=args[0]
	root.unfocusable=true
	root.mouse_passthrough=true
	_run.call_deferred()

func _check(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		bad+=1
		push_error(what)
	return ok

func _key(code:Key)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=true
	game._input(event)
	event.pressed=false
	game._input(event)

func _load(path:String)->bool:
	game.run.save_path=folder+path+".sav"
	return _check(game.begin(true) and not game.run.from_backup,"Чтение контрольной копии "+path)

func _stock()->Array:
	var d:Dictionary=game.run.d
	var a:Dictionary=d.chapter.line
	return [d.money,d.earned,d.sold,d.mined,d.cleared,d.bag,d.ledger,a.posts,a.visits,a.done].duplicate(true)

func _start()->bool:
	if not _load("original"):return false
	game.run.save_path=folder+"run.sav"
	return _check(link.mode=="last" and link.kind()=="folder" and not link.state().credits,"Первая страница из настоящего сохранения")

func _bookmark_formats()->void:
	var work=load("res://core/line_work.gd")
	var sheet:Dictionary=work.new_board(10,3)
	_check(work.good(sheet),"Прежняя запись без времени паузы")
	for value in [0.,3.25,9.5,-1.,10.,INF,NAN,"3",false]:
		sheet.paused_at=value
		var valid:bool=typeof(value)==TYPE_FLOAT and is_finite(value) and value>=0. and value<=9.5
		_check(work.good(sheet)==valid,"Предел и тип позиции")
	var other:Dictionary=work.new_board(3)
	other.paused_at=1.
	_check(not work.good(other),"Отказ от позиции проектора на другой странице")

func _button(command:String)->void:
	if DisplayServer.get_name()=="headless":
		game.menu_command(command)
		return
	await process_frame
	await RenderingServer.frame_post_draw
	for b in game.ui.buttons:
		if b[1]!=command:continue
		if not _check(Rect2(Vector2.ZERO,game.ui.size).encloses(b[0]),"Кнопка в пределах окна "+command):return
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=b[0].get_center()
		event.pressed=true
		game._input(event)
		event.pressed=false
		game._input(event)
		return
	_check(false,"Кнопка на экране "+command)

func _keyboard_skip()->void:
	await process_frame
	await RenderingServer.frame_post_draw
	var focus=game.ui.menu_focus
	if not focus.visible:_key(KEY_F6)
	var count:int=game.ui.buttons.size()
	for step in count+1:
		var number:int=focus.index(game.ui)
		if number<0:break
		if game.ui.buttons[number][1]=="line_skip_ending":
			_check(not link.state().credits,"Перемещение фокуса сохранило первый просмотр")
			_key(KEY_ENTER)
			return
		_key(KEY_TAB)
	_check(false,"До отдельного пропуска можно дойти только клавиатурой")

func _write()->void:
	if not _start():return
	_key(KEY_ESCAPE)
	if phase=="legacy":
		_check(game.ui.page=="victory" and link.state().credits,"В старой версии Escape завершал просмотр")
		if not _start():return
		_key(KEY_C)
		_check(game.ui.page=="victory" and link.state().credits,"В старой версии C завершала просмотр")
		return
	_bookmark_formats()
	if not _check(game.ui.page=="" and not link.state().credits,"После Escape просмотр открыт для продолжения"):return
	_key(KEY_C)
	_check(link.kind()=="folder","Вернулись к нужной странице")
	for step in 5:
		if link.kind()=="motion":break
		_key(KEY_E)
	if not _check(link.kind()=="motion","Дошли до движущегося кадра"):return
	for frame in 193:await process_frame
	var when:float=link.timer
	_check(when>2.6 and when<4.2,"Позиция перед перерывом")
	game.prefs.assign("dispatch",KEY_P)
	_key(KEY_P)
	if not _check(game.ui.page=="" and not link.state().credits,"Переназначенная клавиша закрыла без пропуска"):return
	_check(game.current_goal().begins_with(game.prefs.label("dispatch")),"Клавиша возврата в текущей цели")
	for frame in 43:await process_frame
	_key(KEY_P)
	if not _check(link.kind()=="motion" and absf(link.timer-when)<.02,"Возвращено время первой реплики"):return
	_check(game.save_game(),"Запись во время плана")
	await _button("line_close")
	if not _check(game.ui.page=="" and not link.state().credits,"Щелчок по отдельной кнопке закрытия"):return
	_check(game.save_game(),"Запись на линии после закрытия")
	var f:=FileAccess.open(folder+"clock.dat",FileAccess.WRITE)
	f.store_double(when)
	f.close()

func _reopen()->void:
	if not _load("run"):return
	var f:=FileAccess.open(folder+"clock.dat",FileAccess.READ)
	if not _check(f!=null,"Позиция из первого процесса"):return
	var when:=f.get_double()
	f.close()
	if not _check(game.ui.page=="" and not link.state().credits,"При входе с поля незавершённый экран остаётся закрытым"):return
	var stock:=_stock()
	_key(KEY_C)
	if not _check(link.kind()=="motion" and absf(link.timer-when)<.2,"Второй процесс вернул позицию проектора"):return
	_check(game.save_game() and game.begin(true) and link.kind()=="motion" and absf(link.timer-when)<.2,"Открытая плёнка при загрузке")
	_key(KEY_E)
	if not _check(link.kind()=="rewind","Переход к ручке"):return
	game.menu_command("line_pick",3)
	for frame in 226:await process_frame
	_key(KEY_ESCAPE)
	_key(KEY_C)
	_check(link.kind()=="rewind" and link.model.x==3 and link.timer>3.5,"Сохранились положение ручки и прочитанные строки")
	if not _check(game.save_game() and game.begin(true) and link.model.x==3 and link.timer>3.5,"Повторное открытие на ручке"):return
	if DisplayServer.get_name()=="headless":await _button("line_skip_ending")
	else:await _keyboard_skip()
	if not _check(game.ui.page=="victory" and link.state().credits,"Явная кнопка завершает просмотр"):return
	game.menu_command("line_skip_ending")
	game.menu_command("back")
	_check(game.ui.page=="" and game.save_game() and game.begin(true) and link.state().credits,"Повтор завершения и новый вход")
	_check(_stock()==stock,"Счёт и результаты в пути сохранились")
	link.open("archive")
	game.menu_command("line_review",10)
	if not _check(link.replaying and link.kind()=="folder","Пересмотр начинается с первого листа"):return
	_key(KEY_ESCAPE)
	_check(link.mode=="archive" and not link.replaying,"Escape вернул к материалам")
	_check(_stock()==stock and link.state().credits,"Повтор не выдал выплаты")
	if not _start():return
	await _button("line_skip_ending")
	_check(game.ui.page=="victory" and link.state().credits,"Явный пропуск с первого листа")
	if DisplayServer.get_name()!="headless":
		if not _start():return
		await _keyboard_skip()
		_check(game.ui.page=="victory" and link.state().credits,"Клавиатура на первом листе")
	if not _start():return
	for step in 12:
		if game.ui.page!="line":break
		if link.kind()=="rewind":game.menu_command("line_pick",3)
		_key(KEY_E)
	_check(game.ui.page=="victory" and link.state().credits,"Обычный просмотр до последней строки")

func _run()->void:
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	link=game.dispatch
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	if phase=="reopen":await _reopen()
	else:await _write()
	game.queue_free()
	for frame in 5:await process_frame
	print("EPISODE_PAUSE ",phase," checks=",checks," errors=",bad)
	quit(1 if bad else 0)
