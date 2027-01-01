extends "res://tests/ui_game.gd"
## Штатные лучи, пауза, дело и сохранения. Начальная расстановка задана
## стендом, проезд и работу с ЛКМ отдельно проверяет chapter_play.gd.
const Ch=preload("res://core/chapter.gd")
const W=Ch.Wire
const Phone=preload("res://story/telephone.gd")
const Air=preload("res://story/channel.gd")
const Dispatch=preload("res://story/line_text.gd")
const DINER=Vector3(0.,0.,-620.)
const POST=Vector3(0.,0.,-1980.)
var args:=OS.get_cmdline_user_args()
var graphic:=false
var saves:=0

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	graphic=DisplayServer.get_name()!="headless"
	if graphic:DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	go.call_deferred()

func _capture(label:String)->void:
	if not graphic:return
	await frames(2)
	RenderingServer.force_draw(false)
	var img:=root.get_texture().get_image()
	check(img.save_jpg(folder+label+".jpg",.94)==OK,"снимок "+label)
	screenshot_count+=1
	for b in ui.buttons:
		check(Rect2(Vector2.ZERO,ui.size).encloses(b[0]),"кнопка за краем "+str(b[1]))

func _tap(what:String,value:Variant)->void:
	await frames(2)
	if graphic:
		RenderingServer.force_draw(false)
		var b:Array=_has(what,value)
		check(not b.is_empty(),"доступно "+what+" "+str(value))
		if not b.is_empty():_click(b[0].get_center())
	else:ui._action(what,value)
	await frames(2)

func _book(idx:int)->void:
	_key(KEY_J)
	await frames(2)
	check(ui.page=="casebook" and ui.case_index==idx,"лист № "+str(idx))

func _pose(stand:Vector3,at:Vector3,kind:="",id:=-1)->void:
	var player=scene.player
	var delta:=at-stand-Vector3.UP*1.619
	player.warp(stand,atan2(-delta.x,-delta.z),atan2(delta.y,Vector2(delta.x,delta.z).length()))
	scene.route.sync(stand,.15,true)
	await physics_frame
	await frames(10)
	player.update_cursor()
	if not kind.is_empty():
		check(not player.cross.is_empty() and player.cross.collider.get_meta("action","")==kind and
			player.cross.collider.get_meta("device_id",-1)==id,"прицел "+kind+" "+str(id)+"  "+scene.prompt())
		print(kind,"  ",id,"   ",scene.prompt())

func _board(id:int)->void:
	if not scene.route.services.has(99):
		await _pose(POST+Vector3(.1,.97,5.91),POST+Vector3(-1.,2.44,5.85))
	var desk=scene.route.services[99].clue
	await _pose(POST+Vector3(.11,.97,5.91),desk.jack_point(id),"patch_jack",id)

func _prepare()->void:
	scene.begin()
	await frames(5)
	for i in [0,6,20,31,65,99]:
		scene.route.mine(i,Vector3(0,2.,-20*i),Vector3.ONE*22.,1.e6,"bot")
		run.car_data(i).open=true
		scene.route.refresh_car(i)
	var v:Dictionary=run.d.chapter
	check(v.helped and v.ribbon and not v.panel and W.whole(v) and W.branch(v),"улик достаточно после автоматизации")
	Ch.finish(run.d,"switch",false)
	Ch.track(run.d,true)
	check(run.d.objective and scene.prefs.opts.hints and run.d.assignment<0 and v.pinned,"обычные подсказки и цель закреплена")
	check(Ch.target(run.d)==31,"ресторан")

func _slot(label:String)->String:
	return "user://deductions/after_"+label+".sav"

func _store(label:String)->void:
	var prev:Dictionary=run.d.chapter.duplicate(true)
	path=_slot(label)
	run.save_path=path
	check(scene.save_game() and scene.begin(true),"запись и чтение "+label)
	check(not run.from_backup and run.d.chapter==prev,"данные на месте "+label)
	saves+=1
	await frames(6)

