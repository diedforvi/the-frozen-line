extends SceneTree
## Каждый этап запускается отдельным процессом с --fixed-fps 60 --audio-driver Dummy.
## Сначала -- make old на подлинном проекте 1.5.0 или -- make fresh на текущем.
## Копию его HOME проверяем в текущем проекте с -- intro, radio, again и тем же
## вторым аргументом. В графическом режиме можно добавить третьим аргументом large.
## Все профили должны располагаться в .cache/subtitle_return/. Слоты штатные.
const NOTE:="user://subtitle_return.dat"
const FIELDS:=["money","earned","sold","mined","melted","processed","hits","crystals","ledger","bag","tools","delivered"]
var game
var film
var phase:=""
var origin:=""
var graphic:=false
var large:=false
var sample:={}
var checks:=0
var failures:=0
var ticks:=0
var voices:={}
var cached:={}
var reserved:=false
var effects:=false
var ambience:=false
var players:Array[AudioStreamPlayer]=[]

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	var path:=OS.get_user_data_dir().replace("\\","/").simplify_path()
	graphic=DisplayServer.get_name()!="headless"
	if not "/.cache/subtitle_return/" in path or AudioServer.get_driver_name()!="Dummy" or args.size() not in [2,3] or args[0] not in ["make","intro","radio","again"] or args[1] not in ["old","fresh"] or (args.size()==3 and args[2]!="large") or (graphic and args[0]=="make"):
		printerr("Требуются отдельный HOME в .cache/subtitle_return, Dummy, этап и источник")
		quit(2)
		return
	phase=args[0]
	origin=args[1]
	large=args.size()==3
	root.unfocusable=true
	root.mouse_passthrough=true
	if graphic:DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	print("Субтитры · ",phase," · ",origin," · ",ProjectSettings.get_setting("application/config/version")," · ",path)
	call_deferred("_probe")

