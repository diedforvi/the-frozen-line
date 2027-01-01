extends "res://tests/end_to_end.gd"
## Два запуска реального главного меню. От обычной развилки перед № 500
## до замка зажигания, закрытия окна на ходу и свободной игры.
const LOGBOOK="user://departure.snapshot"

func _stock()->Array:
	var d:Dictionary=session.d
	var chapter:Dictionary=d.chapter.duplicate(true)
	# Пока окно закрывается, первый рейс завершается и открывается
	# проектор. Все прочие сведения, включая порядок ответов, неизменны.
	for key in ["offline","screen","ending","board","still","pending","shown","received","retake","review","credits"]:
		chapter.line.erase(key)
	return [d.money,d.earned,d.sold,d.mined,d.melted,d.production,d.processed,d.bag,
		d.vehicles,d.stations,d.ledger,d.tools,d.hits,d.cleared,d.progress,chapter]

func _advance(n:int=1)->void:
	await super(n)
	if failed!="" or scene.ui.page!="cinema" or scene.film_time<4.:return
	var moved_by:float=-scene.route.train.position.z
	if session.d.ride_played or not session.d.won or moved_by<.1:
		_fail("Проверяется поезд уже в движении, до окончания поездки")
		return
	print("Пройдены ",moved_by," м к ",scene.film_time," с")
	var file:=FileAccess.open(LOGBOOK,FileAccess.WRITE)
	file.store_var(_stock())
	file.close()
	scene.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	if not scene.pause_lock or not session.d.ride_played or scene.departure or scene.slots.latest().size()!=1:
		_fail("Окно должно завершить поездку и сохранить один маршрут")
		return
	print("Получен запрос закрытия, поездка завершена, маршрут записан")
	await create_timer(2.).timeout
	_fail("Процесс остался работать")

func go()->void:
	var path:=OS.get_user_data_dir().replace("\\","/")
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" or not "/.cache/qa-" in path or not "/departure_check_" in path or args.size()!=1 or args[0] not in ["leave","return"]:
		printerr("Нужен профиль --isolated departure_check_… и режим проверки")
		quit(2)
		return
	var launch:bool=args[0]=="leave"
	if launch:
		if FileAccess.file_exists(LOGBOOK) or FileAccess.file_exists("user://railway.sav"):
			printerr("Профиль занят");quit(2);return
		if DirAccess.copy_absolute(ProjectSettings.globalize_path("user://crossing_499.sav"),ProjectSettings.globalize_path("user://railway.sav"))!=OK:
			printerr("В тестовом профиле требуется crossing_499.sav");quit(2);return
	elif not FileAccess.file_exists(LOGBOOK):
		printerr("Сначала выполните leave");quit(2);return
	goal=9
	graphical=false
	line_story=true
	folder="user://departure_check/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	for i in 12:await process_frame
	scene.menu_command("load")
	if not scene.playing or scene.run.from_backup:
		printerr("Не загружен основной файл");quit(2);return
	player=scene.player
	session=scene.run
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	speed_scale=1.22
	base_elapsed=session.d.elapsed
	line_initial=_now()
	if launch:
		if session.d.cleared!=499 or session.d.won or not session.d.chapter.exchange:
			_fail("Требуется передний вагон перед расчисткой")
		if failed=="":await _advance(32)
		if failed=="":await _all()
		if failed=="":await _cabin()
		if failed=="":_fail("Нет остановки во время поездки")
	else:
		var file:=FileAccess.open(LOGBOOK,FileAccess.READ)
		var prev:Array=file.get_var()
		file.close()
		if _stock()!=prev:_fail("Ресурсы или дело отличаются при возврате")
		if not session.d.won or not session.d.ride_played or session.d.cleared!=500 or scene.ui.page!="line" or scene.dispatch.mode!="last":
			_fail("Закрытие во время поездки пропустило проектор")
		if failed=="":await crossing.play("epilogue")
		if scene.ui.page!="victory" or not session.d.chapter.line.credits:_fail("Первая поездка не записана")
		if _stock()!=prev:_fail("При завершении записи изменились ресурсы или ход дела")
		scene.menu_command("back")
		if scene.ui.page!="":_fail("Свободная игра не открылась")
		if not scene.save_game():_fail("Запись свободной игры")
		if player.collision_mask!=3 or player.collision_layer!=4 or not player.camera.current or scene.route.train.position!=Vector3.ZERO:
			_fail("Возврат управления")
		if scene.slots.latest().size()!=1:_fail("Создан лишний маршрут")
		await _advance(20)
		_inventory()
		if session.d.elapsed<=base_elapsed:_fail("Часы на месте")
		if failed=="":
			print("Сохранены ресурсы, дело, 500/500, пуск и управление. Свободная игра")
			scene.menu_command("quit")
			await create_timer(2.).timeout
			_fail("Не завершился сеанс")
	printerr("Ошибка возврата · ",failed)
	quit(2)
