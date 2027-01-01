extends "res://tests/end_to_end.gd"
## Два процесса с общей копией crossing_499.sav в изолированном профиле.
## leave сохраняет момент обрыва и штатно закрывает окно на ходу.
## return читает оба состояния, в том числе из резервной копии.
const ROOT:="user://halt_interruption/"
const LIVE:=ROOT+"trip.sav"
const BREAK:=ROOT+"interrupted.sav"
const BACKUP:=ROOT+"damaged.sav"
const BEFORE:=ROOT+"before.sav"
var expected_pin:Array=[]

func _copy(src:String,dst:String)->bool:
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(src),ProjectSettings.globalize_path(dst))==OK:return true
	_fail("Не удалось скопировать "+src)
	return false

func _read(path:String,backup:=false)->bool:
	scene.run.save_path=path
	if not scene.begin(true) or scene.run.from_backup!=backup:
		_fail("Другой источник загрузки "+path)
		return false
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	return true

func _stock()->Array:
	var d:Dictionary=session.d
	return [d.money,d.earned,d.sold,d.mined,d.melted,d.production,d.processed,d.bag,
		d.vehicles,d.stations,d.ledger,d.tools,d.hits,d.cleared,d.progress,d.chapter.line.posts,
		d.chapter.line.visits,d.get("halt_pin",[]),d.get("restored",{})].duplicate(true)

func _moving()->bool:
	return scene.ui.page=="cinema" and scene.departure!=null and session.d.won and not session.d.ride_played \
		and player.collision_mask==0 and player.collision_layer==0

func _quiet()->bool:
	if not scene.ui.notes.is_empty():return false
	# У 1.5.0 нет местной карты. Сама проверка обрыва работает и там.
	if not scene.ui.has_method("stop_access"):return true
	return session.d.get("halt_pin",[])==expected_pin and scene.ui.stop_access(player)<0 \
		and load("res://core/halts.gd").quiet(session.d)

func _last()->bool:
	return scene.ui.page=="line" and scene.dispatch.mode=="last" and scene.dispatch.kind()=="folder" \
		and session.d.won and session.d.ride_played and not session.d.chapter.line.credits and _quiet()

func _leave()->void:
	if not _copy("user://crossing_499.sav",LIVE) or not _read(LIVE):return
	if session.d.cleared!=499 or session.d.won or not session.d.chapter.exchange:
		_fail("Нужна партия с последним нерасчищенным вагоном")
		return
	await _advance(32)
	await _all()
	if failed!="":return
	if session.d.riding>=0:
		_press("interact")
		await _advance(25)
	scene.travel(499)
	await _advance(24)
	await _case_inside(499)
	var base:=Vector3(0.,0.,-9980.)
	await _walk_inside(base+Vector3(0.,0.,-6.44))
	await _aim(base+L.IGNITION)
	await _advance(24)
	if failed!="":return
	if not session.d.chapter.line.doors:await crossing.play("gates")
	if failed!="":return
	if scene.ui.has_method("stop_access"):
		expected_pin=[7,"arkady"]
		if session.d.get("halt_pin")!=expected_pin:
			_press("map")
			scene.ui._action("station_tab",8)
			scene.ui._action("stop_pin","arkady")
		if session.d.get("halt_pin")!=expected_pin or scene.ui.page!="":
			_fail("Метка местного жителя перед пуском")
			return
	await _advance(12)
	if player.cross.is_empty() or player.cross.collider.get_meta("action","")!="ignition" or not scene.save_game():
		_fail("Точка перед пуском")
		return
	_press("hint")
	if not session.d.objective:_press("hint")
	if scene.ui.notes.is_empty():
		_fail("Не вызвано напоминание перед поездкой")
		return
	_press("interact")
	if not _quiet():
		_fail("Подсказка осталась на экране при отправлении")
		return
	await _advance(250)
	if not _moving() or -scene.route.train.position.z<.1:
		_fail("Поезд не пришёл в движение")
		return
	# Никаких изменений внутри настоящего снимка, сделанного игрой у ключа.
	if not _copy(LIVE+".bak",BEFORE) or not _copy(LIVE,BREAK) or not _copy(BEFORE,BREAK+".bak"):return
	if not _copy(LIVE,BACKUP+".bak"):return
	var broken:=FileAccess.open(BACKUP,FileAccess.WRITE)
	if not broken:
		_fail("Не удалось подготовить короткий файл")
		return
	broken.store_buffer("FRZN".to_ascii_buffer())
	broken.close()
	scene.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	if not scene.pause_lock or not _last() or scene.departure:
		_fail("Закрытие окна на ходу")
		return
	print("HALT_INTERRUPTION leave   Есть записи до пуска, на ходу и при закрытии окна")
	await create_timer(2.).timeout
	_fail("Сеанс не завершился")

