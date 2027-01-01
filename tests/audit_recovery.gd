extends SceneTree
## Одна настоящая партия проходит отказ записи, восстановление из резерва,
## закрытие окна в просмотре и два перезапуска. В user://audit_recovery/
## положить копию halt_interruption/trip.sav с именем original.sav. Для
## отдельной пары depart и return нужна копия before.sav под тем же именем.
const S=preload("res://core/session.gd")
const Slots=preload("res://core/slots.gd")
const FOLDER:="user://audit_recovery/"
const SOURCE:=FOLDER+"original.sav"
const SLOT:=FOLDER+"route.sav"
const MARK:=FOLDER+"position"
var game
var bad:=0
var checks:=0
var original
var mode:String

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if not "/.cache/" in OS.get_user_data_dir().replace("\\","/") or AudioServer.get_driver_name()!="Dummy" or args.size()!=1 or args[0] not in ["fail","retry","verify","baseline","depart","return"]:
		printerr("Требуются отдельный профиль, Dummy и режим fail, retry, verify, baseline, depart или return")
		quit(2)
		return
	mode=args[0]
	root.unfocusable=true
	root.mouse_passthrough=true
	_run.call_deferred()

func _check(passed:bool,reason:String)->bool:
	checks+=1
	if not passed:
		bad+=1
		push_error(reason)
	return passed

func _press(key:Key)->void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=key
		event.physical_keycode=key
		event.pressed=down
		root.push_input(event,true)

func _compare()->void:
	var d:Dictionary=game.run.d
	for property in ["money","mined","sold","earned","stations","cleared","bag","ledger","restored"]:
		_check(d[property]==original.d[property],"Сохранилось исходное поле "+property)
	_check(not d.chapter.line.credits,"Просмотр не завершён")
	_check(game.slots.latest().size()==1 and game.slots.current==SLOT and not game.slots.forked,"Не возник новый маршрут")
	if mode in ["depart","return"] and game.run.d.ride_played:
		_check(FileAccess.get_sha256(SLOT+".bak")==FileAccess.get_file_as_string(MARK),"В резерве запись начала движения")
	else:
		_check(FileAccess.get_sha256(SLOT+".bak")==FileAccess.get_sha256(SOURCE),"Содержимое резерва не изменилось")

func _prepare()->bool:
	if not _check(not game.slots.exists(SLOT),"Для отказа нужна новая папка"):return false
	if not _check(DirAccess.copy_absolute(SOURCE,SLOT+".bak")==OK,"Создание исправной копии"):return false
	var broken:Dictionary=original.d.duplicate(true)
	broken.stations[0].erase("water")
	var file:=FileAccess.open(SLOT,FileAccess.WRITE)
	if not _check(file!=null,"Создание неполной основной записи"):return false
	file.store_buffer("FRZN".to_ascii_buffer())
	file.store_var(broken)
	file.close()
	var marker:=FileAccess.open(MARK,FileAccess.WRITE)
	marker.store_line(FileAccess.get_sha256(SLOT))
	marker.close()
	return _check(DirAccess.make_dir_absolute(SLOT+".tmp")==OK,"Блокировка записи")

func _fail()->void:
	var first:=FileAccess.get_sha256(SLOT)
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	for frame in 3:await process_frame
	if not _check(paused and game.save_failure!=null and not game.pause_lock,"Пауза при отказе записи в просмотре"):return
	_press(KEY_ESCAPE)
	for frame in 2:await process_frame
	_check(not paused and not game.save_failure and game.dispatch.kind()=="folder","Escape закрыл только вопрос")
	_press(KEY_ESCAPE)
	_check(game.ui.page=="" and game.run.from_backup,"Закрытие просмотра с отказом автозаписи")
	_press(KEY_ESCAPE)
	_check(game.ui.page=="pause","Управление вернулось")
	game.menu_command("home")
	if not _check(paused and game.save_failure!=null,"Повторный вопрос при выходе в меню"):return
	game.save_failure.discard.pressed.emit()
	_check(not paused and game.ui.page=="title" and not game.playing,"Отказ от записи и возврат в главное меню")
	_check(FileAccess.get_sha256(SLOT)==first and FileAccess.get_sha256(SLOT+".bak")==FileAccess.get_sha256(SOURCE),"После отказа обе копии прежние")

func _retry()->void:
	for step in 5:
		if game.dispatch.kind()=="motion":break
		_press(KEY_E)
	if not _check(game.dispatch.kind()=="motion","Обычное управление просмотром"):return
	for frame in 166:await process_frame
	var position:float=game.dispatch.timer
	_check(position>2.2 and position<3.6,"Позиция перед закрытием")
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	if not _check(paused and game.save_failure!=null,"Ожидание восстановления записи"):return
	_press(KEY_F5)
	for frame in 25:await process_frame
	_check(paused and game.save_failure!=null and game.dispatch.timer==position,"Повторный отказ сохранил точное время")
	_compare()
	if not _check(DirAccess.remove_absolute(SLOT+".tmp")==OK,"Разблокировка записи"):return
	var marker:=FileAccess.open(MARK,FileAccess.READ_WRITE)
	marker.seek_end()
	marker.store_line(str(position))
	marker.close()
	_press(KEY_F5)
	_check(game.pause_lock and not game.save_failure and not paused and not game.run.from_backup,"Повтор записал основной файл и закрыл игру")
	_compare()

