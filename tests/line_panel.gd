extends "res://tests/ui_game.gd"
## Полное прохождение планшета кликами по отрисованным кнопкам. Использует
## копию старого сохранения после почты или локальный стенд. Не трогает
## профиль запуска и не сохраняет видеоряды.
const W=preload("res://core/line_work.gd")
const R=W.R
var q
var args=OS.get_cmdline_user_args()
var counter:=0
var paused_at:=.0
var failed:=""
var before:={}
var keys_seen:={}
var stats:=[]
var reopens:=0

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	go.call_deferred()

func _setup():
	Engine.max_fps=0
	folder="user://snaps/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	q=scene.dispatch
	scene.prefs.save_path="user://board.cfg"
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	if "bind" in args:scene.prefs.assign("dispatch",KEY_P)
	path="user://table.sav"
	if "earlier" in args:
		run.save_path="user://earlier/exchange.sav"
		check(scene.begin(true) and not run.from_backup,"основа 1.4")
	else:
		scene.begin(false)
		var d:Dictionary=run.d
		var v:Dictionary=d.chapter
		v.ribbon=true
		v.trace={6:true,20:true,52:true}
		v.receiver=1
		v.tape_mark=2
		for action in ["switch","phone","exchange"]:S.Chapter.finish(d,action,true)
		for i in R.PARTS:
			for car in i:R.collect(d,car,true,true)
	run.save_path=path

func key()->void:
	_key(scene.prefs.keys.dispatch)
	await frames(2)

func capture(name:String,force:=false):
	await frames(2)
	if name in keys_seen:return
	keys_seen[name]=true
	var area:=Rect2(Vector2.ZERO,ui.size)
	for j in ui.buttons:
		check(area.encloses(j[0]),"кнопка за краем "+name+str(j[1])+str(j[0]))
	if not force and "all" not in args and name not in ["call","clock","tracing","telegraph","manifest","beam","horn","gates","archive"]:return
	if "nosnap" in args:return
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	check(pic.save_jpg(folder+name+".jpg",.91)==OK,"кадр "+name)
	screenshot_count+=1

func act(name:String,p:Variant=null)->void:
	await frames()
	if bad>0:return
	var item:Array=_has("line_"+name,p)
	check(not item.is_empty(),"пропущено "+name+" "+str(p)+" "+q.mode+"/"+q.kind())
	if item.is_empty():return
	_click(item[0].get_center())
	await frames(2)

func _load()->void:
	var old:Dictionary=q.state().duplicate(true)
	var mode:String=q.mode
	var kind:String=q.kind()
	var money:float=run.d.money
	var gained:float=run.d.mined
	check(scene.save_game(),"запись в открытом состоянии")
	check(scene.begin(true) and not run.from_backup,"загрузка из работы")
	await frames()
	check(q.mode==mode and q.kind()==kind,"восстановить режим")
	check(run.d.money==money and run.d.mined==gained,"масса и касса")
	var r:Dictionary=q.state()
	for k in ["first","posts","side","visits","rescue","board","done","call_done","doors","held","base"]:
		check(r[k]==old[k],"сохранено поле "+k)
	reopens+=1

func _one()->void:
	var kind:String=q.kind()
	var moves:=[]
	var choices:=[]
	await capture(kind)
	if kind in ["clock","tracing","telegraph","manifest","beam","reverse","knock","jack","join","horn","kettle","bolts","edge","rewind"]:
		var id:int=W.stage(q.model)
		var old:int=q.help()
		await act("next")
		check(q.kind()==kind and q.message!="" and q.help()==old,"ошибка без решения "+kind)
		check(q.state().mistakes.get(id,0)==1,"первый промах записан")
		if kind=="clock":
			await act("pick",1)
			await act("next")
			check(q.kind()==kind and "штора" in q.message and not "14" in q.message and q.help()==old,"совпадения часов недостаточно")
			await capture("shade")
		if "tips" in args:
			for level in 3:
				await act("help",level)
				check(q.help()==level+1,"только по запросу "+kind)
		if kind=="tracing":
			await act("move",-1)
			await _load()
			await act("move",1)
	match kind:
		"clock":choices=[2]
		"tracing":moves=[-1,-1,2]
		"telegraph":choices=[0,1,1,0,1]
		"manifest":choices=[1,7]
		"feed":choices=[1 if "right" in args else 0]
		"beam":choices=[6]
		"reverse":choices=[2]
		"knock":choices=[0,0,0]
		"jack":choices=[2]
		"join":choices=[0,2]
		"horn":moves=[1,1,1]
		"kettle":moves=[-1,-1]
		"bolts":moves=[1,-2,-2]
		"years":
			await act("pick",q.state().posts.find(235))
			await capture("insert")
		"edge":moves=[1,1,1,1]
		"rewind":moves=[-1,-1,-1,-1,-1]
	if kind in ["telegraph","horn","kettle"]:await act("audio")
	for c in choices:await act("pick",c)
	for c in moves:await act("move",c)
	if kind in ["receipt","join","kettle","rewind"]:await _load()
	await act("next")
	check(q.kind()!=kind,"действие "+kind+" "+q.message)

func go()->void:
	_setup()
	await frames()
	await key()
	if q.mode=="call":
		await capture("old_visit",true)
		await act("start")
	if q.mode!="solve":
		check(false,"нет работы после загрузки")
		quit(2)
		return
	await act("archive")
	await capture("archive")
	await act("call")
	await capture("call")
	await act("start")
	paused_at=run.d.elapsed
	var money:float=run.d.money
	for task in range(3,10):
		if bad:break
		if ui.page=="":await key()
		if q.mode=="call":await act("start")
		check(q.mode=="solve" and q.task==task,"шаг %d"%task)
		for j in range(20):
			if bad or q.mode!="solve":break
			await _one()
		if bad:break
		check(q.mode=="result" and R.step(run.d)==task+1,"выход на следующий участок "+str(task))
		check(paused_at==run.d.elapsed and money==run.d.money,"пауза и отсутствие выплат")
		if task==3:await capture("result",true)
		if task==5:await _load()
		await act("close")
		await frames()
		paused_at=run.d.elapsed
		money=run.d.money
	if not bad:
		# Указание готовности первого привода и послепусковой просмотр —
		# стенд. Реальный контакт и пуск проверены в сквозном маршруте.
		q.state().drive=true
		await key()
		await capture("gates")
		await act("drive")
		await frames(59)
		check(q.mode=="rescued" and q.state().doors,"открытие ворот")
		await _load()
		await act("close")
		run.d.won=true
		q.open("last")
		for i in 12:
			if bad or ui.page!="line":break
			await _one()
		check(ui.page=="victory" and q.state().credits,"титры")
		scene.menu_command("back")
		await frames(3)
		check(ui.page=="","возврат на линию")
	print("ПУЛЬТ   ",good," проверок   ",bad," ошибок   ",clicks," нажатий   ",reopens," загрузок   ",screenshot_count," кадров   ",ui.size)
	scene.queue_free()
	await frames(4)
	quit(1 if bad else 0)
