extends "res://tests/halts_run.gd"
## Читаем расписание, план и путёвку из разных точек двора № 149.
## После запуска с -- resume проверяем каждый промежуточный слот.
const CHOICES:=["Канатка, вокзал","Вокзал, канатка","Ещё один круг к канатке"]
var mismatches:=0

func _go()->void:
	var isolated:=OS.get_user_data_dir().replace("\\","/")
	if not "/.cache/" in isolated:
		printerr("Требуется отдельный тестовый профиль в .cache")
		quit(2)
		return
	resume=args.has("resume")
	profile="user://bus_notes/"
	folder=profile+("resume/" if resume else "first/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.configure()
	for first in ["timetable","map"]:
		await _route(first)
		if failures:break
	print("BUS_NOTES resume=",resume," input=",count," checks=",checks," setup_errors=",failures," note_errors=",mismatches)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures+mismatches else 0)

func _route(first:String)->void:
	var second:="timetable" if first=="map" else "map"
	if not resume:
		run.save_path=profile+first+"-start.sav"
		if not expect(game.begin(false),"Начало поездки"):return
		game.travel(H.SPOTS[2],-1,true)
		await step(5)
		_bind()
	for index in 5:
		var path:=profile+"%s-%d.sav"%[first,index]
		if resume:
			run.save_path=path
			if not expect(game.begin(true) and not run.from_backup,"Чтение "+path):return
			await step(5)
			_bind()
		else:
			if index in [0,2]:await open(first if index==0 else second)
			else:
				await open("bus")
				if index>=3:await answer("turn_bus")
			await answer("leave")
			if failures:return
			run.save_path=path
			if not expect(game.save_game(),"Запись "+path):return
		var timetable:=first=="timetable" or index>=2
		var map_seen:=first=="map" or index>=2
		var route:=maxi(0,index-2) if index>=1 else -1
		await _card("%s-%d"%[first,index],timetable,map_seen,route)
	if failures:return
	await open("bus")
	await answer("turn_bus")
	await answer("leave")
	await _card(first+"-changed",true,true,0)
	await open("bus")
	await answer("turn_bus")
	await answer("send_bus")
	await answer("leave")
	await _card(first+"-done",true,true,1,true)
	game.travel(H.SPOTS[4],-1,true)
	await step(6)
	game.travel(H.SPOTS[2],-1,true)
	await step(6)
	_bind()
	await open("raya")
	await answer("leave")
	await _card(first+"-return",true,true,1,true)

func _card(label:String,timetable:bool,map_seen:bool,route:int,done:=false)->void:
	press("map")
	await step(2)
	var ui=game.ui
	if not expect(ui.page=="map","Карта"):return
	if ui.group!=4 and render:
		await process_frame
		await RenderingServer.frame_post_draw
		var clicked:=false
		for button in ui.buttons:
			if button[1]=="station_tab" and button[2]==8:
				var click:=InputEventMouseButton.new()
				click.button_index=MOUSE_BUTTON_LEFT
				click.position=button[0].get_center()
				click.pressed=true
				game._input(click)
				click.pressed=false
				game._input(click)
				clicked=true
				break
		if not expect(clicked,"Кнопка вкладки станций"):return
	elif ui.group!=4:ui._action("station_tab",8)
	_key(KEY_UP)
	if not expect(ui.stop_index==1,"Предыдущая карточка стрелкой вверх"):return
	_key(KEY_DOWN)
	if not expect(ui.group==4 and ui.stop_index==2,"Карточка Ольховой"):return
	var before:Array=[halt.state.duplicate(true),run.d.money,run.d.ledger.duplicate(true)]
	var note:=H.journal(run.d,2)
	var correct:=true
	for stamp in ["18:06","18:08","18:12","18:19"]:
		if note.contains(stamp)!=timetable:correct=false
	if note.contains("Между ними 4 мин")!=map_seen:correct=false
	if note.contains("Пробую рейс")!=(route>=0 and not done):correct=false
	if note.contains("Утвердил рейс")!=done:correct=false
	if route>=0 and not note.contains(CHOICES[route]):correct=false
	if note.contains("18:18") or halt.state.done!=done or halt.state.help>0:correct=false
	if not correct:
		mismatches+=1
		print("Запись ",label," · ",note.replace("\n"," / "))
	checks+=1
	if render:
		var line_count:int=ui.paragraph(note,485.,18,ui.heavy).size()
		expect(218.+(line_count-1)*21.<362.,"Запись помещается выше разделителя")
		await shot(label)
	expect(before==[halt.state,run.d.money,run.d.ledger],"Просмотр сохраняет состояние")
	press("map")
	await step(2)