func _ordinary(i:int,label:String)->void:
	var v:Dictionary=run.d.chapter
	var idx:=2 if i==31 else 3
	check(v.pinned and not ui._answer_visible(idx,v) and ui._line_focus(i,v)<0,"нет метки "+label)
	var words:=" ".join(ui._case_pages()[idx])+" "+Ch.objective(run.d)+" "+str(scene.prompt())
	words+=" "+str(ui.last_msg)+" "+str(scene.chapter.channel.caption)
	words+=" "+Dispatch.way(run.d,Ch.step(run.d))+" "+Dispatch.WAY[Ch.step(run.d)]
	words+=" "+W.describe(v,i)
	for id in ["failed","local","far","tape"]:words+=" "+Air.TITLE[id]+" "+str(Air.LINES[id])
	for direct in ["вторая трубка","столик","второй конец зала","медный звонок","правое гнездо","левой катушк","в первом гнезде"]:
		check(not direct in words.to_lower(),"утечка «"+direct+"» "+label)

func _assist(i:int)->void:
	var idx:=2 if i==31 else 3
	var key:="phone" if i==31 else "contact"
	var prefix:="032-" if i==31 else "100-"
	var marker:=1 if i==31 else 2
	var v:Dictionary=run.d.chapter
	await _book(idx)
	var spent:=float(run.d.elapsed)
	ui._action("case_answer",idx)
	check(v[key+"_hint"]==0 and ui._line_focus(i,v)<0,"нельзя сразу открыть ответ")
	var button:=[]
	if graphic:
		RenderingServer.force_draw(false)
		button=_has("case_help",idx)
		check(_has("case_answer",idx).is_empty(),"на первой ступени нет кнопки ответа")
	await _tap("case_help",idx)
	if graphic and not button.is_empty():
		RenderingServer.force_draw(false)
		var direct_button:Array=_has("case_answer",idx)
		check(not direct_button.is_empty() and not direct_button[0].intersects(button[0]),"другой край страницы")
		_click(button[0].get_center())
	else:ui._action("case_help",idx)
	check(v[key+"_hint"]==1 and ui.page=="casebook" and is_equal_approx(spent,run.d.elapsed),"повторный щелчок не открывает ответ")
	_ordinary(i,"после подсказки")
	await _capture(prefix+"7-question")
	await _tap("case_air",-2)
	await _capture(prefix+"8-clues")
	ui._action("case_answer",idx)
	check(not v[key+"_help"],"в уликах нельзя сработать через закрытую кнопку")
	_key(KEY_ESCAPE)
	if not graphic:await _store(key+"_question")
	v=run.d.chapter
	_ordinary(i,"после чтения сохранения")
	await _book(idx)
	await _tap("case_answer",idx)
	check(v[key+"_hint"]==2 and ui._line_focus(i,v)==marker and ui.page=="casebook","осознанное раскрытие "+key)
	await _capture(prefix+"9-answer")
	scene.prefs.opts.hints=false
	check(ui._answer_visible(idx,v) and ui._line_focus(i,v)<0,"при отключённых подсказках доступен текст")
	if idx==3:await _capture(prefix+"9-text-only")
	scene.prefs.opts.hints=true
	run.d.objective=false
	check(ui._answer_visible(idx,v) and ui._line_focus(i,v)<0,"скрытая цель остаётся скрытой")
	run.d.objective=true
	v.pinned=false
	check(ui._line_focus(i,v)<0,"без закрепления нет метки")
	v.pinned=true
	if graphic:
		RenderingServer.force_draw(false)
		button=_has("case_hide",idx)
	await _tap("case_hide",idx)
	if graphic and not button.is_empty():
		RenderingServer.force_draw(false)
		_click(button[0].get_center())
	check(v[key+"_hint"]==2 and ui._line_focus(i,v)<0,"скрыли ответ "+key)
	_key(KEY_ESCAPE)
	if not graphic:await _store(key+"_hidden")
	check(run.d.chapter[key+"_hint"]==2 and not run.d.chapter[key+"_help"],"скрытие сохраняется")
	await _book(idx)
	await _tap("case_answer",idx)
	_key(KEY_ESCAPE)
	if not graphic:await _store(key+"_answer")
	check(ui._line_focus(i,run.d.chapter)==marker,"явная метка на месте "+key)
	await _capture(prefix+"10-guided")

func _watch(id:String)->void:
	_key(KEY_E)
	check(scene.chapter.cinematic and scene.chapter.f.get("id","")==id,"начало "+id)
	if not scene.chapter.cinematic:return
	await frames(4)
	scene.menu_command("skip")
	await frames(5)
	check(not scene.chapter.cinematic and Ch.watched(run.d.chapter,id),"завершение "+id)

