extends "res://tests/ui_game.gd"
## Просмотр из дела. Через настоящие кнопки и клавиши на графическом
## рендерере при --fixed-fps 60. Два запуска с общим HOME, второй -- resume.
const F=preload("res://tests/line_fixture.gd")
const W=S.Chapter.LineWork
const R=S.Chapter.RouteLine
const T=preload("res://story/line_text.gd")
const REPLIED:=[0,193,20,109,235,6]
var cells:=0

func _picture(label:String,n:int)->void:
	await snap(label)
	var picture:Image=root.get_texture().get_image()
	var scale:Vector2=Vector2(picture.get_size())/ui.size
	var origin:=Vector2(ui.bx+445.+23.,ui.by+3.+11.)
	for i in R.POSTS.size():
		var xy:Vector2=(origin+Vector2(41.+i*27.5,231.))*scale
		var point:=Vector2i(xy)
		var c:=picture.get_pixelv(point)
		var on:bool=c.r>.6 and c.g>.42
		check(on==(R.POSTS[i] in REPLIED.slice(0,n)),"Окно %d на плёнке %s"%[i,label])
		cells+=1

func _watch(resume:bool)->void:
	var v:Dictionary=run.d.chapter
	var a:Dictionary=v.line
	if not resume:
		v.introduced=true
		scene.open_menu("casebook",0)
		await snap("empty")
		check(_has("case_film").is_empty(),"На старте только записка")
		F.clearances(run.d)
		a.posts=[0]
		scene.open_menu("casebook",0)
		await action("case_film",0)
		await _picture("first",0)
		await frames(116)
		await _picture("blink",1)
		await frames(22)
		await _picture("second",0)
		await frames(26)
		await _picture("fixed",1)
		_key(KEY_RIGHT)
		check(ui.film_no==0,"Нет доступа к следующему ответу")
		await action("case_air",-1)
		a.posts=REPLIED.slice(0,4)
		await snap("four")
		check(_has("case_film",4).is_empty() and not _has("case_film",3).is_empty(),"Ещё нет пятой плёнки")
		a.posts=REPLIED.duplicate()
	else:
		scene.open_menu("casebook",0)
	check(a.posts==REPLIED,"Первые ответы идут в порядке своей партии")
	var snapshot:=a.duplicate(true)
	var clock:float=run.d.elapsed
	var money:float=run.d.money
	await snap("six")
	await action("case_film",4)
	await _picture("fifth",4)
	check(ui.film_running and ui.film_no==4 and ui.film_time<.5,"До первой вспышки")
	_key(KEY_ENTER)
	var at:float=ui.film_time
	await frames(18)
	check(not ui.film_running and ui.film_time==at,"Остановка просмотра")
	await action("case_toggle")
	await frames(481)
	check(not ui.film_running and ui.film_time==8.,"Полные восемь секунд")
	await _picture("end",5)
	await action("case_toggle")
	check(ui.film_running and ui.film_time<.5,"Повтор по просьбе")
	await action("case_film",5)
	check(ui.film_no==5,"Стрелка мышью")
	_key(KEY_RIGHT)
	check(ui.film_no==5,"Последняя открытая запись")
	_key(KEY_LEFT)
	check(ui.film_no==4,"Возврат с клавиатуры")
	await action("case_splice",0)
	check(ui.film_no==0 and _has("case_splice",6).is_empty(),"Доступны только оцифрованные плёнки")
	await action("case_seek")
	check(not ui.film_running and absf(ui.film_time-4.)<.02,"Перемотка на четвёртую секунду")
	await _picture("seek",1)
	_key(KEY_ESCAPE)
	check(ui.page=="casebook" and ui.call_page==-1,"Назад к записям")
	scene.prefs.opts.motion=false
	await action("case_film",5)
	await _picture("still",6)
	check(not ui.film_running and ui.film_time==8.,"Без автозапуска")
	_key(KEY_ENTER)
	await frames(18)
	check(ui.film_running and ui.film_time<.45,"Запрошенный просмотр доступен")
	check(snapshot==a and money==run.d.money and clock==run.d.elapsed,"Нет подсказок, выплат или движения времени от просмотра")
	check(scene.save_game(),"Запись посреди просмотра")
	await action("case_air",-1)
	scene.prefs.opts.motion=true

func _desks()->void:
	var q=scene.dispatch
	for key in ["meet","tape","phone","kettle"]:
		var n:=3 if key=="meet" else 8
		var a:Dictionary=run.d.chapter.line
		a.done=n-3
		a.board=W.new_board(n,W.ORDER[n].find(key))
		q.open("solve")
		await frames()
		check(q.kind()==key,"Открыта карточка "+key)
		var layout:=preload("res://ui/dispatcher.gd").speech_layout(ui,T.card(q),428.)
		check(layout.gap>=layout.tag+6. and layout.last<=428.1,"Размер подписи "+key)
		await snap(key)
		if key=="phone":await snap("phone_end",171)
		q.close()

func go():
	var resume:=OS.get_cmdline_user_args().has("resume")
	path="user://halt_evidence/%dx%d/"%[root.size.x,root.size.y]
	folder=path+("again/" if resume else "first/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	run.save_path=path+"strips.sav"
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	scene.prefs.opts.caption_scale=1.35
	check(scene.begin(resume) and not run.from_backup,"Начало без подмены сохранения")
	if not bad:await _watch(resume)
	if not bad:
		run.d.chapter.line.posts=R.POSTS.duplicate()
		await action("case_film",26)
		await snap("all")
		for i in R.POSTS.size():check(not _has("case_splice",i).is_empty(),"Номер плёнки")
		await action("case_air",-1)
		await _desks()
	scene.queue_free()
	await frames(12)
	print("HALT_EVIDENCE resume=",resume," frames=",screenshot_count," cells=",cells," clicks=",clicks," checks=",good," errors=",bad)
	quit(1 if bad else 0)
