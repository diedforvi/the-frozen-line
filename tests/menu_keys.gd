extends SceneTree
## Настоящий маршрут с обычными настройками. События клавиатуры и мыши
## передаются через Viewport. Запускать дважды в отдельном профиле.
var game
var ui
var bad:=0
var checks:=0
var presses:=0
var stage:String

func _initialize()->void:
	var path:=OS.get_user_data_dir().replace("\\","/")
	var args:=OS.get_cmdline_user_args()
	if not "/.cache/" in path or ("audit_keys" not in path and "menu_keys" not in path) or DisplayServer.get_name()=="headless" or AudioServer.get_driver_name()!="Dummy" or args.is_empty() or args[-1] not in ["new","resume","journal"]:
		printerr("Требуются отдельный профиль menu_keys внутри .cache, окно, Dummy и режим new, resume или journal.")
		quit(2)
		return
	stage=args[-1]
	root.unfocusable=true
	root.mouse_passthrough=true
	test.call_deferred()

func check(ok:bool,label:String)->bool:
	checks+=1
	if not ok:
		bad+=1
		printerr("Расхождение · ",label," · ",ui.page)
	return ok

func frames(n:=3)->void:
	for frame in n:await process_frame

func key(code:Key,down:bool,reverse:=false)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=down
	e.shift_pressed=reverse
	root.push_input(e,true)

func press(code:Key,reverse:=false)->void:
	key(code,true,reverse)
	key(code,false,reverse)
	presses+=1
	await frames(2)

func matches(row:Array,command:String,arg:Variant)->bool:
	if row.is_empty() or row[1]!=command:return false
	if arg==null:return true
	if command=="slide":return row[2].key==arg
	return typeof(row[2])==typeof(arg) and row[2]==arg

func focus_is(command:String,arg:Variant=null)->bool:
	var i:int=ui.menu_focus.index(ui)
	return ui.menu_focus.visible and i>=0 and matches(ui.buttons[i],command,arg)

func reach(command:String,arg:Variant=null)->bool:
	await frames(2)
	for attempt in range(ui.buttons.size()+2):
		if focus_is(command,arg):return true
		await press(KEY_TAB)
	return check(false,"Не найден фокус "+command+" "+str(arg))

func activate(command:String,arg:Variant=null)->void:
	if await reach(command,arg):await press(KEY_ENTER)

func photo(label:String)->void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("user://keys_"+label+".png")==OK,"Кадр "+label)

func click(command:String,arg:Variant=null)->void:
	for button in ui.buttons:
		if not matches(button,command,arg):continue
		var point:Vector2=button[0].get_center()
		for down in [true,false]:
			var e:=InputEventMouseButton.new()
			e.position=point
			e.button_index=MOUSE_BUTTON_LEFT
			e.pressed=down
			root.push_input(e,true)
		await frames()
		return
	check(false,"Нет кнопки мыши "+command)

func fresh()->void:
	if not check(not ui.file_found and game.slots.latest().is_empty(),"Чистый профиль"):return
	await press(KEY_TAB)
	check(focus_is("new"),"Первый Tab выделяет новую игру")
	await press(KEY_DOWN)
	check(focus_is("settings"),"Стрелка выбирает настройки")
	await press(KEY_TAB,true)
	check(focus_is("new"),"Shift + Tab возвращает к предыдущей кнопке")
	await press(KEY_TAB)
	await photo("title")
	await press(KEY_ENTER)
	if not check(ui.page=="settings","Вход с титула"):return
	var original_sound:float=game.prefs.opts.sound
	await reach("slide","sound")
	await press(KEY_LEFT)
	check(is_equal_approx(game.prefs.opts.sound,original_sound-.01),"Звук на шаг тише")
	if not await reach("slide","caption_scale"):return
	for step in 9:await press(KEY_RIGHT)
	check(is_equal_approx(game.prefs.opts.caption_scale,1.35),"Верхняя граница субтитров")
	await photo("caption")
	if game.prefs.opts.has("large_hud"):
		await activate("bool","large_hud")
		check(game.prefs.opts.large_hud,"Крупный интерфейс с клавиатуры")
	await activate("cfg_tab",1)
	var old:int=game.prefs.keys.store
	await activate("bind","store")
	check(ui.capture=="store","Захват назначения")
	await press(KEY_ESCAPE)
	check(ui.capture=="" and ui.page=="settings" and focus_is("bind","store") and game.prefs.keys.store==old,"Отмена и возврат фокуса")
	await activate("bind","menu")
	await press(KEY_F6)
	check(game.prefs.keys.menu==KEY_F6 and ui.capture=="","F6 назначена паузе")
	await press(KEY_ESCAPE)
	check(ui.page=="title" and focus_is("settings"),"Фокус на настройках при возврате на титул")
	await activate("new")
	if not check(game.playing and game.chapter.cinematic,"Начало с клавиатуры"):return
	# Запрос захвата мыши может перевести фоновое тестовое окно в паузу
	# уже после первого события. В таком случае используем клавишу действия.
	for attempt in 3:
		if not game.chapter.cinematic:break
		if game.chapter.paused:await press(KEY_E)
		key(KEY_SPACE,true)
		await frames(84)
		key(KEY_SPACE,false)
		await frames(6)
		if game.chapter.cinematic:
			print("Вступление · попытка ",attempt+1," · пауза ",game.chapter.paused," · ",game.chapter.shot," · время ",game.chapter.now)
	if ui.page=="pause" and not game.chapter.cinematic:await press(KEY_ESCAPE)
	if not check(ui.page=="" and not game.chapter.cinematic,"Доступ к управлению после пропуска"):return
	await press(KEY_ESCAPE)
	await activate("settings")
	check(ui.page=="settings","Настройки из паузы")
	await press(KEY_ESCAPE)
	check(ui.page=="pause" and focus_is("settings"),"Фокус на кнопке паузы")
	await press(KEY_ESCAPE)
	await press(KEY_M)
	if not check(ui.page=="map","Карта"):return
	var start:int=ui.marker
	await press(KEY_RIGHT)
	check(ui.marker==mini(499,start+1),"Стрелка листает карту до F6")
	await press(KEY_F6,true)
	await activate("station_tab",8)
	check(ui.group==4,"Станции доступны через фокус")
	await activate("stop_index",1)
	check(ui.stop_index==1,"Выбор остановки")
	await press(KEY_F6,true)
	var before:int=ui.stop_index
	await press(KEY_DOWN)
	check(ui.stop_index==posmod(before+1,8),"После F6 снова листаем станции")
	await press(KEY_M)
	await press(KEY_J)
	check(ui.page in ["casebook","orders"],"Журнал")
	await press(KEY_F6,true)
	await activate("tab","archive")
	check(ui.page=="archive","Из журнала в архив только клавиатурой")
	await press(KEY_ESCAPE)
	await press(KEY_F5)
	check(game.slots.latest().size()==1,"Слот записан")
	await press(KEY_ESCAPE)
	await activate("home")
	check(ui.page=="title" and ui.file_found,"Главное меню с маршрутом")

