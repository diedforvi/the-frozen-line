extends "res://tests/ui_game.gd"
## Живые кнопки, назначенные клавиши и штатное сохранение. Во вступлении
## и повторе не задаём ни положение камеры, ни время, ни этапы дела.
const Cuts=preload("res://story/sequence.gd")
const Ch=preload("res://core/chapter.gd")
var m
var args:=OS.get_cmdline_user_args()
var filmed:={}
var seen:={}
var graphic:=false
var taps:=0
var cursor:=0.
var previous:=0.
var gaps:=0

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	graphic=DisplayServer.get_name()!="headless"
	if graphic:DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	go.call_deferred()

func _setup(key:String):
	Engine.max_fps=0
	folder="res://.cache/"+("logic150" if "logic150" in args else "contact150")+"/views/"+key+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	m=scene.chapter
	path="user://chapter_"+key+".sav"
	run.save_path=path
	scene.prefs.save_path="user://chapter_"+key+".cfg"
	scene.prefs.defaults()
	scene.prefs.opts.autosave=true
	ui.file_found=false
	ui.resume={}

func button(k:int,state:bool):
	var e=InputEventKey.new()
	e.physical_keycode=k as Key
	e.keycode=k as Key
	e.pressed=state
	scene._input(e)
	taps+=1

func see(title:String,n:int=2):
	if graphic:await snap(title,n)
	else:await frames(n)

func _test_save(tag:String):
	var f:Dictionary=m.f.duplicate(true)
	var stamp:float=run.d.elapsed
	var cash:float=run.d.money
	var mined:float=run.d.mined
	var pose:Vector3=scene.player.position
	var prev:Dictionary=run.d.chapter.duplicate(true)
	var inv:Array=run.d.tools.duplicate()
	_key(KEY_F5)
	check(m.saved>0.,tag+" F5")
	check(scene.begin(true),tag+" чтение")
	await frames(9)
	check(m.cinematic and m.paused and m.loaded and ui.page=="episode",tag+" восстановление на паузе")
	check(m.f==f and m.f==run.d.chapter.film and is_equal_approx(m.now,f.time),tag+" момент")
	check(prev==run.d.chapter,tag+" порядок реплик и улик")
	check(is_equal_approx(stamp,run.d.elapsed),tag+" время")
	check(mined==run.d.mined and cash==run.d.money and inv==run.d.tools,tag+" объём и касса")
	check(pose.is_equal_approx(scene.player.position),tag+" место игрока")
	await see(tag)
	print("Загрузка ",tag,"   ",m.shot,"   %.3f"%m.now,"   ",ui.page)
	_key(KEY_ESCAPE)
	await frames(2)

func _from_menu():
	await frames(12)
	await action("new")
	if ui.page=="confirm":await action("restart")
	check(scene.playing and ui.page=="episode" and m.cinematic,"началась постановка")
	check(m.shot=="hood" and not run.d.chapter.introduced and run.d.elapsed==0.,"переезд и остановка часов")
	print("Начало ",m.shot,"   ",ui.size,"   ",root.size)

func _end_run():
	scene.queue_free()
	await frames(8)
	print("Щелчков ",clicks,"   снимков ",screenshot_count,"   проверок ",good,"   ошибок ",bad)
	quit(0 if bad==0 else 1)

func _wait(threshold:float,until_shot:String="",record:bool=false,n:int=16000):
	var last:=""
	for j in n:
		if not m.cinematic or (m.shot==until_shot and m.now>=threshold):return
		if m.shot!=last:
			last=m.shot
			seen[last]=true
			print("Кадр ",last,"   ",j,"   ",run.d.elapsed)
		if record and not filmed.has(last) and m.now>m.end_time*.55:
			filmed[last]=true
			await see("clip_"+last,1)
		if not m.caption.is_empty():check(m.now>=m.caption[0] and m.now<=m.caption[1],"субтитры")
		await process_frame
	check(false,"нет перехода к "+until_shot)