func _attempts()->void:
	var near:=DINER+Vector3(.1,.956,5.92)
	await _pose(near,DINER+Phone.NEAR,"handset",0)
	check(scene.player.hands.inspect_item and not scene.player.hands.clear_sight,"отвод у пульта не действует на телефоне")
	_ordinary(31,"до попытки")
	await _capture("032-1-live")
	_key(KEY_E)
	await frames(19)
	check(run.d.chapter.near and not run.d.chapter.answer,"не та линия")
	_ordinary(31,"после попытки")
	await _capture("032-2-miss")
	await _pose(DINER+Vector3(.04,.97,5.08),DINER+Vector3(0.,2.05,-6.99))
	await _capture("032-3-hall")
	await _book(2)
	print("После гудка № 032   ",ui._case_pages()[2][-1])
	await _capture("032-4-book")
	await _tap("case_air",-2)
	await _capture("032-5-evidence")
	_key(KEY_ESCAPE)
	await _store("phone")
	var v:Dictionary=run.d.chapter
	check(v.near and not v.phone_help,"попытка без запроса помощи")
	await _pose(near,DINER+Phone.NEAR,"handset",0)
	await frames(204)
	_key(KEY_E)
	await frames(5)
	print("Повтор № 032   ",ui.last_msg,"   ",scene.chapter.channel.caption)
	_ordinary(31,"повтор после загрузки")
	await _capture("032-6-repeat")
	await _assist(31)
	var far_area=scene.route.services[31].clue.phones[1].to_global(Vector3(.289,.054,.096))
	await _pose(DINER+Vector3(.09,.97,-5.95),far_area,"handset",1)
	await _capture("032-11-tag")
	await _pose(DINER+Vector3(.09,.97,-5.95),DINER+Phone.FAR,"handset",1)
	await _watch("phone")
	v=run.d.chapter
	check(v.answer and not v.exchange and Ch.target(run.d)==99,"питание узловой почты")
	check(ui._line_focus(31,v)<0 and v.contact_hint==0,"ступени независимы")
	# Не снимаем в переходной паузе после разговора.
	v.reaction=.0
	Ch.dismiss(v,["complete"])
	await _board(0)
	_ordinary(99,"до попытки")
	check(scene.player.hands.clear_sight,"обзор и отвод на пульте")
	await _capture("100-1-live")
	_key(KEY_E)
	check(v.misses==0 and not v.exchange,"гнездо без метки не даёт хода и не считается ошибкой")
	await _board(2)
	_key(KEY_E)
	await frames(8)
	await _board(0)
	var cash:float=run.d.money
	var mass:float=run.d.mined
	_key(KEY_E)
	await frames(19)
	check(v.misses==1 and not v.exchange and not v.contact_help,"не та линия на коммутаторе")
	_ordinary(99,"после запуска")
	var desk=scene.route.services[99].clue.console
	check(desk.fault.visible and not desk.plugs[0].visible and not desk.plugs[1].visible,"единственная лампа общая")
	print("Ответ № 100   ",scene.chapter.channel.caption)
	await _capture("100-2-miss")
	await _pose(POST+Vector3(.0,.97,2.77),POST+Vector3(-1.,2.44,5.85))
	await _capture("100-3-hall")
	await _book(3)
	print("После гудка № 100   ",ui._case_pages()[3][-1])
	await _capture("100-4-book")
	_key(KEY_ESCAPE)
	await _store("contact")
	await _board(3)
	_key(KEY_E)
	await frames(8)
	v=run.d.chapter
	check(v.tape_mark==1 and v.receiver==-1,"переставили клавишу")
	await _capture("100-5-mark")
	await _board(1)
	_key(KEY_E)
	await frames(6)
	check(v.misses==2 and not v.exchange and not Ch.may_start(run.d),"верная линия и неверная метка")
	_ordinary(99,"ещё одна попытка")
	await _capture("100-6-mark-miss")
	if not graphic:
		await _board(0)
		_key(KEY_E)
		check(v.misses==3 and not v.exchange,"неверны обе части")
		_ordinary(99,"обе части неверны")
	check(run.d.money==cash and is_equal_approx(mass,run.d.mined),"касса и масса после двух ошибок")
	await _assist(99)
	await _board(2)
	_key(KEY_E)
	await frames(9)
	v=run.d.chapter
	check(v.tape_mark==W.CALL_MARK and ui._line_focus(99,v)==1,"ответ перевёл указатель на гнездо")
	await _capture("100-11-guided")
	await _board(1)
	await _watch("exchange")
	check(v.exchange and ui._line_focus(99,v)<0 and Ch.step(run.d)==3 and not Ch.may_start(run.d),"прохождение с помощью")
	if not graphic:await _store("both")

