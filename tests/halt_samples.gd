extends SceneTree
## Создаёт образцы только из трёх контрольных точек обычного прохождения
## с объездом. Пишет только в новый тестовый профиль. Перемещение через
## штатную карту, без изменения инвентаря, состояния заданий и баланса.
const H=preload("res://core/halts.gd")
const S=preload("res://core/session.gd")
const Slots=preload("res://core/slots.gd")
const CASES:=[
	["detour_crossing_076.sav",76,1],
	["detour_crossing_412.sav",412,6],
	["route_detour_test.sav",500,1]]
var bad:=0
var checks:=0
var game
var views:=false

func _initialize()->void:
	var path:=OS.get_user_data_dir().replace("\\","/")
	var args:=OS.get_cmdline_user_args()
	if not "/.cache/" in path or not "/station_walk/" in path or path.get_file() not in ["FrozenLine-Stations","FrozenLine-Audit"] or AudioServer.get_driver_name()!="Dummy" or args.size()!=1 or args[0] not in ["make","verify","continue","reopen"]:
		printerr("Требуется отдельный профиль station_walk в .cache, пробная сборка, Dummy и режим make, verify, continue или reopen")
		quit(2)
		return
	views=DisplayServer.get_name()!="headless"
	if args[0] in ["continue","reopen"]:
		if views or not "/ordinary/Library/Application Support/" in path or not FileAccess.file_exists("user://sample_copy"):
			printerr("Нужна одноразовая копия трёх примеров в тестовом каталоге ordinary без окна")
			quit(2)
			return
		_continue_walk.call_deferred(args[0]=="reopen")
		return
	if views:
		root.unfocusable=true
		root.mouse_passthrough=true
	_run.call_deferred(args[0]=="make")

func _check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		bad+=1
		push_error(why)
	return ok

func _photo(label:String)->void:
	if not views:return
	await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png("user://"+label+".png")==OK,"Кадр "+label)

func _stable(d:Dictionary)->Array:
	return [d.money,d.crystals,d.earned,d.sold,d.mined,d.cleared,d.bag,d.progress,d.restored,
		d.personal,d.ledger,d.tools,d.chapter.line.done,d.won,d.ride_played].duplicate(true)

func _continue_walk(reopen:bool)->void:
	# В обычном режиме игра сама выбирает самый свежий файл и записывает
	# активный маршрут при закрытии. Профиль подготовлен из копий примеров.
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	var run=game.run
	var current:String=game.slots.file_for(3)
	var rows:Array=game.slots.latest()
	_check(not game.test_mode and game.ui.page=="title","Обычное главное меню")
	_check(rows.size()==3 and rows[0].slot==3 and run.save_path==current,"После установки готов маршрут 03")
	if bad:quit(1);return
	game.menu_command("load")
	if not _check(game.playing and run.save_path==current and game.slots.current==current,"Продолжить загружает маршрут 03"):
		quit(1)
		return
	for frame in 20:await process_frame
	var zone:=5 if reopen else 1
	_check(game.route.land.halt!=null and game.route.land.halt.zone==zone,"Место после входа")
	_check(game.player.looking_at_yard() and game.ui.page=="" and not run.from_backup,"Управление и вид на двор")
	_check(run.d.cleared==500 and H.completed(run.d)==0 and not H.quiet(run.d),"Все местные дела открыты")
	for number in H.SPOTS:_check(game.can_travel(number),"Переход к "+str(number+1))
	if reopen:
		_check(run.d.halt_pin==[5,"tamara"],"Метка жителя после перезапуска")
	else:
		game.open_menu("map")
		game.ui._action("station_tab",8)
		game.ui._action("stop_index",5)
		_check(game.ui.page=="map" and game.ui.group==4 and game.ui.stop_index==5,"Северная в карте станций")
		game.ui._action("move",H.SPOTS[5])
		for frame in 15:await process_frame
		_check(game.route.land.halt!=null and game.route.land.halt.zone==5 and game.player.looking_at_yard(),"Переход к Северной")
		game.open_menu("map")
		game.ui._action("station_tab",8)
		game.ui._action("stop_people",true)
		game.ui._action("stop_pin","tamara")
		_check(run.d.halt_pin==[5,"tamara"] and game.ui.page=="","Метка из списка жителей")
	if bad:quit(1);return
	if reopen:game.menu_command("quit")
	else:game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(game.pause_lock and game.audio.disabled,"Обычный выход с остановкой звука")
	_check(game.slots.latest().size()==3 and not game.slots.forked and game.slots.chosen==3,"Автосохранение в выбранном маршруте")
	print("HALT_CONTINUE reopen=",reopen," checks=",checks," errors=",bad)
	await create_timer(3.).timeout
	_check(false,"Закрытие игры не завершилось")
	quit(1)

func _sample(slot:int,create:bool)->void:
	var row:Array=CASES[slot-1]
	var pos:int=H.SPOTS[row[2]]
	var path:String=game.slots.file_for(slot)
	var source:="user://input/"+str(row[0])
	var original:=S.new()
	original.save_path=source
	if not _check(original.load_save() and not original.from_backup,"Контрольная точка "+source):return
	var expected:=_stable(original.d)
	var run=game.run
	if create:
		if not _check(not game.slots.exists(path),"Папка уже использовалась"):return
		run.save_path=source
		if not _check(game.begin(true),"Чтение "+source):return
		if not _check(game.can_travel(pos) and game.ui.page=="","Доступен переход к № %03d, экран %s"%[pos+1,game.ui.page]):return
		game.travel(pos,-1,false,true)
		run.save_path=path
		if not _check(game.save_game(),"Запись нового примера"):return
	else:
		if game.playing:game._show_title()
		game.menu_command("routes")
		await process_frame
		if slot==1:await _photo("slots")
		game.menu_command("load_route",slot)
		if not _check(game.playing and run.save_path==path and not run.from_backup,"Вход из списка маршрутов"):return
	var d:Dictionary=run.d
	print("Пример ",slot," · цель ",pos+1," · вагонов ",d.cleared," · местных дел ",H.completed(d)," · позиция ",game.player.position)
	_check(_stable(d)==expected,"Сохранены счёт, запасы, прогресс и история")
	_check(d.cleared==row[1] and H.completed(d)==0,"Пропущенные местные дела доступны")
	_check(game.ui.page=="" and d.riding<0 and not H.quiet(d),"Доступно управление пешком")
	_check(game.route.land.halt!=null and game.route.land.halt.zone==row[2],"Нужная станция")
	_check(game.player.looking_at_yard(),"Взгляд во двор")
	if create:return
	for i in 74:await process_frame
	_check(game.ui.page=="" and H.completed(d)==0,"Не перехватил управление другой режим")
	await _photo("entry%d"%slot)
	if slot==3:
		for i in H.SPOTS.size():
			_check(game.can_travel(H.SPOTS[i]),"Доступна станция "+str(i))
			game.travel(H.SPOTS[i],-1,false,true)
			for j in 8:await process_frame
			_check(game.route.land.halt.zone==i and H.completed(d)==0,"Переход без решения")
	_check(_stable(d).slice(11)==expected.slice(11),"Сохранён исходный ход событий")

func _run(create:bool)->void:
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.prefs.opts.music=.0
	game.slots=Slots.new()
	game.run.save_path=game.slots.file_for(1)
	for slot in range(1,CASES.size()+1):
		await _sample(slot,create)
		if bad:break
	game.queue_free()
	await process_frame
	await process_frame
	print("HALT_SAMPLES create=",create," checks=",checks," errors=",bad)
	quit(1 if bad else 0)