func _verify()->void:
	var marker:=FileAccess.open(MARK,FileAccess.READ)
	var checksum:=marker.get_line()
	var position:=marker.get_line().to_float()
	marker.close()
	_check(position>2.2 and game.dispatch.kind()=="motion" and absf(game.dispatch.timer-position)<.02,"Восстановлено время на той же странице")
	_check(FileAccess.get_sha256(SLOT+".bad")==checksum,"Повреждённая запись отложена без изменений")
	_press(KEY_ESCAPE)
	_check(game.ui.page=="" and not game.dispatch.state().credits,"Теперь запись при уходе проходит штатно")
	_press(KEY_C)
	_check(game.dispatch.kind()=="motion" and absf(game.dispatch.timer-position)<.02,"Место не изменилось при закрытии")
	_check(game.slots.latest().size()==1 and not game.run.from_backup,"Остался один маршрут с исправным основным файлом")

func _depart()->void:
	if not _check(not game.run.d.won and not game.run.d.ride_played and game.ui.page=="","Точка до отправления"):return
	game.launch()
	var start:=FileAccess.get_sha256(SLOT)
	var marker:=FileAccess.open(MARK,FileAccess.WRITE)
	marker.store_string(start)
	marker.close()
	for frame in 185:await process_frame
	var scene:Node=game.departure
	if not _check(scene!=null and game.ui.page=="cinema" and game.route.train.position.z<-.1,"Идёт поездка"):return
	var image:Transform3D=game.view.global_transform
	var elapsed:float=game.film_time
	var flags:Dictionary=game.run.d.chapter.line.duplicate(true)
	if not _check(DirAccess.make_dir_absolute(SLOT+".tmp")==OK,"Закрыта запись во время движения"):return
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	if not _check(paused and game.save_failure!=null,"Пауза при отказе записи в движении"):return
	for frame in 12:await process_frame
	_press(KEY_ESCAPE)
	if mode=="baseline":
		_check(game.ui.page=="line" and game.run.d.ride_played,"Старая сборка перешла дальше ещё до записи")
		return
	if not _check(not paused and game.ui.page=="cinema" and game.departure==scene,"Сохранена та же сцена"):return
	_check(game.view.global_transform==image and game.film_time==elapsed,"Камера и время в точке отказа")
	_check(not game.run.d.ride_played and game.run.d.chapter.line==flags,"Без изменения просмотра")
	for frame in 18:await process_frame
	_check(game.film_time>elapsed and game.film_time<elapsed+.5,"После отмены продолжилось движение")
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_press(KEY_F5)
	_check(paused and game.departure==scene and game.save_failure!=null,"Повторный отказ")
	_check(FileAccess.get_sha256(SLOT)==start,"Старая запись не менялась")
	_compare()
	if not _check(DirAccess.remove_absolute(SLOT+".tmp")==OK,"Разблокировка записи в движении"):return
	_press(KEY_F5)
	_check(game.pause_lock and not game.departure and not game.save_failure,"Обычный выход после успешной записи")
	_check(game.ui.page=="line" and game.run.d.ride_played and not game.dispatch.state().credits,"Переход к непросмотренному экрану")
	_compare()

func _run()->void:
	original=S.new()
	original.save_path=SOURCE
	if not _check(original.load_save() and not original.from_backup,"Нужна исходная контрольная точка"):
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.run.save_path=SLOT
	game.prefs.defaults()
	game.prefs.opts.autosave=true
	game.slots=Slots.new(SLOT)
	game.test_mode=false
	game.set_process_input(true)
	if mode=="fail" and not _prepare():
		quit(2)
		return
	if mode in ["baseline","depart"]:
		if game.slots.exists(SLOT) or DirAccess.copy_absolute(SOURCE,SLOT)!=OK or DirAccess.copy_absolute(SOURCE,SLOT+".bak")!=OK:
			printerr("Для поездки нужна новая папка")
			quit(2)
			return
	if not _check(game.begin(true) and game.run.from_backup==(mode in ["fail","retry"]),"Правильный источник партии"):
		quit(2)
		return
	_compare()
	match mode:
		"fail":await _fail()
		"retry":await _retry()
		"verify":_verify()
		"baseline","depart":await _depart()
		"return":
			_check(not game.departure and game.ui.page=="line" and game.dispatch.kind()=="folder","Повторный запуск после закрытия")
			_check(game.run.d.ride_played and not game.dispatch.state().credits,"Непросмотренная страница доступна")
	print("AUDIT_RECOVERY ",mode," checks=",checks," errors=",bad)
	if bad or not game.pause_lock:quit(1 if bad else 0)

