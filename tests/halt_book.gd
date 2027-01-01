extends "res://tests/halts_run.gd"
## В окне выбираем строки мышью по областям отрисовки. Без окна
## используем обработчик тех же кнопок. Стрелки идут через ввод игры.
const Desk=preload("res://ui/dispatcher.gd")
var ui
var tag:=""
var written:=0

func _go()->void:
	resume=args.has("resume")
	tag="%dx%d"%[root.size.x,root.size.y] if render else "logic"
	profile="user://halt_book/"+tag+"/"
	folder="res://.cache/halt_book/"+tag+("/resume/" if resume else "/first/")
	for p in [folder,profile]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(p))
	game=load("res://main.tscn").instantiate()
	if not game.get_script():
		quit(2)
		return
	game.test_mode=true
	root.add_child(game)
	ui=game.ui
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.prefs.opts.scale=1.
	game.configure()
	run=game.run
	run.save_path=profile+"routes.sav"
	expect(game.begin(resume),"Начало")
	await step(6)
	_bind()
	if resume:
		expect(run.d.halt_pin==[2,"sonya"] and not run.from_backup,"Загрузка указателя")
		await _pinned()
	else:
		await _early()
		if not failures:await _records()
		if not failures:await _all()
		if not failures:await _future()
		if not failures:
			game.travel(148,-1,true)
			await step(5)
			_bind()
			await _open_list()
			_key(KEY_RIGHT)
			_key(KEY_1)
			await step(3)
			expect(ui.page=="" and run.d.halt_pin==[2,"sonya"],"Житель по цифре")
			expect(game.save_game(),"Запись пути")
			await _pinned()
	if failures>0:await shot("failure")
	print("HALT_BOOK resume=",resume," mode=",tag," checks=",checks," failures=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 or checks<(20 if resume else 190) else 0)

func click(command:String,value,diagram:=false)->void:
	if failures:return
	if not render:
		ui._action(command,value)
		await process_frame
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var found:=false
	for row in ui.buttons:
		if diagram and row[0].size.x>26.:continue
		if row[1]!=command or typeof(row[2])!=typeof(value) or row[2]!=value:continue
		found=true
		var point:Vector2=row[0].get_center()
		expect(Rect2(Vector2.ZERO,ui.size).encloses(row[0]),"Кнопка в окне "+command+" "+str(row[0])+" из "+str(ui.size))
		var e:=InputEventMouseButton.new()
		e.pressed=true
		e.position=point
		e.button_index=MOUSE_BUTTON_LEFT
		game._input(e)
		e.pressed=false
		game._input(e)
		break
	expect(found,"Нет кнопки "+command+" "+str(value))
	await process_frame

func _open_list()->void:
	if ui.page!="":game.close_menu()
	press("map")
	await step(2)
	expect(ui.page=="map","Карта")
	if ui.group!=4:await click("station_tab",8)
	expect(ui.group==4,"Станции")

func _early()->void:
	expect(ui.first_reason(0,0)=="" and not Desk.invite(run.d,1),"До взмаха нет помех")
	for j in 2:
		press("primary")
		await step(42)
	expect(run.d.hits==2 and player.cross.get("collider")!=null,"Два удара")
	press("interact")
	await step(48)
	expect(run.d.cars[0].get("open",false),"Открыть дверь")
	expect(not ui.first_reason(0,1).is_empty() and not ui.first_reason(0,3).is_empty(),"Дальняя цель у трапа и щитка")
	expect(Desk.invite(run.d,1) and not Desk.invite(run.d,0) and run.d.trips==0,"Без покупки и продажи")
	await shot("first")
	press("transfer")
	await step(214)
	var due:float=run.d.stations[0].bill
	print("Накоплено ",due," ₽, на экране ",S.Ledger.rub(due,false))
	expect(roundi(due*100.)==935 and S.Ledger.rub(due,false).contains("9,35"),"Сумма к выдаче через 3,55 с")
	await shot("offer")
	game.prefs.opts.hints=false
	expect(ui.first_reason(0,1)=="","Выключены подсказки")
	game.prefs.opts.hints=true
	press("hint")
	expect(ui.first_reason(0,1)=="","Выключены цели")
	press("hint")
	run.d.chapter.panel=true
	expect(not Desk.invite(run.d,1) and ui.first_reason(0,1)=="","Щиток уже проверен")
	run.d.chapter.panel=false
	run.d.chapter.pinned=false
	expect(not Desk.invite(run.d,1) and ui.first_reason(0,1)=="","Задача откреплена")
	run.d.chapter.pinned=true
	expect(game.save_game() and game.begin(true),"Возврат к открытой двери")
	await step(5)
	_bind()
	expect(not ui.first_reason(0,1).is_empty() and Desk.invite(run.d,1),"Продолжение у открытой двери")
	press("transfer")
	await step(25)
	expect(is_equal_approx(run.d.money,due) and due>0.,"Выплата после загрузки")

func _records()->void:
	for bad in [null,1,[1,"vera"],[-1,"buoys"],[7,"zoya"],[2,0],[1],["1","egor"]]:
		expect(not H.valid_pin(bad),"Невозможный указатель "+str(bad))
	await _open_list()
	await shot("town")
	_key(KEY_DOWN)
	await step(2)
	expect(ui.stop_index==1,"Следующая станция")
	await click("stop_index",7)
	await shot("remote")
	expect(not game.can_travel(499),"Нет свободного перехода")
	var place:Vector3=run.d.player
	await click("move",499)
	expect(run.d.marker==499 and run.d.player==place and ui.page=="","Только метка")
	run.d.marker=-1
	await _open_list()
	await click("stop_index",5)
	await click("stop_rail",5)
	expect(ui.marker==280 and ui.selected_zone==5 and ui.group==0,"Адрес на схеме")
	await click("station_tab",1)
	expect(ui.group==2,"Прежние записи Инея")
	await click("station_tab",8)
	expect(ui.stop_index==5,"Запомнить участок")
	await click("stop_people",true)
	await click("stop_pin","tamara")
	expect(ui.page=="" and run.d.halt_pin==[5,"tamara"],"Далёкий житель")
	await shot("far_pin")
	await _open_list()
	await click("stop_index",5)
	await click("stop_people",true)
	await click("stop_pin","tamara")
	expect(ui.page=="" and run.d.halt_pin.is_empty(),"Отменить метку")
	game.prefs.assign("map",KEY_U)
	_key(KEY_U)
	await step(2)
	expect(ui.page=="map","Переназначенная карта")
	_key(KEY_U)
	game.prefs.defaults()
	game.prefs.opts.autosave=false

func _all()->void:
	var total:=0
	for n in 8:
		# В обычной карте нас встречает дверь. В карточке станции
		# та же точка у вагона обращена к настилу и людям.
		run.d.mods.post=true
		await _open_list()
		if ui.stop_index!=n:await click("stop_index",n)
		if n==0:await click("station_tab",0)
		else:await click("stop_rail",n)
		await click("move",H.SPOTS[n])
		await step(6)
		var before:Vector3=player.position
		expect(player.camera.global_basis.z.x>.95,"Из схемы поезда видна дверь "+str(n))
		await _open_list()
		if ui.stop_index!=n:await click("stop_index",n)
		await click("move",H.SPOTS[n])
		run.d.mods.erase("post")
		await step(23)
		_bind()
		if not expect(halt!=null and halt.zone==n,"Участок "+str(n)):return
		expect(Vector2(before.x,before.z).distance_to(Vector2(player.position.x,player.position.z))<.03,"Место перехода "+str(n))
		expect(player.looking_at_yard() and player.camera.global_basis.z.x<-.2,"Из карточки видна станция "+str(n))
		expect(player.hands.clear_sight and game.current_goal().contains(H.NAMES[n]),"Инструмент опущен, цель у перрона "+str(n))
		if render:expect(not ui.hud_action.contains("чемодан") and not ui.hud_action.contains("скребок"),"Указания относятся к месту")
		await shot("%d_arrival"%n)
		if n==1:
			var data=S.new()
			data.reset()
			data.d.player=player.position
			data.d.tools.append(1)
			data.d.progress[65]=1.
			expect(data.goal()=="Откройте дверь и найдите чемодан","У чистой двери")
			data.car_data(65).open=true
			expect(data.goal()=="Войдите в вагон и найдите чемодан","У чистого входа")
			data.car_data(65).open=false
			data.d.progress[65]=.12
			expect(data.goal(true).begins_with("Откройте") and data.goal().begins_with("Освободите"),"Лёд на ручке")
		var key:String=H.DEVICES[n][0]
		if not await focus(key):return
		await step(45)
		await shot("%d_aim"%n)
		press("map")
		await step(2)
		expect(ui.page=="map" and ui.group==4 and ui.stop_index==n,"Живая схема "+str(n))
		await shot("%d_yard"%n)
		if render:
			var plan=ui.yard_plan
			expect(plan.numbers.size()==H.DEVICES[n].size(),"Число точек осмотра")
			for k in plan.numbers.size():
				var dot:Vector2=plan.numbers[k]
				expect(plan.LOCAL.grow(-12.5).has_point(dot) and dot.distance_to(plan.marker)>22.9,"Свободная метка на схеме")
				for j in k:expect(plan.numbers[j].distance_to(dot)>=25.,"Цифры не перекрыты")
		var pauses:Dictionary=run.d.duplicate(true)
		_key(KEY_RIGHT)
		await step(3)
		expect(ui.stop_people,"Открыть список жителей")
		await shot("%d_roster"%n)
		for id in H.roster(n)+H.DEVICES[n]:
			expect(H.valid_pin([n,id]),"Проверка ключа "+id)
			var pos:Vector3=ui._stop_point(n,id)
			expect(pos.is_finite() and absf(pos.z+H.SPOTS[n]*20.)<=42. and pos.x>11.,"Настоящая цель "+id+" "+str(pos))
		total+=H.roster(n).size()
		expect(run.d==pauses,"План на паузе")
		_key(KEY_LEFT)
		await click("stop_pin",key,true)
		expect(run.d.halt_pin==[n,key] and ui.page=="","Указатель предмета "+key)
		await open(key)
		if n in [0,1,3,4,5]:
			expect(run.d.halt_pin==[n,key],"Метка до завершения работы у "+key)
		else:expect(run.d.halt_pin.is_empty(),"Осмотрен "+key)
		await answer("leave")
		if failures:return
		var s=halt.state
		var backup:Dictionary=s.duplicate(true)
		# Виды записей воспроизводим без изменения партии на диске.
		s.done=true
		ui.show_page("map")
		ui.group=4
		await shot("%d_done"%n)
		s.clear()
		s.merge(backup)
		game.close_menu()
		await step(2)
	expect(total==44,"Ровно 44 жителя")

func _future()->void:
	var before:Dictionary=run.d.duplicate(true)
	run.d.won=true
	run.d.chapter.line.credits=true
	run.d.permits.shift=true
	expect(S.Jobs.active(run.d,"shift"),"Открыта вторая смена")
	await _open_list()
	await shot("late")
	await click("station_tab",3)
	expect(ui.group==3,"Вторая смена после запуска")
	await click("station_tab",2)
	expect(ui.group==1,"Полигон после запуска")
	await click("station_tab",0)
	await shot("rail_after")
	ui._action("station_tab",8)
	expect(ui.group==4,"Возврат из старой вкладки")
	game.close_menu()
	run.d.won=false
	run.d.chapter.line.credits=false
	run.d.chapter.line.offline=true
	run.d.chapter.line.screen="gates"
	press("map")
	await step(2)
	ui._action("station_tab",8)
	expect(ui.group!=4,"У ворот вкладка молчит")
	expect(not halt.interact(halt.yard.props.ship,player.camera.global_position),"Местный разговор закрыт")
	game.close_menu()
	run.d.chapter.line.offline=before.chapter.line.offline
	run.d.chapter.line.screen=before.chapter.line.screen
	run.d.permits=before.permits

func _pinned()->void:
	expect(ui.page=="" and halt.zone==2,"Начало на Ольховой")
	for step_no in 16:
		await step(10)
		expect(ui._stop_point(2,"sonya")==halt.residents.sonya.person.head.global_position,"Текущее положение "+str(step_no))
	await shot("near_pin")
	await open("sonya")
	expect(run.d.halt_pin.is_empty(),"Разговор убирает метку")
	await answer("leave")
