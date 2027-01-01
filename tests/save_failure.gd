extends SceneTree
## Запускать только с одноразовой папкой в .cache. Блокируем создание
## временного файла, не меняя права диска, основной слот и резервную копию.
var game
var mode:String
var folder:String
var path:String
var errors:=0
var checks:=0
var failed_at:Array[float]=[]

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["auto","home","close","reload","discard","cinematic"]:
		printerr("Нужны режим auto, home, close, reload, discard или cinematic и папка проверки")
		quit(2)
		return
	folder=String(args[1]).replace("\\","/").simplify_path()
	if not folder.is_absolute_path() or not "/.cache/audit_save_failure/" in folder or not DirAccess.dir_exists_absolute(folder):
		printerr("Используйте одноразовую папку в .cache/audit_save_failure/")
		quit(2)
		return
	if not OS.get_user_data_dir().replace("\\","/").begins_with(folder+"/"):
		printerr("Требуется отделённый от профиля игрока user://")
		quit(2)
		return
	mode=args[0]
	path=folder.path_join("route.sav")
	_run.call_deferred()

func _check(ok:bool,reason:String)->bool:
	checks+=1
	if not ok:
		errors+=1
		printerr("СБОЙ · ",reason)
	return ok

func _frames(count:int)->void:
	for tick in count:await process_frame

func _key(code:Key)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=true
	root.push_input(event,true)
	event=event.duplicate()
	event.pressed=false
	root.push_input(event,true)

func _click(button:Button)->void:
	var point:=button.get_global_rect().get_center()
	var move:=InputEventMouseMotion.new()
	move.position=point
	root.push_input(move,true)
	var down:=InputEventMouseButton.new()
	down.button_index=MOUSE_BUTTON_LEFT
	down.position=point
	down.pressed=true
	root.push_input(down,true)
	down=down.duplicate()
	down.pressed=false
	root.push_input(down,true)

func _hashes()->Array:
	return [FileAccess.get_sha256(path),FileAccess.get_sha256(path+".bak")]

func _note(label:String,tone:String)->void:
	if tone=="warn" and label.contains("сохранения"):failed_at.append(game.run.d.elapsed)

func _run()->void:
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	# Используем реальные Slots и режим ввода только после переназначения
	# всех записываемых путей. Признаки активной партии создаёт begin().
	game.run.save_path=path
	game.prefs.save_path=folder.path_join("settings.cfg")
	game.prefs.defaults()
	game.slots=game.slots.get_script().new(path)
	game.test_mode=false
	game.set_process_input(true)
	game.prefs.opts.autosave=true
	if DisplayServer.get_name()!="headless":game.prefs.opts.caption_scale=1.35
	game.run.notice.connect(_note)
	if mode=="reload":
		var loaded:bool=game.begin(true) and not game.run.from_backup
		_check(loaded and game.run.d.money==300.,"Штатный запуск после успешного повтора")
		_check(game.slots.latest().size()==1,"После повтора есть только исходный слот")
		_finish()
		return
	if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path+".tmp"):
		printerr("Для этого этапа нужна новая папка")
		quit(2)
		return
	if not _check(game.begin(false,mode=="cinematic"),"Новая партия"):
		_finish()
		return
	game.run.d.money=100.
	_check(game.save_game(),"Первая запись")
	game.run.d.money=200.
	_check(game.save_game(),"Вторая запись")
	var original:=_hashes()
	if not _check(DirAccess.make_dir_absolute(path+".tmp")==OK,"Блокировка записи"):
		_finish()
		return
	game.run.d.money=300.
	if mode=="auto":
		await _autosave(original)
	else:
		await _exit_case(original)

