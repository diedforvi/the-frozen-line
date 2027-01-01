extends SceneTree
## Три момента открытия ворот. Сравниваем область с рассказом и отдельно
## приглашение, которое зависит от состояния линии прямо сейчас.
const R=preload("res://core/route_line.gd")
const ORDERS:={"early":1,"arrival":5,"late":6}
var game
var rendered:=false
var baseline:=false
var checks:=0
var bad:=0
var folder:=""
var images:={}
var updated:=0

func _initialize()->void:
	root.unfocusable=true
	root.mouse_passthrough=true
	rendered=DisplayServer.get_name()!="headless"
	baseline=OS.get_cmdline_user_args().has("baseline")
	folder="user://gate_memory/"+("picture/" if rendered else "logic/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	_go.call_deferred()

func _check(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		bad+=1
		push_error(what)
	return ok

func _economy()->Array:
	var d:Dictionary=game.run.d
	return [d.money,d.crystals,d.earned,d.sold,d.mined,d.cleared,d.progress,d.ledger,d.chapter.line.done,d.chapter.line.visits].duplicate(true)

func _migrate(order:String)->void:
	# Обе копии исходной игры подготовлены режимом baseline. В одной
	# игрок сохранился сразу, в другой позднее. У второй точный момент
	# некоторых встреч в старом формате определить уже нельзя.
	for later in [false,true]:
		game.run.save_path=folder+order+(".sav" if later else "_first.sav")
		if not _check(game.begin(true) and not game.run.from_backup,"Чтение прежнего формата"):return
		await process_frame
		var line:Dictionary=game.dispatch.state()
		var memory:String="late" if order=="arrival" and later else order
		_check(line.get("gate_memory","")==memory,"Закреплена последняя известная формулировка")
		var before:=_economy()
		var unchanged:Dictionary=line.duplicate(true)
		game.dispatch.open("gates")
		_check(_economy()==before and line.gate_memory==unchanged.gate_memory,"Карточка не обновляет историю")
		var chapter:Dictionary=game.run.d.chapter.duplicate(true)
		for broken in ["",4,{},false,"unknown"]:
			chapter.line.gate_memory=broken
			_check(not R.valid(chapter),"Отклонён испорченный вариант")
		game.run.save_path=folder+order+("_late" if later else "_early")+"_converted.sav"
		_check(game.save_game() and game.begin(true) and not game.run.from_backup,"Повторная загрузка новой записи")
		_check(game.dispatch.state().gate_memory==memory,"Миграция идемпотентна")
		await process_frame

func _capture(order:String,stage:String)->void:
	if not rendered:return
	await process_frame
	await RenderingServer.frame_post_draw
	var picture:=root.get_texture().get_image()
	var scale_factor:Vector2=Vector2(picture.get_size())/game.ui.size
	var desk:Vector2=game.ui.center-Vector2(660.,400.)+Vector2(836.,92.)
	for section in ["words","now"]:
		var area:=Rect2(desk+Vector2(14.,90. if section=="words" else 411.),Vector2(447.,320. if section=="words" else 143.))
		var rect:=Rect2i(Vector2i(area.position*scale_factor),Vector2i(area.size*scale_factor))
		var crop:=picture.get_region(rect)
		var filename:String=folder+order+"_"+section+".png"
		if stage=="first":
			_check(crop.save_png(filename)==OK,"Снимок текста")
			images[order+section]=crop
			continue
		var previous:Image=Image.load_from_file(ProjectSettings.globalize_path(filename))
		var identical:bool=crop.get_data()==previous.get_data()
		var expected:bool=section=="words" and not (baseline and order=="arrival")
		_check(identical==expected,"Сверка строк %s %s %s · совпадение %s"%[order,stage,section,identical])
		if not identical and section=="words":updated+=1

func _prepare(n:int)->void:
	var d:Dictionary=game.run.d
	var v:Dictionary=d.chapter
	v.introduced=true
	v.ribbon=true
	v.panel=true
	v.answer=true
	v.exchange=true
	v.first_log=[0]
	v.receiver=1
	v.tape_mark=game.run.Chapter.Wire.CALL_MARK
	v.crew_hold=false
	v.trace.merge({6:true,20:true,52:true},false)
	var a:Dictionary=v.line
	a.done=n
	a.call_done=true
	a.drive=true
	a.pieces[249]=true
	a.first=0
	a.side=0
	R.flush(d)
	for j in 3+n:R.record(d,j)
	_check(game.run.Chapter.valid(v),"Состояние до открытия")

func _case(order:String,resume:bool)->void:
	game.run.save_path=folder+order+".sav"
	if not _check(game.begin(resume) and not game.run.from_backup,"Чтение "+order):return
	var q=game.dispatch
	var d:Dictionary=game.run.d
	var a:Dictionary=q.state()
	if resume:
		if not _check(a.doors and q.mode=="gates","Восстановлен повторный просмотр"):return
		if not baseline:_check(a.get("gate_memory","")==order,"Сохранился вариант встречи")
		var before:=_economy()
		await _capture(order,"reopen")
		q.cmd("line_drive")
		_check(not q.pressing and _economy()==before,"Повтор не включает привод")
		return
	_prepare(ORDERS[order])
	var initial:=_economy()
	q.open("gates")
	q.cmd("line_drive")
	q.tick(.3)
	_check(not a.doors and not a.has("gate_memory"),"Короткое удержание ничего не записало")
	q.tick(.6)
	if not _check(q.mode=="rescued" and a.doors,"Произошло событие"):return
	if not baseline:_check(a.get("gate_memory","")==order,"Зафиксирован вариант при событии")
	_check(_economy()==initial,"Открытие без второй награды")
	await _capture(order,"first")
	if baseline:
		game.run.save_path=folder+order+"_first.sav"
		_check(game.save_game(),"Запись прежнего формата до дальнейшего расследования")
		game.run.save_path=folder+order+".sav"
	game.menu_command("line_close")
	# Подготовленный поздний срез. Расчистка определяет только приглашение.
	a.done=7
	for i in 500:d.progress[i]=1.
	d.cleared=500
	R.record(d,9)
	q.open("gates")
	var before:=_economy()
	await _capture(order,"again")
	_check(_economy()==before,"Чтение не изменило ни партию, ни визиты")
	_check(game.save_game(),"Запись "+order)

func _go()->void:
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	var resume:=OS.get_cmdline_user_args().has("resume")
	var legacy:=OS.get_cmdline_user_args().has("legacy")
	for order in ORDERS:
		if legacy:await _migrate(order)
		else:await _case(order,resume)
	if rendered and not resume and not legacy:
		_check(images["arrivalwords"].get_data()!=images["latewords"].get_data(),"Поздние варианты различимы")
		_check(images["earlywords"].get_data()!=images["arrivalwords"].get_data(),"Ранний вариант различим")
	game.queue_free()
	for j in 5:await process_frame
	print("GATE_MEMORY baseline=",baseline," resume=",resume," legacy=",legacy," frames=",rendered," checks=",checks," changed_words=",updated," errors=",bad)
	quit(1 if bad else 0)