func _check(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("Расхождение · ",phase," · ",what)
	return ok

func _voice(code:String)->bool:
	return code=="broken" or (code.begins_with("v") and code.substr(1).is_valid_int())

func _scan()->void:
	ticks+=1
	var sound=film.sound
	for i in 2:
		if sound.pools[i].playing or sound.pools[i].stream!=null:reserved=true
	for key in sound.saved:
		if _voice(key):cached[key]=true
	if sound.beds.playing and not sound.beds.stream_paused:ambience=true
	for p in players:
		if not is_instance_valid(p) or not p.playing or p.stream_paused or not p.stream:continue
		var code:=p.stream.resource_path.get_file().get_basename()
		if _voice(code):voices[code]=true
		elif p in sound.pools or p in game.audio.pool:effects=true

func _frames(n:int)->void:
	for i in n:await process_frame

func _movement(player:AudioStreamPlayer)->float:
	# Dummy микширует по часам ОС крупными блоками. Не двигаем сцену,
	# пока не получим следующий отсчёт или не истечёт предел ожидания.
	var before:=player.get_playback_position()
	var limit:=Time.get_ticks_msec()+400
	while player.playing and Time.get_ticks_msec()<limit:
		OS.delay_msec(8)
		var current:=player.get_playback_position()
		if current!=before:return current
	return before

func _press(name:String)->void:
	var e:=InputEventAction.new()
	e.action=name
	for down in [true,false]:
		e.pressed=down
		game._input(e)

func _button(action:String,data:Variant=null)->void:
	if not graphic:
		game.ui._action(action,data)
	else:
		await _frames(3)
		var found:=false
		for b in game.ui.buttons:
			if b[1]!=action or (data!=null and data!=b[2]):continue
			found=true
			var e:=InputEventMouseButton.new()
			e.position=b[0].get_center()
			e.button_index=MOUSE_BUTTON_LEFT
			for down in [true,false]:
				e.pressed=down
				game._input(e)
			break
		_check(found,"доступна кнопка "+action)
	await _frames(3)

func _shot(key:String)->void:
	if not graphic:return
	await _frames(3)
	await RenderingServer.frame_post_draw
	if key!="journal":
		var area:Rect2=game.ui.caption_area
		var clear:=area.has_area() and Rect2(Vector2.ZERO,game.ui.size).encloses(area)
		for b in game.ui.buttons:
			if area.intersects(b[0]):clear=false
		_check(clear,"титр в окне и вне кнопок · "+key)
	var image:=root.get_texture().get_image()
	var folder:=ProjectSettings.globalize_path("res://.cache/subtitle_return/shots/")
	DirAccess.make_dir_recursive_absolute(folder)
	var target:="%s%s_%s_%s_%s.png"%[folder,origin,"large" if large else "base",root.size.x,key]
	_check(not image.is_empty() and image.save_png(target)==OK,"кадр "+target)

func _balance()->Dictionary:
	var snapshot:={}
	for key in FIELDS:snapshot[key]=game.run.d[key]
	return snapshot.duplicate(true)

func _snapshot()->Dictionary:
	var d:Dictionary=game.run.d
	return {"chapter":d.chapter.duplicate(true),"elapsed":d.elapsed,"balance":_balance()}

func _stamp(code:String)->void:
	var row:Array=film.caption if code=="v37" else film.channel.caption
	if not _check(row.size()>=4 and not row[3].is_empty(),"текст в момент сохранения"):return
	if origin=="old":
		var active:AudioStreamPlayer
		for i in 2:
			var p:AudioStreamPlayer=film.sound.pools[i]
			if p.playing and p.stream.resource_path.ends_with("/"+code+".wav"):active=p
		if not _check(active!=null and not active.stream_paused and active.volume_db> -10.,"контрольная речь "+code):return
		var before:=active.get_playback_position()
		var position:=_movement(active)
		_check(position>before,"движение указателя записи 1.5.0")
		print("Контроль 1.5.0 · ",code," · ",before," → ",position)
	sample[code]=_snapshot()
	sample[code+"_row"]=row.slice(2,4)
	print("Снимок ",code," · ",film.now if code=="v37" else game.run.d.chapter.cursor," с · ",game.run.d.money," ₽")

func _make()->void:
	if not _check(game.slots.latest().is_empty() and not FileAccess.file_exists(NOTE) and not FileAccess.file_exists(game.prefs.save_path),"для подготовки нужен пустой профиль"):return
	if origin=="old" and not _check(ProjectSettings.get_setting("application/config/version")=="1.5.0" and not game.run.d.has("halts"),"исходник 1.5.0"):return
	game.prefs.save_options()
	sample.origin=origin
	game.menu_command("new")
	for i in 1800:
		await process_frame
		if film.shot=="stairs" and film.now>=1.65:break
	if not _check(film.cinematic and film.shot=="stairs" and film.now<1.7,"середина первой реплики"):return
	_stamp("v37")
	game.menu_command("pause")
	game.menu_command("home")
	if not _check(game.ui.page=="title" and game.slots.latest().size()==1,"сохранение со сцены"):return
	game.menu_command("restart")
	game.menu_command("skip")
	await _frames(20)
	for i in 2:
		_press("primary")
		await _frames(48)
	_press("interact")
	await _frames(60)
	_press("transfer")
	await _frames(254)
	var d:Dictionary=game.run.d
	var bill:float=d.stations[0].bill
	if not _check(d.hits==2 and d.money==0. and bill>0.,"перед продажей"):return
	_press("transfer")
	if not _check(d.money==bill and d.stations[0].bill==0.,"один платёж"):return
	for i in 900:
		await process_frame
		if film.channel.current=="water" and d.chapter.cursor>=5.:break
	if not _check(film.channel.current=="water" and d.chapter.cursor>=5. and d.chapter.cursor<5.04,"середина эфира"):return
	_stamp("v32")
	_press("menu")
	_check(game.ui.page=="pause" and game.save_game() and game.slots.latest().size()==2,"сохранение с эфира")
	var f:=FileAccess.open(NOTE,FileAccess.WRITE)
	f.store_var(sample)
	f.close()

func _load(slot:int)->bool:
	game.menu_command("load_route",slot)
	return _check(game.playing and not game.run.from_backup and game.run.save_path==game.slots.file_for(slot),"основной файл маршрута")

func _intro()->void:
	if not _load(1):return
	if not _check(film.cinematic and film.paused and film.loaded and film.shot=="stairs" and film.now==sample.v37.chapter.film.time,"пауза в нужном плане"):return
	_check(_snapshot()==sample.v37 and film.caption.slice(2,4)==sample.v37_row,"тот же титр, время и состояние")
	await _frames(30)
	await _shot("intro_pause")
	_check(_snapshot()==sample.v37 and film.sound.muted,"остановка на паузе")
	game.menu_command("resume")
	await _frames(15)
	_check(not film.paused and film.now>sample.v37.chapter.film.time and film.caption.slice(2,4)==sample.v37_row,"продолжение титра")
	var bed:AudioStreamPlayer=film.sound.beds
	var at:=bed.get_playback_position()
	var after:=_movement(bed)
	print("Фон после загрузки · ",at," → ",after," с · ",bed.volume_db," дБ")
	_check(bed.playing and not bed.stream_paused and after!=at and bed.volume_db> -65.,"звучит фон после продолжения")
	await _shot("intro_play")
	game.menu_command("pause")
	var frozen:=_snapshot()
	await _frames(16)
	_check(frozen==_snapshot() and bed.stream_paused,"пауза фона и времени")
	game.menu_command("home")
	if not _load(1):return
	_check(frozen==_snapshot() and film.paused and film.loaded and film.caption.slice(2,4)==sample.v37_row,"повторная запись на паузе")
	game.menu_command("resume")
	await _frames(190)
	_check(film.shot=="stairs" and film.caption.size()>=4 and film.caption.slice(2,4)!=sample.v37_row,"следующий титр")
	_check(not effects,"после загрузки ранний стук не запускается заново")
	for i in 200:
		await process_frame
		if film.now>=7.38:break
	var cue:AudioStream
	if game.run.d.has("halts"):
		cue=load("res://audio/foley/scene_contacts.res").get_meta("clips")["catch"]
	else:
		# При контрольном чтении в самой 1.5.0 ожидается отказ проверки тишины.
		cue=load("res://audio/chapter/jack.wav")
	var contact:=false
	for p in film.sound.pools:
		if not p.playing or p.stream!=cue or p.stream_paused:continue
		var start:float=p.get_playback_position()
		var end:=_movement(p)
		print("Эффект в загруженной сцене · ",film.now," с · ",start," → ",end," с · ",p.volume_db," дБ")
		contact=end>start and p.volume_db> -65.
	_check(film.shot=="stairs" and contact,"новый предметный звук после возврата")
	game.menu_command("skip")
	await _frames(10)
	_check(game.ui.page=="" and game.run.d.chapter.skipped==["intro"] and _balance()==sample.v37.balance,"выход из вступления")

func _radio()->void:
	if not _load(2):return
	var v:Dictionary=game.run.d.chapter
	_check(_snapshot()==sample.v32,"сохранено место внутри эфира")
	_press("menu")
	await _frames(30)
	_check(game.ui.page=="pause" and _snapshot()==sample.v32,"пауза рации сразу после загрузки")
	_press("menu")
	var resumed:=ticks
	for i in 80:
		await process_frame
		if film.channel.current=="water":break
	var shift:float=v.cursor-sample.v32.chapter.cursor
	print("До первого титра ",ticks-resumed," кадров · сдвиг эфира ",shift," с")
	if not _check(film.channel.current=="water" and shift>=0. and shift<.034 and film.channel.caption.slice(2,4)==sample.v32_row,"продолжение в пределах кадра"):return
	await _shot("radio_play")
	_press("worklog")
	var hold:=_snapshot()
	await _frames(30)
	_check(game.ui.page=="casebook" and _snapshot()==hold and not "water" in v.echoes,"журнал приостанавливает эфир")
	_press("worklog")
	await _frames(10)
	_check(v.cursor>hold.chapter.cursor and film.channel.caption.slice(2,4)==sample.v32_row,"возврат из журнала")
	for i in 800:
		await process_frame
		if "water" in v.echoes:break
	if not _check(v.echoes==sample.v32.chapter.echoes+["water"] and v.heard.has("water") and v.radio.is_empty(),"один завершённый эфир"):return
	_press("worklog")
	var frozen:=_snapshot()
	await _button("case_air",v.echoes.find("water"))
	await _button("case_listen","water")
	await _frames(200)
	_check(film.readback=="water" and film.listen_at>3. and _snapshot()==frozen,"повтор в журнале")
	await _shot("journal")
	await _button("case_listen","water")
	_check(film.readback=="" and film.listen_at==0.,"остановка повтора")
	await _button("case_air",-1)
	await _button("case_pick",0)
	await _button("watch","intro")
	if not _check(film.cinematic and film.f.replay,"повтор сцены из дела"):return
	for i in 1600:
		await process_frame
		if film.shot=="stairs" and film.now>1.3:break
	_check(film.shot=="stairs" and film.caption.slice(2,4)==sample.v37_row,"тот же титр в повторе")
	await _shot("replay")
	game.menu_command("skip")
	_check(game.ui.page=="casebook" and _snapshot()==frozen and _balance()==sample.v32.balance,"повторы без новых наград")
	_press("worklog")
	_check(game.save_game(),"запись после повторов")

func _again()->void:
	if not _load(2):return
	await _frames(180)
	var v:Dictionary=game.run.d.chapter
	_check(v.echoes==sample.v32.chapter.echoes+["water"] and v.radio.is_empty() and v.cursor==.0 and film.channel.caption.is_empty(),"эфир не повторяется после запуска")
	_check(_balance()==sample.v32.balance and game.run.d.elapsed>sample.v32.elapsed,"после запуска нет новой выплаты")
	_press("worklog")
	var frozen:=_snapshot()
	await _button("case_air",v.echoes.find("water"))
	await _button("case_listen","water")
	if not _check(film.readback=="water","начало повторного чтения"):return
	for i in 1000:
		await process_frame
		if film.readback=="":break
	_check(film.readback=="" and film.listen_at==.0 and _snapshot()==frozen,"до конца записи без изменений в игре")
	_press("worklog")
	await _frames(5)
	# Дополнительная проверка API отдельно от игрового прохода. Даже при
	# ошибочно пропущенном флаге речи звуковой файл не должен загрузиться.
	for i in range(1,57):
		var code:="v%02d"%i
		film.sound.emit(code,.0,.0,1.,true)
		film.sound.emit(code)
	film.sound.emit("broken")
	_scan()
	_check(not reserved and voices.is_empty() and cached.is_empty(),"56 дорожек и короткий оклик не загружены")
	film.sound.emit("jack")
	var fx_at:=.0
	for p in film.sound.pools:
		if p.playing and p.stream.resource_path.ends_with("/jack.wav"):fx_at=_movement(p)
	print("Предметный эффект · ",fx_at," с")
	_check(fx_at>.0,"работающий канал предметных звуков")

func _probe()->void:
	node_added.connect(func(n:Node):
		if n is AudioStreamPlayer:players.append(n))
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	film=game.chapter
	if graphic:
		# Начальная настройка уже прочитана. Отключаем захват мыши, звук остаётся включён.
		game.test_mode=true
		game.set_process_input(false)
	if large:
		_check(game.prefs.opts.has("caption_scale"),"доступен масштаб")
		game.prefs.opts.caption_scale=1.35
	Engine.max_fps=0
	process_frame.connect(_scan)
	await _frames(12)
	_check(not game.audio.disabled and game.prefs.opts.sound>0. and game.prefs.opts.ambient>0.,"активный микшер")
	if phase=="make":
		await _make()
	elif _check(FileAccess.file_exists(NOTE) and game.slots.latest().size()==2,"два исходных маршрута"):
		var f:=FileAccess.open(NOTE,FileAccess.READ)
		sample=f.get_var()
		f.close()
		if _check(sample.origin==origin,"источник"):
			match phase:
				"intro":await _intro()
				"radio":await _radio()
				"again":await _again()
	if origin=="old":
		var cfg:=ConfigFile.new()
		_check(cfg.load(game.prefs.save_path)==OK and cfg.get_value("game","voice",.0)==.94 and game.prefs.opts.get("voice")==.94,"включённые голоса старого профиля")
	_scan()
	process_frame.disconnect(_scan)
	if phase=="make" and origin=="old":
		_check(reserved and voices.has_all(["v37","v32"]) and cached.has_all(["v37","v32"]),"положительный контроль 1.5.0")
	else:
		_check(not reserved and voices.is_empty() and cached.is_empty(),"нет голоса в проигрывателях и кэше")
	if phase!="again":_check(ambience and effects,"слышны фон и предметы")
	print("Потоки · канал 0/1 ",reserved," · голос ",voices.keys()," · кэш ",cached.keys()," · фон сцены ",ambience," · эффекты ",effects)
	print("Субтитры · ",phase," · ",origin," · кадров ",ticks," · проверок ",checks," · ошибок ",failures)
	if failures==0:
		game._exit_clean()
	else:
		game.audio.disabled=true
		for p in players:
			if is_instance_valid(p):p.stop()
		OS.delay_msec(140)
		quit(1)