func _earlier()->void:
	# Обратный порядок. Первый взгляд на обе головоломки ещё до щитка
	# и подачи питания. Вторая ветка через теплицу, без подсказок.
	scene.begin()
	await frames(5)
	for i in [99,31,0]:
		scene.route.mine(i,Vector3(0,2.,-20*i),Vector3.ONE*22.,1.e6,"bot")
		run.car_data(i).open=true
		scene.route.refresh_car(i)
	var v:Dictionary=run.d.chapter
	await _board(2)
	_key(KEY_E)
	check(not v.answer and not v.exchange and v.tape_mark==W.CALL_MARK,"поиск на обесточенной почте")
	await _board(1)
	_key(KEY_E)
	check(v.misses==0 and not scene.chapter.cinematic,"раннее подключение")
	await _store("early")
	await _pose(DINER+Vector3(.09,.97,-5.95),DINER+Phone.FAR,"handset",1)
	_key(KEY_E)
	v=run.d.chapter
	check(v.visited and not v.answer and not v.near and not scene.chapter.cinematic,"ранний визит в ресторан")
	Ch.finish(run.d,"switch",false)
	for i in [52,20,6]:
		scene.route.mine(i,Vector3(0,2.,-20*i),Vector3.ONE*22.,1.e6,"bot")
		check(v.trace.get(i,false),"оттиск от бригады № %03d"%(i+1))
	check(Ch.target(run.d)==31 and v.tape_mark==W.CALL_MARK,"обратный порядок улик")
	await _watch("phone")
	check(Ch.target(run.d)==99 and W.heat(v),"питание через оранжерею")
	await _board(1)
	await _watch("exchange")
	check(v.phone_hint==0 and v.contact_hint==0 and not v.near and v.misses==0,"прохождение без подсказок и ошибок")
	await _store("unassisted")

func _optional()->void:
	# Нельзя заставлять ошибаться ради доступности подсказки.
	# Моделируем уже переданные по рации улики, без телепорта к пульту.
	scene.begin()
	Ch.note_edge(run.d,true)
	for i in [20,6,65]:Ch.expose(run.d,i,"bot")
	Ch.finish(run.d,"switch",false)
	var v:Dictionary=run.d.chapter
	for pair in [[2,31],[3,99]]:
		var idx:int=pair[0]
		if idx==3:Ch.finish(run.d,"phone",false)
		var place:Vector3=scene.player.position
		await _book(idx)
		await _tap("case_help",idx)
		check(ui._line_focus(pair[1],v)<0,"вопрос до попытки № "+str(idx))
		await _tap("case_answer",idx)
		check(ui._line_focus(pair[1],v)>=0 and scene.player.position==place,"добровольная помощь до визита")
		_key(KEY_ESCAPE)
	check(not v.near and v.misses==0 and not v.exchange,"помощь ничего не решает за игрока")