func _resume(path:String,backup:bool,stock:Array)->void:
	var first:=FileAccess.get_file_as_bytes(path)
	var second:=FileAccess.get_file_as_bytes(path+".bak")
	if not _read(path,backup):return
	if not _moving():
		_fail("После обрыва у ключа вместо поездки открылась свободная игра · "+path)
		return
	await _advance(250)
	if not _moving() or -scene.route.train.position.z<.1 or not _quiet():
		_fail("Возобновление движения без посторонних сообщений")
		return
	if first!=FileAccess.get_file_as_bytes(path) or second!=FileAccess.get_file_as_bytes(path+".bak"):
		_fail("До окончания поездки перезаписан один из файлов")
		return
	await _advance(540)
	if not _last() or _stock()!=stock:
		_fail("Поездка не дошла до проектора с прежним грузом и делом")
		return
	if backup and second!=FileAccess.get_file_as_bytes(path+".bak"):
		_fail("Утрачена исправная резервная копия")
		return
	if not _read(path) or not _last():_fail("Нет закладки после завершения движения")

func _return()->void:
	if not _read(BEFORE):return
	# Допустима также пара запусков 1.5.0 → текущая версия.
	expected_pin=session.d.get("halt_pin",[]).duplicate()
	if session.d.won or scene.departure or scene.ui.page!="" or session.d.cleared!=500:
		_fail("Загрузка до ключа вызвала пуск")
		return
	var stock:=_stock()
	if not _read(LIVE):return
	if not _last() or _stock()!=stock:
		_fail("Штатное закрытие окна не сохранило проектор")
		return
	# Меняем по одному признаку на отдельных копиях. В старых партиях
	# победа могла быть записана без отметки о просмотре поездки.
	for flag in ["old_run","credits","ride_played","import"]:
		var sample:=S.new()
		sample.save_path=BREAK
		if not sample.load_save() or sample.from_backup:
			_fail("Нет исходной копии пуска")
			return
		if flag=="import":sample.d.chapter.erase("line")
		elif flag=="ride_played":sample.d.ride_played=true
		else:sample.d.chapter.line[flag]=true
		sample.save_path=ROOT+flag+".sav"
		if not sample.write_save() or not _read(sample.save_path) or scene.departure or scene.ui.page!="":
			_fail("Лишний повтор в партии "+flag)
			return
	await _resume(BREAK,false,stock)
	if failed!="":return
	await _resume(BACKUP,true,stock)
	if failed!="":return
	await crossing.play("epilogue")
	if failed!="":return
	if scene.ui.page!="victory" or not session.d.chapter.line.credits:
		_fail("Нет титров после восстановления")
		return
	scene.menu_command("back")
	if not scene.save_game():
		_fail("Ошибка записи свободной игры")
		return
	if not _read(BACKUP):return
	if scene.ui.page!="" or scene.departure or not session.d.chapter.line.credits or _stock()!=stock \
			or player.collision_mask!=3 or player.collision_layer!=4 or not player.camera.current:
		_fail("Не восстановлено управление после титров")
		return
	if scene.ui.has_method("stop_access") and load("res://core/halts.gd").quiet(session.d):
		_fail("Местные жители остались недоступны после титров")
		return
	var elapsed:float=session.d.elapsed
	await _advance(20)
	if session.d.elapsed<=elapsed:_fail("Свободная игра осталась на паузе")
	_inventory()

func go()->void:
	var path:=OS.get_user_data_dir().replace("\\","/")
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" or not "/.cache/" in path or args.size()!=1 or args[0] not in ["leave","return"]:
		printerr("Нужны отдельный профиль внутри .cache, --headless и аргумент leave или return")
		quit(2)
		return
	goal=9
	graphical=false
	line_story=true
	folder=ROOT
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	speed_scale=1.22
	if args[0]=="leave":await _leave()
	else:await _return()
	print("HALT_INTERRUPTION ",args[0],"   ошибок ",int(failed!=""),"   ",failed)
	scene.queue_free()
	await process_frame
	await process_frame
	quit(0 if failed=="" else 2)
