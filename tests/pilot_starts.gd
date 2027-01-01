extends SceneTree
## Готовит копии одного настоящего маршрута и читает их обратно через игру.
## Сам скрипт запускается только в одноразовых профилях ведущего внутри .cache.
const S=preload("res://core/session.gd")
const H=preload("res://core/halts.gd")
const C=preload("res://core/catalog.gd")
var checks:=0
var bad:=0
var game
var source:=S.new()
var tag:=""

func _initialize()->void:
	var path:=OS.get_user_data_dir().replace("\\","/")
	var args:=OS.get_cmdline_user_args()
	if not "/.cache/audit_player/pilot/" in path or path.get_file() not in ["FrozenLine-Stations","FrozenLine-Audit"] or AudioServer.get_driver_name()!="Dummy" or not FileAccess.file_exists("user://source.sav") or args.size()!=1 or args[0] not in ["make","verify","window","reopen"]:
		printerr("Требуется отдельная контрольная копия в .cache/audit_player/pilot, режим проверки и Dummy.")
		quit(2)
		return
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
	_run.call_deferred(args[0])

func _check(ok:bool,reason:String)->bool:
	checks+=1
	if not ok:
		bad+=1
		push_error(tag+" · "+reason)
	return ok

func _stable(d:Dictionary)->Array:
	return [d.money,d.earned,d.sold,d.mined,d.cleared,d.bag,d.progress,d.restored,
		d.personal,d.ledger,d.tools,d.chapter,d.won,d.ride_played]

func _no_guides(d:Dictionary)->bool:
	if not d.halt_pin.is_empty() or d.assignment!=-1 or d.marker!=-1 or d.has("conversation"):return false
	for state in d.halts.values():
		if state.done or not state.seen.is_empty() or state.help!=0 or state.get("lunch_help",0)!=0:return false
	for state in d.outposts.values():
		if not state.get("guide","").is_empty() or state.get("selected",-1)!=-1:return false
		for level in state.get("help",{}).values():
			if level!=0:return false
	return d.chapter.film.is_empty() and not d.chapter.line.offline and d.chapter.radio.is_empty()

func _position(row:PackedStringArray,exact:bool)->void:
	var index:=int(row[2])-1
	var zone:=H.SPOTS.find(index)
	var day:=row[3]=="day"
	var d:Dictionary=game.run.d
	_check(game.playing and game.ui.page=="" and d.riding<0 and not H.quiet(d),"Доступно управление пешком, экран «%s»"%game.ui.page)
	_check(game.can_travel(index) and C.index_at(game.player.position.z)==index,"Вагон и проезд")
	_check(zone>=0 and game.route.land.halt!=null and game.route.land.halt.zone==zone,"Доступен двор из матрицы")
	_check(signf(game.player.position.x)*game.player.camera.global_basis.z.x>.95 and absf(game.player.pitch)<.005,"Взгляд на вагон")
	var target_hour:=12. if day else .0
	var hour_error:=absf(wrapf(d.clock-target_hour,-12.,12.))
	_check(hour_error<(.001 if exact else .1) and absf(game.route.air.daylight-float(day))<.01,"Время и освещение")
	_check(d.weather==source.d.weather and d.cleared==412 and H.completed(d)==0,"Состояние рейса")
	_check(_no_guides(d),"Нет подсказки, метки, беседы или просмотра")
	_check(d.crystals==source.d.crystals-60 and d.mods.has("post") and game.can_travel(499),"Покупка почты")
	if exact:
		_check(_stable(d)==_stable(source.d),"Счёт, сортовые запасы, награды, история и очищенные вагоны")
		_check(d.mods.size()==source.d.mods.size()+1,"Состав улучшений")
		for item in source.d.mods:_check(source.d.mods[item]==d.mods.get(item),"Прежнее улучшение")

func _sample(row:PackedStringArray,make:bool)->void:
	var index:=int(row[2])-1
	var run=game.run
	var dest:="user://"+tag+".sav"
	run.save_path=source.save_path if make else dest
	if not _check(game.begin(true) and not run.from_backup,"Открытие сохранения"):return
	if make:
		if not _check(not FileAccess.file_exists(dest) and not FileAccess.file_exists(dest+".bak"),"Новый файл"):return
		if not _check(run.prototype("post") and game.can_travel(index),"Штатная покупка и доступ к вагону"):return
		run.d.clock=12. if row[3]=="day" else .0
		game.travel(index)
		run.save_path=dest
		if not _check(game.save_game(),"Запись игровой партии"):return
	_position(row,true)
	if not make:
		for frame in 30:await process_frame
		_position(row,false)
	# Освободить старые узлы без продвижения следующей подготовленной партии.
	game._show_title()
	await process_frame
	await process_frame

func _press(action:String)->void:
	var key:=InputEventKey.new()
	key.keycode=game.prefs.keys[action]
	key.physical_keycode=key.keycode
	key.pressed=true
	root.push_input(key,true)
	key=key.duplicate()
	key.pressed=false
	root.push_input(key,true)

func _run(mode:String)->void:
	var ordinary:=mode in ["window","reopen"]
	var file:=FileAccess.open("user://starts.csv",FileAccess.READ)
	if not _check(file!=null,"Матрица позиций"):quit(1);return
	file.get_csv_line()
	source.save_path="user://source.sav"
	if not _check(source.load_save() and not source.from_backup and not source.d.mods.has("post") and source.d.crystals>=60 and source.d.cleared==412 and H.completed(source.d)==0 and _no_guides(source.d),"Чистая исходная точка"):quit(1);return
	game=load("res://main.tscn").instantiate()
	game.test_mode=not ordinary
	root.add_child(game)
	if ordinary:
		var row:=file.get_csv_line()
		tag=row[0]+"-"+row[1]
		if not _check(game.slots.latest().size()==1 and game.ui.page=="title","Один маршрут на титульном экране"):quit(1);return
		for frame in 20:await process_frame
		game.menu_command("load")
		if not _check(game.playing and not game.run.from_backup,"Продолжить в обычной игре"):quit(1);return
		_position(row,mode=="window")
		for frame in 20:await process_frame
		# При одновременных оконных испытаниях macOS может снять фокус.
		# Штатную паузу в фоне можно закрыть той же назначаемой клавишей.
		if game.ui.page=="pause" and not root.has_focus():
			print("PILOT · окно в фоне, возврат из паузы")
			_press("menu")
		_position(row,false)
		_press("map")
		_check(game.ui.page=="map","Открытие карты с клавиатуры")
		_press("map")
		_check(game.ui.page=="","Возврат к управлению")
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png("user://"+tag+".png")==OK,"Кадр из игры")
		print("PILOT ",mode," ",tag," checks=",checks," errors=",bad)
		if bad:quit(1);return
		game.menu_command("quit")
		await create_timer(5).timeout
		_check(false,"Обычный выход")
		quit(1)
		return
	var count:=0
	while not file.eof_reached():
		var row:=file.get_csv_line()
		if row.size()==1 and row[0].is_empty():continue
		if not _check(row.size()==5 and int(row[2])-1 in H.SPOTS,"Корректная строка матрицы"):break
		tag=row[0]+"-"+row[1]
		await _sample(row,mode=="make")
		print("PILOT_ROW ",tag," ",row[2]," ",row[3]," errors=",bad)
		if bad:break
		count+=1
	_check(count==24,"Проверены 24 позиции")
	game.queue_free()
	await process_frame
	await process_frame
	print("PILOT ",mode," checks=",checks," errors=",bad)
	quit(1 if bad else 0)