func _migration()->void:
	var past:Dictionary=run.d.chapter.duplicate(true)
	for field in ["tape_mark","phone_hint","contact_hint"]:past.erase(field)
	past.exchange=false
	past.film={"id":"exchange","shot":0,"time":.1,"dial":false,"fast":false,"replay":false}
	var old_scene:Dictionary={"chapter":past,"won":false}
	check(Ch.valid(past),"ранее начатая сцена допустима")
	Ch.migrate(old_scene,false)
	check(past.tape_mark==W.CALL_MARK and past.film.id=="exchange" and Ch.valid(past),"ранее начатая запись не сбрасывается")
	for key in ["phone","contact"]:
		var old:Dictionary=Ch.fresh()
		for added in ["phone_hint","contact_hint","tape_mark"]:old.erase(added)
		old[key+"_help"]=true
		old.near=true
		old.misses=1
		check(Ch.valid(old),"старый указатель допустим")
		Ch.migrate({"chapter":old,"won":false},false)
		check(Ch.valid(old) and old[key+"_hint"]==1 and not old[key+"_help"],"старый указатель не раскрывает ответ")
		var file:String="user://deductions/before_"+key+".sav"
		if FileAccess.file_exists(file):
			var source:=FileAccess.open(file,FileAccess.READ)
			source.seek(4)
			var original:Dictionary=source.get_var(false).chapter
			source.close()
			check(not original.has("phone_hint") and not original.has("tape_mark"),"открываем исходное состояние до добавления полей")
			run.save_path=file
			check(scene.begin(true) and not run.from_backup,"исходная партия 1.4 "+key)
			saves+=1
			await frames(5)
			var v:Dictionary=run.d.chapter
			check(v.phone_hint==0 and v.contact_hint==0 and v.tape_mark==0,"попытка из 1.4 не открыла помощь")
			check(v.near==original.near and v.misses==original.misses and v.trace==original.trace,"память попыток и улики сохранены")
			_ordinary(31 if key=="phone" else 99,"из партии 1.4")
			print("Реальная миграция 1.4   ",key,"   ",v.near,"   ",v.misses)
			run.save_path=_slot("play")
	for pair in [["tape_mark",3],["phone_hint",true],["contact_hint",-1],["contact_help",true]]:
		var damaged:Dictionary=Ch.fresh()
		damaged[pair[0]]=pair[1]
		check(not Ch.valid(damaged),"проверка границ "+str(pair))

func _tool_views()->void:
	Ch.finish(run.d,"phone",false)
	var v:Dictionary=run.d.chapter
	v.reaction=.0
	Ch.dismiss(v,["complete"])
	await _board(2)
	_key(KEY_E)
	for id in C.TOOLS.size():
		if not id in run.d.tools:run.d.tools.append(id)
		run.d.tool=id
		scene.player.hands.equip(id,true)
		await frames(32)
		var hands=scene.player.hands
		check(hands.inspect_item and hands.clear_sight and hands._side_rest>.98,"обзор с предметом "+str(id))
		if id in [0,1,2,4,6,8,9]:
			await _capture("tool-"+str(id))
		print("Предмет ",id,"   ",C.TOOLS[id][0],"   %.3f"%hands._side_rest)
	await _board(0)
	await _capture("tool-socket")
	await _pose(POST+Vector3(.11,.97,5.91),POST+Vector3(1.,2.,6.))
	await frames(27)
	check(not scene.player.hands.clear_sight and scene.player.hands._side_rest<.01,"вернул инструмент")

func _replay()->void:
	# Тот же коммутатор в отдельной сцене при воспроизведении.
	# Контрольные планы без перемещения камеры вручную.
	folder="res://.cache/logic150/replay/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	Ch.finish(run.d,"phone",false)
	run.d.chapter.tape_mark=W.CALL_MARK
	run.d.chapter.receiver=1
	Ch.finish(run.d,"exchange",false)
	scene.set_process(false)
	var m=scene.chapter
	m.start("exchange",true)
	check(m.cinematic and m.screen.get_world_3d()!=scene.route.get_world_3d(),"повтор в отдельном мире")
	if not m.cinematic:return
	for shot in ["patch","spool","vu","coast"]:
		m._take(Ch.Cuts.FILMS.exchange.find(shot),Ch.Cuts.TIME[shot]*.47)
		for j in 5:
			m.update(.0)
			await process_frame
		check(m.stage.deck.chosen[0].visible and not m.stage.deck.chosen[1].visible,"положение клавиши в "+shot)
		check(m.stage.deck.selectors[0].rotation.is_zero_approx(),"метка не вращается вместе с втулкой")
		await _capture(shot)
	m.reset()

func go():
	seed(16816)
	var variant:="tools" if "tools" in args else ("replay" if "replay" in args else "after")
	folder="res://.cache/logic150/"+variant+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://deductions/"))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	run.save_path=_slot("play")
	scene.prefs.save_path="user://deductions/logic.cfg"
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	print("Проверка  ",variant,"   ",DisplayServer.get_name(),"   ",OS.get_user_data_dir())
	await _prepare()
	if "tools" in args:await _tool_views()
	if "replay" in args:await _replay()
	if "tools" not in args and "replay" not in args:
		await _attempts()
		if not graphic:
			await _earlier()
			await _migration()
			await _optional()
	scene.queue_free()
	await frames(8)
	print("Проверок ",good,"   загрузок ",saves,"   снимков ",screenshot_count,"   ошибок ",bad)
	quit(0 if bad==0 else 1)
