extends "res://tests/halts_run.gd"
## Запуск с окном, затем второй процесс с -- resume того же размера.
## Меню и рисунки настоящие. Позиции во дворах и уже найденные снимки заданы.
const SUBJECTS:=[
	[2,"timetable","timetable"],[2,"map","map"],[2,"bus","bus"],
	[3,"winch","winch"],[3,"cradle","cradle"],[3,"cradle","photo"],
	[4,"feed","feed"],[4,"tins","tins"],[5,"photos","photos"],
	[5,"panorama","panorama"],[6,"vents","vents"],[7,"buoys","buoys"],[7,"lens","lens"]]
var interface
var case_count:=0
var zoom_values:=[]
var top_image:Image

func _go()->void:
	if not render or not "/.cache/" in OS.get_user_data_dir():
		printerr("Требуется окно с отдельным профилем внутри .cache")
		quit(2)
		return
	resume=args.has("resume")
	profile="user://read_instruments/%dx%d/"%[root.size.x,root.size.y]
	folder=profile
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(profile))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	interface=game.ui
	game.prefs.defaults()
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.opts.autosave=false
	game.prefs.opts.music=0.
	game.prefs.opts.motion=false
	game.prefs.opts.fullscreen=false
	game.configure()
	run.save_path=profile+"field.sav"
	if resume:
		_resume()
	else:
		expect(game.begin(),"Начало")
		for subject in SUBJECTS:
			if failures:break
			await _instrument(subject)
		if not failures:await _papers()
		if not failures:await _prepare_save()
	print("READ_INSTRUMENTS resume=",resume," mode=",root.size," visits=",case_count," zoom=",zoom_values," checks=",checks," errors=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _key_click(k:int)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=k
	event.keycode=k
	event.pressed=true
	game._input(event)
	event.pressed=false
	game._input(event)

func _picture()->Image:
	interface.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _instrument(subject:Array)->void:
	if interface.page!="":game.close_menu()
	var zone:int=subject[0]
	game.travel(H.SPOTS[zone],-1,true)
	await step(4)
	_bind()
	if subject[2]=="photo":halt.state.done=true
	if subject[2]=="panorama":
		halt.state.done=true
		halt.state.aligned=true
		halt.state.returned=true
	await open(subject[1])
	if not expect(game.route.local.card.get("extra","")==subject[2],"Вкладка "+str(subject)):return
	await _both_sizes(subject[2])
	case_count+=1

func _both_sizes(key:String)->void:
	for scale in [1.,1.35]:
		game.prefs.opts.caption_scale=scale
		var frame:Image=await _picture()
		var card:Dictionary=game.route.local.card.duplicate(true)
		var original:Array=[run.d.money,run.d.ledger.duplicate(true),run.d.halts.duplicate(true)]
		expect(not interface.reading_item,"Обычный размер "+key)
		var inspect_found:=false
		for row in interface.buttons:
			if row[1]=="inspect":inspect_found=true
		expect(inspect_found,"Видимая кнопка "+key)
		var picked:int=interface.choice
		_key_click(KEY_0)
		var enlarged:Image=await _picture()
		var mag:float=interface.reading_scale()
		if mag not in zoom_values:zoom_values.append(mag)
		expect(interface.reading_item and interface.reading_scroll==0. and mag>=1.45,"Укрупнение "+key)
		expect(interface.reading_travel()>100.,"Есть место для прокрутки "+key)
		var area:=Rect2i(Vector2i(frame.get_width()*.2,frame.get_height()*.15),Vector2i(frame.get_width()*.6,frame.get_height()*.68))
		expect(hash(frame.get_region(area).get_data())!=hash(enlarged.get_region(area).get_data()),"Крупный вид изменил изображение "+key)
		var tint:=enlarged.get_pixelv(Vector2i(enlarged.get_width()*.5,enlarged.get_height()*.038))
		expect(absf(tint.g-Color(interface.PANEL).g)<.04,"Непрозрачная шапка "+key)
		if scale==1. and key=="timetable":top_image=enlarged
		if scale==1.35 and key=="timetable":
			expect(hash(top_image.get_region(area).get_data())!=hash(enlarged.get_region(area).get_data()),"Шрифт увеличил рисунок")
			expect(absf(zoom_values[1]/zoom_values[0]-1.35)<.001,"Рисунок следует настройке 135%")
		var can_scroll:=false
		for row in interface.buttons:
			expect(row[1] in ["inspect","inspect_scroll","talk_save"],"В просмотре только управление чтением "+key)
			expect(Rect2(Vector2.ZERO,interface.size).encloses(row[0]),"Кнопка в окне "+key)
			if row[1]=="inspect_scroll" and row[2]==1:can_scroll=true
		expect(can_scroll,"Прокрутка также доступна мышью "+key)
		_key_click(KEY_DOWN)
		expect(interface.reading_scroll>0. and interface.choice==picked,"Стрелка прокручивает предмет "+key)
		_key_click(KEY_END)
		var end:Image=await _picture()
		expect(interface.reading_scroll==1. and hash(end.get_region(area).get_data())!=hash(enlarged.get_region(area).get_data()),"Достигнут низ "+key)
		if key in ["timetable","vents","photos","photo","manifest","buoys","handover","parcel"] and scale==1.35:
			enlarged.save_png(profile+key+"_top.png")
			end.save_png(profile+key+"_end.png")
		_key_click(KEY_HOME)
		_key_click(KEY_1)
		expect(interface.reading_item and interface.reading_scroll==0.,"Ответ заблокирован при чтении "+key)
		press("menu")
		expect(interface.page=="dialogue" and not interface.reading_item,"Возврат к командам "+key)
		expect(game.route.local.card==card and interface.choice==picked,"Та же страница и фокус "+key)
		expect([run.d.money,run.d.ledger,run.d.halts]==original,"Осмотр не меняет прогресс "+key)

func _papers()->void:
	game.close_menu()
	game.travel(0,-1,true)
	await step(4)
	var local=game.route.local
	for key in ["manifest","log","plate","line","box0","box1","box2"]:
		local._view("Архив","Иней","", [["Назад","leave"]],key)
		game.open_menu("dialogue")
		await _both_sizes(key)
		if failures:return
		game.close_menu()
		case_count+=1
	# Отдельные формы существующих изображений доступны по ходу игры.
	var job:={"id":run.d.next_id,"cash":90,"pos":game.player.position}
	run.d.next_id+=1
	S.Post.address(run.d,job)
	run.d.events.append(job)
	game._take_event(job.id)
	expect(local.card.extra=="parcel","Открытая посылка")
	await _both_sizes("parcel")
	case_count+=1
	game.close_menu()
	game.travel(H.SPOTS[7],-1,true)
	await step(4)
	_bind()
	await open("arkady")
	await answer("frame")
	expect(local.card.extra=="photo" and halt.state.framed,"Вручённый отпечаток с лупой")
	await _both_sizes("handover")
	case_count+=1
	expect(case_count==22,"Все приборы, документы и метки")

func _prepare_save()->void:
	expect(game.begin(false),"Отдельная партия для сохранения")
	game.travel(H.SPOTS[2],-1,true)
	await step(4)
	_bind()
	await open("bus")
	_key_click(KEY_DOWN)
	_key_click(KEY_0)
	_key_click(KEY_END)
	expect(interface.reading_item and interface.reading_scroll==1.,"Подготовлено состояние чтения")
	var canvas:Image=await _picture()
	var saved_by_click:=false
	game.prefs.bind("save",-MOUSE_BUTTON_LEFT)
	for row in interface.buttons:
		if row[1]=="talk_save":
			var click_event:=InputEventMouseButton.new()
			click_event.button_index=MOUSE_BUTTON_LEFT
			click_event.position=row[0].get_center()
			click_event.pressed=true
			game._input(click_event)
			saved_by_click=true
			break
	expect(saved_by_click and interface.talk_success_until>interface.clock and canvas!=null,"Щелчок по сохранению в крупном виде")
	game.prefs.bind("save",KEY_F5)
	press("save")
	expect(FileAccess.file_exists(run.save_path),"Сохранено в крупном виде")

func _resume()->void:
	if not expect(game.begin(true),"Возврат в другой процесс"):return
	_bind()
	expect(interface.page=="dialogue" and game.route.local.object=="bus","Прибор открыт после загрузки")
	expect(interface.reading_item and interface.reading_scroll==1.,"Масштаб и место чтения возвращены")
	expect(interface.choice==0,"Фокус на первом регуляторе")
	_key_click(KEY_KP_0)
	expect(not interface.reading_item and game.route.local.card.extra=="bus","Возврат к прежней вкладке")
	var previous:int=halt.state.route
	_key_click(KEY_ENTER)
	expect(halt.state.route==(previous+1)%3,"Регулятор выполняет прежнюю команду")
	game.conversation.store(game)
	var note:Dictionary=run.d.conversation.duplicate(true)
	game.close_menu()
	game.conversation.resume(game,note)
	expect(interface.page=="dialogue" and not interface.reading_item,"Прежнее сохранение открывает обычный вид")
	game.close_menu()
	note.sheet="vents"
	note.scroll=.85
	game.conversation.resume(game,note)
	expect(interface.page=="dialogue" and not interface.reading_item and game.route.local.card.extra=="bus","Изменившийся предмет открывается в обычном виде")
	game.close_menu()
	note.sheet="bus"
	note.scroll=INF
	game.conversation.resume(game,note)
	expect(interface.page=="dialogue" and not interface.reading_item and is_finite(interface.reading_scroll),"Некорректная прокрутка отброшена")
