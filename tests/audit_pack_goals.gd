extends SceneTree
## Проверка целей в обычном рюкзаке после физических ударов, продажи и загрузки.
## baseline запускается с данными stations-play; это воспроизведение старой карточки.
const S=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
var game
var failed:=0
var checks:=0
var pictures:=false
var baseline:=false
var folder:=""

func _initialize()->void:
	if not "/.cache/audit_player/" in OS.get_user_data_dir().replace("\\","/"):
		printerr("Требуется отдельный профиль внутри .cache/audit_player/")
		quit(2)
		return
	pictures=DisplayServer.get_name()!="headless"
	baseline=OS.get_cmdline_user_args().has("baseline")
	root.unfocusable=true
	_run.call_deferred()

func _check(ok:bool,word:String)->void:
	checks+=1
	if not ok:
		failed+=1
		push_error(word)

func _key(action:String)->void:
	var event:=InputEventAction.new()
	event.action=action
	event.pressed=true
	game._input(event)
	event.pressed=false
	game._input(event)

func _wait(frames:int)->void:
	for tick in frames:await physics_frame

func _capture(name:String)->void:
	if not pictures:return
	await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(folder+name+".png")==OK,"Снимок "+name)

func _open_purchase(page:String)->void:
	if not pictures:
		game.ui._action("tab",page)
		return
	await process_frame
	await RenderingServer.frame_post_draw
	for row in game.ui.buttons:
		if row[1]!="tab" or row[2]!=page:continue
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=row[0].get_center()
		event.pressed=true
		game._input(event)
		event.pressed=false
		game._input(event)
		return
	_check(false,"Нет кнопки перехода к выбранной покупке")

func _pack(name:String)->String:
	_key("pack")
	await _wait(2)
	_check(game.ui.page=="pack","Вход в рюкзак "+name)
	var result:String=game.current_goal() if baseline else game.ui._pack_line_goal()
	print(name," | ",result)
	await _capture(name)
	_key("pack")
	await _wait(2)
	return result

func _run()->void:
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	folder="user://goals/"+("baseline" if baseline else "current")+str(root.size.y)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game.prefs.save_path=folder+"prefs.cfg"
	game.run.save_path=folder+"case.sav"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.configure()
	var resume:=OS.get_cmdline_user_args().has("resume")
	_check(game.begin(resume,not resume),"Вход в игру")
	if not resume and game.chapter.cinematic:game.chapter.skip()
	await _wait(20)
	var d:Dictionary=game.run.d
	if not resume:
		var first:=await _pack("new")
		if baseline:_check(first=="Заполните рюкзак льдом","Исходная экономическая цель")
		else:_check(first.contains("ручк"),"Первая цель у ручки")
		for n in 2:
			_key("primary")
			await _wait(48)
		_check(d.hits==2,"Два удара")
		var opened:=await _pack("handle")
		if not baseline:_check(opened.contains("Откройте дверь"),"Доступное действие на ручке")
		_key("interact")
		await _wait(60)
		_check(d.cars[0].open and game.route.ramp_blocked(0),"Лёд под трапом")
		_key("transfer")
		await _wait(24)
		var during:=await _pack("melt")
		if baseline:_check(during.contains("плавка"),"Исходная цель во время плавки")
		else:_check(during.contains("трап"),"Плавка не скрыла цель у трапа")
		await _wait(700)
		_key("transfer")
		await _wait(3)
		_check(roundi(d.money*100)==935,"Первая выплата")
		S.Wish.toggle(game.run,"vehicles",1)
		var pinned:=await _pack("wish")
		if baseline:_check(pinned.contains("скребок"),"Исходная цель после продажи")
		else:_check(pinned.contains("трап"),"Закрепление покупки не скрыло ход работы")
		_check(game.save_game(),"Запись после выбора покупки")
	else:
		_check(d.wish.page=="vehicles" and d.wish.key==1,"Загружена выбранная личная покупка")
		var loaded:=await _pack("loaded")
		_check(loaded.contains("трап") and roundi(d.money*100)==935,"Возврат к прежней работе и кошельку")
		_key("pack")
		await _open_purchase(d.wish.page)
		_check(game.ui.page=="vehicles" and game.ui.selected==d.wish.key,"Открыта карточка выбранной машины")
		game.close_menu()
		S.Power.graduate(game.run,false,true)
		var after:=await _pack("skipped")
		_check(not after.contains("трап") and not after.contains("скребок"),"После пропуска нет отменённого шага или цели накопления")
	if pictures:
		_check(FileAccess.file_exists(folder+("loaded" if resume else "new")+".png"),"Есть кадр проверки")
	print("Цели в рюкзаке · ",checks," проверок · ошибок ",failed)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed>0 else 0)
