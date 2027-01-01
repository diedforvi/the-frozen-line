extends SceneTree
## Кадры до поворота ключа и три порядка открытия. Только копия партии и Dummy.
## Сравниваем область изображения, чтобы текст справа не повлиял на результат.
const R=preload("res://core/route_line.gd")
var game
var failures:=0
var checks:=0
var dest:String
var previous:={}
var baseline:=false
var reopening:=false

func _initialize()->void:
	root.unfocusable=true
	root.mouse_passthrough=true
	dest=OS.get_environment("GATE_PICTURE_DIR")
	var expected_profile:=OS.get_environment("GATE_PICTURE_PROFILE")
	if not expected_profile.begins_with(dest+"/") or not OS.get_user_data_dir().begins_with(expected_profile+"/"):
		printerr("Требуется отдельный каталог данных игры")
		quit(2)
		return
	if not "/.cache/audit_gate_picture/" in dest or AudioServer.get_driver_name()!="Dummy" or DisplayServer.get_name()=="headless":
		printerr("Нужны графический драйвер, Dummy и тестовый каталог audit_gate_picture")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(dest)
	baseline="baseline" in OS.get_cmdline_user_args()
	reopening="reopen" in OS.get_cmdline_user_args()
	_go.call_deferred()

func _check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)

func _take(tag:String,save_picture:=true)->String:
	var ui=game.ui
	ui.queue_redraw()
	await RenderingServer.frame_post_draw
	var all:Image=root.get_texture().get_image()
	var scale:Vector2=Vector2(all.get_size())/ui.size
	var topleft:Vector2=(ui.center+Vector2(-660.+35.,-400.+92.+118.))*scale
	var stage:=all.get_region(Rect2i(Vector2i(topleft),Vector2i(Vector2(740.,455.)*scale)))
	if save_picture:_check(all.save_png(dest.path_join(tag+".png"))==OK,"Снимок "+tag)
	return stage.get_data().hex_encode().sha256_text()

func _review(order:String,done:int)->void:
	game.run.save_path=dest.path_join(order+".sav")
	_check(game.begin(reopening),"Вход в тестовую партию")
	var q=game.dispatch
	var d:Dictionary=game.run.d
	var a:Dictionary=q.state()
	if not reopening:
		d.chapter.panel=true
		d.chapter.answer=true
		d.chapter.exchange=true
		d.chapter.ribbon=true
		d.chapter.receiver=1
		d.chapter.introduced=true
		d.chapter.first_log=[0]
		d.chapter.tape_mark=game.run.Chapter.Wire.CALL_MARK
		d.chapter.trace.merge({6:true,20:true,52:true},false)
		a.done=done
		a.call_done=true
		a.drive=true
		a.first=0
		a.side=0
		for i in R.OBJECTS:a.pieces[i]=true
		R.flush(d,true)
		var start_balance:float=d.money
		q.open("gates")
		game.prefs.opts.motion=true
		var circuit:=await _take(order+"-до")
		game.menu_command("line_drive")
		for i in 180:
			if a.doors:break
			await process_frame
		_check(a.doors and q.mode=="rescued","Открыто после удержания")
		_check(d.money==start_balance,"Просмотр без выплаты")
		var at_start:=await _take(order+"-начало")
		for i in 195:await process_frame
		var held:=await _take(order+"-кадр")
		_check(circuit!=held and at_start!=held,"Начало и конец отличаются")
		game.prefs.opts.motion=false
		var still:=await _take(order+"-без-движения")
		for i in 18:await process_frame
		_check(still==await _take(order+"-тот-же",false),"Статичное изображение")
		if not baseline:_check(held==still,"В покое виден тот же результат")
		var out:=FileAccess.open(dest.path_join(order+".txt"),FileAccess.WRITE)
		out.store_line(still)
		out.close()
		_check(game.save_game(),"Запись после открытия")
		previous[order]=still
	else:
		_check(game.ui.page=="line" and q.state().doors,"Та же страница после загрузки")
		game.prefs.opts.motion=false
		var input:=FileAccess.open(dest.path_join(order+".txt"),FileAccess.READ)
		_check(input!=null and input.get_line()==await _take(order+"-возврат"),"Восстановлен вариант кадра")
		game.menu_command("line_close")
		_check(game.ui.page=="","Возврат к игре")
	for i in 4:await process_frame

func _go()->void:
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.music=0.
	game.prefs.opts.sound=0.
	game.prefs.opts.ambient=0.
	game.prefs.opts.caption_scale=1.35
	for item in [["early",0],["arrival",4],["late",7]]:
		await _review(item[0],item[1])
		if failures:break
	if failures==0 and not reopening:
		var distinct:={}
		for key in previous.values():distinct[key]=1
		_check(distinct.size()==(1 if baseline else 3),"Варианты в области изображения")
	game.queue_free()
	for i in 6:await process_frame
	print("AUDIT_GATE_PICTURE baseline=",baseline," reopen=",reopening," checks=",checks," errors=",failures)
	quit(1 if failures else 0)
