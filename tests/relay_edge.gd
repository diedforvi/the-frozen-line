extends SceneTree
## Граница состава. Вход — копия полностью пройденного рейса в edge_source.sav.
## before получает старое поведение и записывает контрольные точки.
## С новой игрой на тех же файлах выполняются migrate, place, reopen.
const S=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
const SAMPLE:="user://edge_source.sav"
const OLD:="user://edge_prior.sav"
const TRAVEL:="user://edge_flight.sav"
const MOVED:="user://edge_moved.sav"
const STOPPED:="user://edge_stopped.sav"
const BAD:="user://edge_invalid.sav"
const WORK:="user://edge_work.sav"
var game
var run
var failures:=0
var checks:=0

func _initialize()->void:
	root.unfocusable=true
	root.mouse_passthrough=true
	_start.call_deferred()

func check(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("Расхождение на границе состава · ",what)
	return ok

func _open(path:String)->bool:
	run.save_path=path
	if not check(game.begin(true),"Не удалось открыть копию испытательного маршрута"):return false
	game.prefs.opts.autosave=false
	return check(game.ui.page=="" and run.d.won and run.d.cleared==C.COUNT,"Завершённый рейс без открытой панели")

func _build(index:int,kind:int)->Dictionary:
	for x in [9.5,-9.6,7.2,-7.2]:
		for z in [0.,5.,-5.,8.,-8.]:
			var p:=Vector3(x,0.,-C.STEP*index+z)
			if not game.logistics.valid_position(p,kind):continue
			if not check(game.logistics.build(kind,p),"Установка %d у № %03d"%[kind,index+1]):return {}
			return run.d.stations.back()
	check(false,"Свободное место для установки")
	return {}

func _still_valid(note:String)->void:
	check(run.d.cleared==C.COUNT and is_equal_approx(run.d.train,float(C.COUNT)),note+" · ровно 500")
	for states in [run.d.progress,run.d.cars,run.d.ice,game.route.remote]:
		var outside:=false
		for i in states:
			if i>=C.COUNT or i < -1:outside=true
		check(not outside,note+" · только существующие участки")

func _before()->void:
	if not _open(SAMPLE):return
	var bot:=_build(C.COUNT-1,3)
	if bot.is_empty():return
	var before:float=run.d.mined
	run.save_path=OLD
	if not check(game.save_game(),"Запись до первого удара"):return
	# Режим специально запускается только на прежнем игровом пакете.
	var saved_in_flight:=false
	for t in 1500:
		await physics_frame
		if run.d.progress.has(C.COUNT):break
		if bot.target==C.COUNT and not saved_in_flight:
			run.save_path=TRAVEL
			saved_in_flight=game.save_game()
	check(saved_in_flight,"Снимок в движении до лишнего удара")
	if not check(run.d.progress.has(C.COUNT) and run.d.mined>before,"Воспроизведена добыча вне состава"):return
	run.save_path=BAD
	check(game.save_game() and game.save_game(),"Две записи с неверным индексом")
	var reader:=S.new()
	reader.save_path=BAD
	check(not reader.load_save(),"Обе копии не могут быть загружены")
	print("До исправления · зона ",bot.zone+1,"–",bot.zone+bot.reach," · индекс ",bot.target,
		" · лишняя масса ",run.d.mined-before," кг · два недоступных файла")
	if not _open(SAMPLE):return
	bot=_build(499,5)
	if bot.is_empty():return
	game.logistics.set_zone(bot,499,40)
	check(game.logistics.relocate(bot.id,Vector3(8.65,0.,-6200.)),"Перенос за пределы хвоста")
	check(bot.zone==310 and bot.reach==1 and bot.plan_length==40,"Воспроизведено усечение зоны после переноса")
	run.save_path=MOVED
	check(game.save_game(),"Запись после переноса")
	for t in 60:await physics_frame
	run.save_path=STOPPED
	check(not bot.active and game.save_game(),"Завершённое старое задание")

func _migrate()->void:
	if not _open(OLD):return
	var bot:Dictionary=run.d.stations.back()
	if not check(not run.from_backup and bot.zone==C.COUNT-1 and bot.reach==1 and bot.get("plan_length")==3,
			"Восстановлен прежний заказ на три вагона у последнего"):return
	var before:float=run.d.mined
	var wallet:float=run.d.money
	var initial:Array=bot.stock.duplicate()
	for t in 480:await physics_frame
	check(not bot.active and bot.phase=="done" and bot.target==C.COUNT,"Робот закончил на месте")
	check(bot.stock==initial and run.d.mined==before and run.d.money==wallet,"Нет добычи, повторной оплаты или нового груза")
	_still_valid("Старая установка")
	if not _open(TRAVEL):return
	bot=run.d.stations.back()
	check(bot.target==C.COUNT and bot.reach==1 and bot.active,"Старый робот находился на пути за границу состава")
	for t in 240:await physics_frame
	check(not bot.active and run.d.mined==before and bot.stock==initial,"Остановлен до ошибочной добычи")
	_still_valid("Восстановление в движении")
	var reader:=S.new()
	reader.save_path=BAD
	check(not reader.load_save(),"Обе старые копии с неверным прогрессом отклонены")
	var test:="user://edge_retry.sav"
	for pair in [[BAD,test],[OLD,test+".bak"]]:
		check(DirAccess.copy_absolute(ProjectSettings.globalize_path(pair[0]),ProjectSettings.globalize_path(pair[1]))==OK,"Копия для восстановления")
	reader.save_path=test
	var signature:=FileAccess.get_sha256(test+".bak")
	check(reader.load_save() and reader.from_backup and reader.d.stations.back().reach==1,"Загружен хороший резерв с прежней длиной зоны")
	check(reader.write_save() and FileAccess.get_sha256(test+".bak")==signature,"После восстановления резерв остался прежним")
	if not _open(MOVED):return
	bot=run.d.stations.back()
	check(bot.zone==310 and bot.reach==40 and bot.active and bot.target==310,"Прежний перенос восстановил заказ на 40 вагонов")
	if not _open(STOPPED):return
	bot=run.d.stations.back()
	for t in 120:await physics_frame
	check(bot.zone==310 and bot.target==311 and bot.reach==1 and bot.plan_length==40 and not bot.active and
		bot.phase=="done","Завершённое задание осталось завершённым")

func _place()->void:
	if not _open(SAMPLE):return
	var before:float=run.d.mined
	var one:=_build(C.COUNT-1,3)
	var two:=_build(C.COUNT-2,5)
	var delivery:=_build(C.COUNT-1,4)
	if one.is_empty() or two.is_empty() or delivery.is_empty():return
	check(one.reach==1 and two.reach==2 and delivery.reach==1,"Оба бура и курьер ограничены хвостом")
	var line=game.logistics
	line.set_zone(two,310,40)
	check(line.relocate(two.id,Vector3(8.65,0.,-9980.)),"Перенос сорока вагонов к концу")
	check(two.zone==499 and two.reach==1 and two.plan_length==40 and two.target==499,"Заказ сохранён, работа ограничена")
	check(line.relocate(two.id,Vector3(8.65,0.,-6200.)) and two.reach==40,"Длина восстановлена в другом месте")
	check(line.relocate(two.id,Vector3(8.65,0.,-9960.)) and two.reach==2,"Повторный перенос к № 499")
	# Одна оставшаяся цель у бригады занята. Не начинаем работу вне линии.
	run.d.research.relay_team=1
	run.d.inactive.erase("relay_team")
	var prev:float=run.d.progress[499]
	run.d.progress.erase(499)
	line.net.targets={499:[0]}
	line.net.redirect(one)
	check(run.enabled("relay_team") and one.target==499,"Назначение при занятой цели")
	run.d.progress[499]=prev
	line.net.index()
	if DisplayServer.get_name()!="headless":
		game.open_menu("network",two.id)
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://tail_panel.png")==OK,"Снимок ограниченного участка")
		game.close_menu()
	var wallet:float=run.d.money
	var stock:Array=run.d.production.duplicate()
	for t in 240:await physics_frame
	check(not one.active and not two.active and one.target==500 and two.target==500,"Оба закончили работу")
	check(run.d.mined==before and run.d.money==wallet and run.d.production==stock,"Нет лишней массы или выплаты")
	for index in [-2,C.COUNT,C.COUNT+1]:
		var gained:float=game.route.mine(index,Vector3.ZERO,Vector3.ONE,100.,"bot")
		check(gained==0. and not game.route.remote.has(index),"Запрос вне линии отвергнут до создания поля")
	_still_valid("После работы")
	run.save_path=WORK
	check(game.save_game() and game.save_game(),"Две записи с достигнутой границей")

func _reopen()->void:
	if not _open(WORK):return
	check(not run.from_backup and run.d.stations[-2].plan_length==40 and run.d.stations[-2].target==500,"Основная запись и план после перезапуска")
	var reader:=S.new()
	reader.save_path=WORK+".bak"
	check(reader.load_save() and not reader.from_backup,"Резерв пригоден сам по себе")
	var bot:Dictionary=run.d.stations[-2]
	var line=game.logistics
	var amount:float=run.d.mined
	for t in 120:await physics_frame
	check(run.d.mined==amount,"Добыча не возобновилась в пустоте")
	_still_valid("После загрузки")
	if not run.d.quarry.active:check(run.order_ice(0,0),"Заказ ледяной глыбы")
	line.set_zone(bot,-1,0)
	check(bot.zone==-1 and bot.target==-1 and bot.reach==1,"Полигон остаётся отдельной целью")
	run.save_path="user://edge_quarry.sav"
	check(game.save_game(),"Запись назначения на полигон")
	reader.save_path=run.save_path
	check(reader.load_save() and reader.d.stations[-2].target==-1,"Назначение на полигон читается")
	# Отдельный снимок старого рабочего состояния с загруженным буром.
	var sample:Dictionary=run.d.duplicate(true)
	var previous:Dictionary=sample.stations[-2]
	previous.zone=499
	previous.target=501
	previous.reach=40
	previous.plan_length=40
	previous.phase="blocked"
	previous.stock=[1.,2.,3.,4.,5.,6.]
	var slot:="user://edge_loaded.sav"
	var tmp:=FileAccess.open(slot,FileAccess.WRITE)
	tmp.store_buffer("FRZN".to_ascii_buffer())
	tmp.store_var(sample)
	tmp.close()
	reader.save_path=slot
	if not check(reader.load_save() and not reader.from_backup,"Прежнее назначение с грузом"):return
	var loaded:Dictionary=reader.d.stations[-2]
	check(loaded.stock==previous.stock and loaded.active and loaded.phase=="blocked" and loaded.reach==1 and
		loaded.plan_length==40 and loaded.target==500,"При переносе границы сохранились все шесть сортов и состояние доставки")

func _start()->void:
	var args:=OS.get_cmdline_user_args()
	if not "/.cache/" in OS.get_user_data_dir().replace("\\","/") or AudioServer.get_driver_name()!="Dummy" or args.size()!=1 or args[0] not in ["before","migrate","place","reopen"]:
		printerr("Нужны отдельный профиль в .cache, Dummy и режим before, migrate, place или reopen")
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	var original:=FileAccess.get_sha256(SAMPLE)
	match args[0]:
		"before":await _before()
		"migrate":await _migrate()
		"place":await _place()
		"reopen":await _reopen()
	check(not original.is_empty() and FileAccess.get_sha256(SAMPLE)==original,"Входная копия без изменений")
	print("RELAY_EDGE ",args[0]," checks=",checks," errors=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)