func go():
	_setup("flow"+str(root.size.y))
	await _from_menu()
	if not m.cinematic:
		await _end_run()
		return
	await frames(22)
	_key(KEY_SPACE)
	await frames(3)
	check(m.cinematic and not m.skip_down,"короткий пробел не пропускает")
	_key(KEY_B)
	check(ui.page=="episode","горячие клавиши не перебивают вступление")
	await _wait(.9,"glass",true,1250)
	_key(KEY_ESCAPE)
	var frozen_at:float=m.now
	await frames(19)
	check(m.now==frozen_at and run.d.elapsed==.0 and m.paused,"пауза и часы")
	await action("save")
	# Полностью выходим в главное меню, заново находим сохранение.
	await action("home")
	check(not scene.playing and ui.page=="title","выход")
	await action("load")
	await frames(11)
	check(scene.playing and ui.page=="episode" and m.paused and m.shot=="glass" and m.now==frozen_at,"возврат через титульный экран")
	if not m.cinematic:
		await _end_run()
		return
	await action("again")
	check(m.shot=="hood" and m.now<.25 and not m.paused,"сначала")
	button(KEY_SPACE,true)
	await frames(39)
	button(KEY_SPACE,false)
	await frames(3)
	check(not m.cinematic and ui.page=="" and run.d.chapter.introduced,"удержание пропускает вступление")
	check(run.d.chapter.skipped==["intro"] and not run.d.chapter.panel and run.d.money==.0,"нет подарка за пропуск")
	await frames(28)
	await see("after_skip")
	_key(KEY_J)
	await see("journal")
	check(ui.page=="casebook" and ui._case_pages().size()==1,"первая страница без будущих сведений")
	check(_has("watch","switch").is_empty(),"неизвестную сцену не показываем")
	var stored:=run.d.chapter.duplicate(true) as Dictionary
	var notebook_time:float=run.d.elapsed
	await action("case_note")
	await _wait(4.8,"boxes",false,500)
	await frames(19)
	check(m.studying() and m.sound.muted and m.now==m.PAPER_AT,"одна записка вне показа вступления")
	await _test_save("held_note")
	check(m.studying() and m.sound.muted,"чтение не прерывается после загрузки")
	await see("fold")
	await action("paper")
	check(ui.page=="casebook" and run.d.chapter==stored and notebook_time==run.d.elapsed,"закрыли записку без последствий")
	await action("case_pin")
	check(not run.d.chapter.pinned,"убрать из поля зрения")
	await action("case_pin")
	check(ui.page=="" and run.d.chapter.pinned,"следить")
	_key(KEY_J)
	await action("tab","orders")
	await action("order_track",0)
	check(ui.page=="" and run.d.assignment==0,"закреплён наряд")
	_key(KEY_J)
	await frames(4)
	check(ui.page=="orders","журнал открывается на наряде")
	await action("tab","casebook")
	await action("case_pin")
	check(ui.page=="" and run.d.assignment<0 and run.d.chapter.resume_order==0,"дело вместо подсказки наряда")
	check(scene.save_game() and scene.begin(true),"запись с отложенным нарядом")
	await frames(12)
	_key(KEY_J)
	await frames(3)
	check(ui.page=="casebook" and run.d.chapter.resume_order==0,"дело после загрузки при активном наряде")
	await action("case_pin")
	check(run.d.assignment==0 and not run.d.chapter.pinned,"наряд вернулся на экран")
	await action("case_pin")
	_key(KEY_J)
	var current:Dictionary=run.d.chapter.duplicate(true)
	var cash:=run.d.money as float
	var clock:=run.d.elapsed as float
	await action("watch","intro")
	check(m.cinematic and m.f.replay,"повтор")
	await _wait(.125,"boxes",true)
	await see("take_note")
	check(not _has("paper").is_empty() and not ui.caption_area.intersects(_has("paper")[0]),"действие отдельно от субтитров")
	_key(scene.prefs.keys.interact)
	await _wait(4.8,"boxes",true,500)
	await frames(22)
	check(m.studying() and m.now==m.PAPER_AT,"осмотр в фильме")
	_key(scene.prefs.keys.interact)
	await _wait(3.64,"dial",true)
	if m.cinematic:
		await _test_save("replay_dial")
		check(m.f.replay and not m.frozen,"продолжение повтора без ручного выбора")
		await _wait(.0,"",true,3800)
	check(ui.page=="casebook" and current==run.d.chapter,"повтор не меняет отметок")
	check(run.d.money==cash and run.d.elapsed==clock,"игра не идёт в повторе")
	check(seen.size()==Cuts.FILMS.intro.size(),"все планы вступления")
	await action("watch","intro")
	await action("skip")
	check(ui.page=="casebook" and current==run.d.chapter,"выход из повтора")
	_key(KEY_J)
	await frames(2)
	check(ui.page=="","возврат по назначенному журналу")
	_key(KEY_B)
	await frames(2)
	check(ui.page=="tools","снова работает депо")
	_key(KEY_B)
	await frames(5)
	check(ui.page=="","игра после депо")
	await _end_run()