func reload_game()->void:
	check(ui.file_found and is_equal_approx(game.prefs.opts.caption_scale,1.35) and is_equal_approx(game.prefs.opts.sound,.75),"Маршрут и размеры после перезапуска")
	await press(KEY_TAB)
	check(focus_is("load"),"Продолжить выделено")
	await press(KEY_ENTER)
	if not check(game.playing and ui.page in ["","pause"] and game.slots.chosen==1,"Продолжение с клавиатуры"):return
	# Фоновое окно получает системное сообщение о потере фокуса,
	# когда игра при загрузке запрашивает захват мыши.
	if ui.page=="":await press(KEY_ESCAPE)
	await click("settings")
	check(ui.page=="settings" and not ui.menu_focus.visible,"Переход мышью")
	await click("slide","sound")
	check(is_equal_approx(game.prefs.opts.sound,.50),"Щелчок в середине звуковой шкалы")
	await click("cfg_tab",1)
	await click("bind","store")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	await click("back")
	check(ui.page=="","Возврат с помощью мыши")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)

func journal()->void:
	# Этот режим запускается на отдельной копии маршрута 03 из прогулки.
	if not check(ui.file_found,"Сохранение для проверки журнала"):return
	await press(KEY_ENTER)
	if ui.page=="pause":await press(KEY_ESCAPE)
	if not check(game.playing and game.run.d.cleared==500,"Загружен свободный маршрут"):return
	await press(KEY_ESCAPE)
	await activate("casebook")
	if not check(ui.page=="casebook","Дело из паузы"):return
	if not ui.menu_focus.visible:await press(KEY_F6)
	var posts:Array=game.run.d.chapter.line.posts.duplicate()
	if not check(not posts.is_empty(),"В дневнике уже есть записи"):return
	await activate("case_film",posts.size()-1)
	if not check(ui.call_page==-3,"Просмотр фрагмента"):return
	if not await reach("case_seek"):return
	await press(KEY_LEFT)
	var mark:float=ui.film_time
	check(not ui.film_running,"Перемотка остановила ход времени")
	await press(KEY_RIGHT)
	check(is_equal_approx(ui.film_time,minf(8.,mark+.25)),"Шаг четверть секунды")
	await press(KEY_ENTER)
	check(ui.film_running and focus_is("case_seek"),"Возврат к просмотру с тем же фокусом")
	await press(KEY_F6)
	await press(KEY_LEFT)
	check(ui.film_no==maxi(0,posts.size()-2),"Обычное листание после F6")
	check(game.run.d.chapter.line.posts==posts,"Список событий прежний")

func test()->void:
	game=load("res://main.tscn").instantiate()
	if not game.get_script():
		game.free()
		printerr("Игра не загрузилась")
		quit(2)
		return
	root.add_child(game)
	ui=game.ui
	await frames(12)
	if stage=="new":await fresh()
	elif stage=="resume":await reload_game()
	else:await journal()
	print("MENU_KEYS ",stage," · проверок ",checks," · нажатий ",presses," · ошибок ",bad)
	game.queue_free()
	await frames(3)
	quit(1 if bad else 0)
