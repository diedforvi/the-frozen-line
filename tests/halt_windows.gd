extends "res://tests/ui_game.gd"
## В окне Godot с --fixed-fps 60. Два запуска с общим тестовым HOME,
## второй с -- resume. Материалы и неполное подключение подготовлены.
## Клавиши, настоящие кнопки и исходные цвета видимых окон проверяются
## в обеих ветвях, включая загрузку посреди протяжки и пересмотра.
const Plate=preload("res://ui/line_table.gd")
const F=preload("res://tests/line_fixture.gd")
const R=S.Chapter.RouteLine
const W=S.Chapter.LineWork
const T=preload("res://story/line_text.gd")
const POSTS:=[0,193,235,20,6,109,126,179,202,249,257,284,343,382,461]
var q
var place:=""
var side:=0
var cells:=0

func _masks()->void:
	var reply:=[0]
	for k in range(26,0,-1):reply.append(R.POSTS[k])
	for n in range(1,28):
		var partial:=reply.slice(0,n)
		for j in 27:
			var mask:=Plate.windows(partial,j)
			if j>=n:
				check(mask==0,"Только крышка")
				continue
			for i in R.POSTS.size():
				check(bool(mask&(1<<i))==(R.POSTS[i] in reply.slice(0,j+1)),"Порядок включения")
	check(Plate.windows(POSTS,1)==(1|(1<<12)),"Два раздельных окна")

func _view(j:int,label:String)->void:
	await action("line_pick",j)
	check(q.kind()=="years" and q.model.x==j,"Положение шкалы")
	if bad:return
	var posts:Array=q.state().posts
	var words:=T.card(q)
	check(str(words).contains("Вот и Заречье")==(j==posts.find(235)),"Вкладыш по месту")
	check(str(words).contains("только дата")==(j>=posts.size()),"Состояние коробки")
	var layout:=preload("res://ui/dispatcher.gd").speech_layout(ui,words,428.)
	check(layout.gap>=layout.tag+6. and layout.last<=428.1,"Размер надписи")
	await snap(str(side)+label)
	if j>=posts.size() or j==posts.find(235):return
	var picture:Image=root.get_texture().get_image()
	var scale:Vector2=Vector2(picture.get_size())/ui.size
	for i in R.POSTS.size():
		var xy:Vector2=(q.clip.position+Vector2(41.+i*27.5,231.))*scale
		var point:=Vector2i(xy)
		var c:=picture.get_pixelv(point)
		var on:bool=c.r>.6 and c.g>.42
		check(on==(R.POSTS[i] in posts.slice(0,j+1)),"Реальный огонь %d в кадре %d"%[i,j])
		cells+=1

func _help()->void:
	check(scene.begin(),"Начало с клавишами")
	var d:Dictionary=run.d
	F.clearances(d)
	var a:Dictionary=d.chapter.line
	a.done=0
	a.call_done=false
	a.board=W.new_board(3,1)
	q.open("solve")
	await action("line_help",0)
	await action("line_help",1)
	var button=_has("line_help",2)
	check(not button.is_empty(),"Отдельное решение")
	if button.is_empty():return
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.double_click=true
	e.position=button[0].get_center()
	scene._input(e)
	e.pressed=false
	scene._input(e)
	await frames(3)
	check(q.help()==2,"Двойной щелчок не открыл ответ")
	await action("line_help",2)
	check(q.help()==3,"Отдельный запрос на решение")

func _start()->void:
	check(scene.begin(),"Стенд")
	var d:Dictionary=run.d
	F.clearances(d)
	var a:Dictionary=d.chapter.line
	a.done=6
	a.board=W.new_board(9,3)
	a.posts=POSTS.duplicate()
	a.first=side
	a.side=2
	q.open("solve")
	await _view(0,"_first")
	await _view(1,"_gap")
	await _view(26,"_closed")
	await _view(2,"_note")
	check(a.posts==POSTS,"Просмотр не досвечивает окна")
	check(scene.save_game(),"Запись открытой коробки")
	await action("line_archive")
	await action("line_note",5)
	await snap(str(side)+"_before")
	await action("line_review",5)
	await action("line_next")
	await action("line_pick",1)
	await action("line_pick",7)
	await action("line_next")
	check(q.replaying and q.kind()=="feed","Запись первого ввода")
	check(_has("line_pick").is_empty(),"В архиве контакты не активны")
	check(q.model.a==side,"Первое включение осталось прежним")
	scene.menu_command("line_pick",1-side)
	check(q.model.a==side,"Подмена команды не влияет на запись")
	await snap(str(side)+"_replay")
	run.save_path=place+"feed%d.sav"%side
	check(scene.save_game(),"Архив с первой рукоятью")
	# Старый сохранённый повтор мог указывать на другой рычаг.
	a.retake.a=1-side
	check(run.write_save(),"Моделируем старую закладку")

func _resume()->void:
	check(scene.begin(true) and not run.from_backup,"Перезапуск у коробки")
	var a:Dictionary=q.state()
	check(q.kind()=="years" and q.model.x==2 and a.posts==POSTS,"Дата и порядок прежние")
	check(a.first==side and a.side==2,"Подключение второй линии не поменяло снимок")
	await _view(1,"_same")
	await action("line_next")
	check(a.posts.size()==27 and a.posts.slice(0,POSTS.size())==POSTS,"Бригада подключила остальные")
	for i in 4:await action("line_move",1)
	await action("line_next")
	await action("line_next")
	check(a.done==7,"Дело обработано")
	if bad:return
	await action("line_archive")
	await action("line_note",5)
	await snap(str(side)+"_after")
	await action("line_note",9)
	await action("line_review",9)
	await action("line_next")
	await action("line_next")
	await action("line_move",1)
	for i in 2:await action("line_move",-2)
	await action("line_next")
	await _view(1,"_immutable")
	await _view(26,"_full")
	run.save_path=place+"feed%d.sav"%side
	check(scene.begin(true) and not run.from_backup,"Старый повтор")
	check(q.replaying and q.kind()=="feed" and q.model.a==side,"Восстановлен именно первый ввод")
	await frames()
	check(_has("line_pick").is_empty(),"Нет ложных рукоятей после загрузки")
	await action("line_next")
	check(q.kind()=="receipt" and q.state().first==side,"Соответствующая запись")
	await snap(str(side)+"_receipt")

func go()->void:
	var resume:=OS.get_cmdline_user_args().has("resume")
	place="user://halt_windows/%dx%d/"%[root.size.x,root.size.y]
	folder=place+("again/" if resume else "new/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	q=scene.dispatch
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	scene.prefs.opts.caption_scale=1.35
	_masks()
	if not resume:await _help()
	for i in 2:
		side=i
		run.save_path=place+"plate%d.sav"%side
		if resume:await _resume()
		else:await _start()
		if bad:break
	scene.queue_free()
	await frames(12)
	print("HALT_WINDOWS resume=",resume," frames=",screenshot_count," cells=",cells," checks=",good," errors=",bad)
	quit(1 if bad else 0)