func _autosave(original:Array)->void:
	game.save_timer=75.
	var start:float=game.run.d.elapsed
	for tick in 9000:
		if game.run.d.elapsed-start>=131.:break
		await physics_frame
	if not _check(game.run.d.elapsed-start>=131.,"За 9000 тактов прошла 131 с; текущая страница «%s»"%game.ui.page):
		_finish()
		return
	_check(failed_at.size()==5,"За 131 с должны состояться пять попыток")
	for i in range(1,failed_at.size()):
		_check(failed_at[i]-failed_at[i-1]>=29.95 and failed_at[i]-failed_at[i-1]<30.1,"Пауза 30 с между попытками")
	_check(original==_hashes(),"Обе копии сохранены при длительном отказе")
	var before:=failed_at.size()
	_key(KEY_F5)
	_check(failed_at.size()==before+1,"Ручная запись доступна во время ожидания")
	print("Автозапись и F5 при отказе · время игры ",failed_at)
	_check(DirAccess.remove_absolute(path+".tmp")==OK,"Доступ к записи восстановлен")
	# В реальном времени частота отрисовки может отличаться от физики.
	# Дождёмся тех же 32 секунд и при свободной частоте кадров.
	for tick in 1920:await physics_frame
	_check(original[0]!=FileAccess.get_sha256(path) and original[0]==FileAccess.get_sha256(path+".bak"),"Автозапись возобновилась, резерв содержит предыдущий слот")
	game.run.d.money=400.
	_key(KEY_F5)
	game._show_title()
	await _frames(3)
	_check(game.begin(true) and game.run.d.money==400. and not game.run.from_backup,"F5 после восстановления записи")
	_finish()

func _exit_case(original:Array)->void:
	var to_menu:=mode in ["home","cinematic"]
	if mode=="cinematic":
		await _frames(10)
		game.chapter.pause(true)
		game.chapter.command("home")
	elif to_menu:
		game.open_menu("pause")
		game.menu_command("home")
	else:
		game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var modal=game.save_failure
	if not _check(is_instance_valid(modal),"Открыт вопрос о выходе"):
		_finish()
		return
	await _frames(3)
	_check(paused and not game.pause_lock and game.playing and root.gui_get_focus_owner()==modal.stay,"Фокус на безопасном выборе")
	_check(modal.retry.text.contains("меню") == to_menu,"Подписи соответствуют назначению")
	_check(modal.discard.text.contains("без сохранения"),"Потеря изменений указана явно")
	_check(failed_at.size()==1,"Одна попытка для запроса выхода")
	var elapsed:float=game.run.d.elapsed
	var cursor:float=game.chapter.now
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await _frames(10)
	_check(game.save_failure==modal and failed_at.size()==1 and game.run.d.elapsed==elapsed and game.chapter.now==cursor,"Повтор закрытия и пауза сохраняют состояние")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(folder.path_join("failure.png"))==OK,"Снимок окна")
	_key(KEY_TAB)
	_check(root.gui_get_focus_owner()==modal.retry,"Tab выбирает повтор")
	_key(KEY_ENTER)
	await _frames(2)
	_check(failed_at.size()==2 and game.save_failure==modal and root.gui_get_focus_owner()==modal.retry,"Повтор по Enter при отказе")
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(not paused and not game.save_failure and game.playing,"Отмена возвращает управление")
	_check(original==_hashes(),"При отмене оба файла прежние")
	if to_menu:
		if mode=="cinematic":
			_check(game.chapter.paused and game.chapter.now==cursor,"Та же пауза сцены")
			game.chapter.command("home")
		else:
			_check(game.ui.page=="pause","То же меню паузы")
			game.menu_command("home")
	else:game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	modal=game.save_failure
	if not _check(is_instance_valid(modal),"После отмены выход доступен снова"):
		_finish()
		return
	await _frames(2)
	if mode=="close":
		_check(DirAccess.remove_absolute(path+".tmp")==OK,"Освобождено место перед повтором")
		_key(KEY_F5)
		_check(game.pause_lock and not game.save_failure and not paused,"При успешном повторе запрос закрытия выполнен")
		_check(FileAccess.get_sha256(path+".bak")==original[0],"В резерве прежний основной файл")
	else:
		_click(modal.discard)
		_check(not game.save_failure and not paused,"Явный отказ от записи принят")
		_check(original==_hashes(),"Выход без записи сохраняет обе прежние копии")
		if to_menu:
			_check(not game.playing and game.ui.page=="title","Возврат в главное меню")
			_check(game.begin(true) and game.run.d.money==200.,"Загружается последняя сохранённая партия")
		else:_check(game.pause_lock,"Закрытие окна продолжилось")
		_check(DirAccess.remove_absolute(path+".tmp")==OK,"Тест снял блокировку")
	_finish()

func _finish()->void:
	print("SAVE_FAILURE mode=",mode," checks=",checks," errors=",errors)
	if errors or not game.pause_lock:quit(1 if errors else 0)
