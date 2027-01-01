extends "res://tests/end_to_end.gd"
## Станки открывают все улики у отсутствующего героя. Стенд задаёт только
## покупательную способность и точки установки. Поезд, дело, разрезы и
## журнал начинаются с нуля. Реальные действия внутри взяты из длинного рейса.
const TARGETS=[0,6,20,31,52,65,99]
var paid_for:={}
var collection:={}
var payments:=.0
var budget:=0.
var caught:=false
var distant:=false
var last_machine:=-1
var waiting_fraction:=.0
var ordered:=0

func _proof(tag:String)->void:
	if not graphical:return
	for t in 3:
		await process_frame
		RenderingServer.force_draw(false)
	var picture:=root.get_texture().get_image()
	if picture==null or picture.get_size()!=root.size or picture.save_png(folder+tag+".png")!=OK:
		_fail("Не получен кадр "+tag)

func _receipt(op:Dictionary)->void:
	if op.kind!="clear":return
	if paid_for.has(op.car):_fail("Повторная выплата за № %03d"%(op.car+1))
	paid_for[op.car]=op.amount
	payments+=op.amount

func _trace()->void:
	var f=FileAccess.open(folder+"crew.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"conditions":"Подготовлены бюджет и позиции техники","stops":chapter_stops,
		"waiting_fraction":waiting_fraction,"trace":collection,"awards":paid_for,"moves":story_jumps,"history":session.d.chapter.line.visits,"journal":crossing.book_ticks,"frames":frames,"loads":checkpoint,
		"sums":verifications,"max_error":balance_err,"water_error":water_error,"fails":failed,"now":_now()},"\t"))
	f.close()

func _arrange()->void:
	var d:Dictionary=session.d
	d.money=18000000.
	d.crystals=60
	if not session.equip(1) or not session.prototype("post"):_fail("Нет допуска к передвижной почте");return
	for code in ["auto","line","transfer","dispatch","robot","robot","robot","drill","drill","drill",
		"relay","relay_link","relay_link","relay_pack","relay_pack","relay_pack","relay_return","relay_seek","relay_shuttle",
		"relay_roof","relay_roof","relay_team","melt","melt","melt","melt","melt","melt","tank","tank","tank","tank","tank","tank"]:
		var ok:bool=session.improve(code) if code in C.UPGRADES else (session.invest(code) if code in S.P.DB else session.prototype(code))
		if not ok:_fail("Недоступен узел "+code);return
	var groups:=TARGETS.duplicate()
	if distant:
		groups.append_array(S.Chapter.RouteLine.OBJECTS.keys())
		groups.append(499)
	ordered=groups.size()
	for k in groups:
		var z:float=-20.*k
		if k>0 and not scene.logistics.build(0,Vector3(10.,0.,z-5.)):
			_fail("Площадка котла у № %03d"%(k+1));return
		if not scene.logistics.build(5,Vector3(8.7,0.,z)):
			_fail("Площадка бурильщика у № %03d"%(k+1));return
		var robot:Dictionary=d.stations[-1]
		scene.logistics.set_zone(robot,k,1)
		robot.extend=false
		if k==499:last_machine=robot.id
		if session.clear_fraction(k)>0. or d.chapter.trace.has(k):_fail("Начальное состояние");return
	budget=d.money
	session.transaction.connect(_receipt)
	print("Роботов ",groups.size(),"   осталось ",C.money(budget),"   выручка ",d.earned,"   добыто ",d.mined)

func _run_crew()->void:
	# Пока все на работе, отъезжаем так далеко, что первые вагоны выгружены.
	scene.travel(150)
	await _advance(32)
	if not failed.is_empty():return
	if C.index_at(player.position.z)!=150:_fail("Переход по карте");return
	var previous:=0
	var saved:=false
	var returned:=false
	for n in 1800:
		await _advance(15)
		if failed!="":return
		var d:Dictionary=session.d
		var v:Dictionary=d.chapter
		if scene.chapter.cinematic or v.panel or v.answer or v.exchange or not v.film.is_empty():
			_fail("Бригада перехватила сцену");return
		if d.mined!=d.auto_kg or d.mined<0. or absf(d.money-budget-d.earned)>.0001:
			_fail("Происхождение средств или добычи");return
		if v.ribbon and not caught:
			caught=true
			print("Край ленты ",d.elapsed,"   помогли ",v.helped)
		for index in v.trace:
			if not v.trace[index] or index not in S.Chapter.Wire.BAYS:
				_fail("Чужая находка");return
			if not collection.has(index):
				collection[index]=[d.elapsed,session.clear_fraction(index),d.cleared]
				print("Улика № %03d · %.2f с · %.3f%%"%[index+1,d.elapsed,100.*session.clear_fraction(index)])
		if n%20==0:_inventory()
		if not saved and collection.size()>=2:
			saved=true
			scene.open_menu("pack")
			var paused:Dictionary=d.duplicate(true)
			await _advance(54)
			await _proof("midway")
			if paused!=session.d:_fail("Расчистка идёт под рюкзаком");return
			scene.close_menu()
			await _check_save()
			if failed!="":return
			for i in collection:
				if not session.d.chapter.trace.get(i,false):_fail("Потерян след при загрузке");return
			continue
		if previous!=d.cleared or n in [200,900,1750]:
			previous=d.cleared
			_stage_done("Удалённый участок")
		if d.cleared==1 and absf(d.sold-d.mined)<.001:
			var done:=true
			for s in d.stations:
				if s.kind!=5:continue
				if s.zone!=0:
					if s.phase!="permit" or not s.active or S.weight(s.stock)>.0001:done=false
				elif s.active or s.pos.distance_to(s.anchor)>.08 or S.weight(s.stock)>.0001:done=false
			if done:
				returned=true
				break
	var data:Dictionary=session.d
	if not returned or absf(data.sold-data.mined)>.001 or data.cleared!=1 or paid_for.size()!=1 or not paid_for.has(0):
		for bot in data.stations:print(bot.id," ",bot.kind," ",bot.zone," ",bot.phase," ",S.weight(bot.stock))
		_fail("Не окончены заказы");return
	if not caught or not data.chapter.helped or collection.size()!=S.Chapter.Wire.BAYS.size():
		_fail("Улики бригады не дошли");return
	if not saved:_fail("Нет промежуточного сохранения");return
	if distant:
		if data.chapter.line.pieces.size()!=S.Chapter.RouteLine.OBJECTS.size():_fail("Нет поздних улик");return
		waiting_fraction=session.clear_fraction(499)
		if waiting_fraction<=0. or waiting_fraction>=1. or not data.chapter.crew_hold or paid_for.has(499):
			_fail("До допуска нужен настоящий остаток без премии");return
		print("Ожидание № 500   %.4f%%"%(waiting_fraction*100.))
	if graphical:
		scene.open_menu("pack")
		await _proof("crew")
		scene.close_menu()
	await _check_save()

func _after_release()->void:
	for n in 480:
		if failed!="":return
		await _advance(20)
		if n%5==0:_inventory()
		var returned:=0
		for bot in session.d.stations:
			if bot.kind!=5:continue
			if not bot.active and session.clear_fraction(bot.zone)==1.:
				if S.weight(bot.stock)>.0001 or bot.pos.distance_to(bot.anchor)>.08:_fail("Не закончен возврат");return
				returned+=1
		if returned!=ordered or absf(session.d.sold-session.d.mined)>.001:continue
		if paid_for.size()!=ordered or paid_for.has(499)!=distant or session.d.cleared!=ordered:_fail("Неверная премия за последний вагон");return
		await _check_save()
		if session.d.won or session.d.cleared!=ordered or absf(session.d.money-budget-session.d.earned)>.0001:
			_fail("Пуск без остальных вагонов или расхождение денег")
		return
	_fail("После допуска машины не продолжили работу")

func _visit()->void:
	for index in [0,31,99]:
		if distant and (session.clear_fraction(499)!=waiting_fraction or session.station(last_machine).phase!="permit" or paid_for.has(499)):
			_fail("Последний вагон пройден до личного действия");return
		await crossing._open("line_visit")
		if failed!="":return
		await _case_inside(index)
		if failed!="":return
		await _proof("entrance_%03d"%(index+1))
		await _case_action(index)
		if failed!="":return
		await _check_save()
		if failed!="":return
		await _leave_car(index)
		await crossing._open("line_back")
		if C.index_at(player.position.z)!=150:_fail("Обратный переход");return
	if not session.d.chapter.exchange or S.Chapter.may_start(session.d) or not S.Chapter.held(session.d) or session.d.chapter.crew_hold!=distant:
		_fail("Ранний допуск к ключу");return
	if distant:
		for n in range(3,10):
			if crossing.stage()!=n or session.clear_fraction(499)!=waiting_fraction or paid_for.has(499):
				_fail("Потерян этап или снята защита № 500");return
			await crossing.play("solve")
			if failed!="":return
			await _check_save()
			if failed!="":return
		if not S.Chapter.may_start(session.d):_fail("Нет допуска после всей линии");return
	await _after_release()
	if failed!="":return
	if crossing.book_ticks>0:_fail("Открывался журнал");return
	_inventory()
	_stage_done("Дело после работы бригады")

func go()->void:
	distant="distant" in OS.get_cmdline_user_args()
	folder="user://crew_distant/" if distant else "user://crew_case/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	graphical=DisplayServer.get_name()!="headless"
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.run.save_path=folder+"route.sav"
	scene.prefs.save_path=folder+"settings.cfg"
	scene.prefs.opts.autosave=false
	scene.begin(false)
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	goal=9
	await _advance(12)
	_arrange()
	if failed=="":await _run_crew()
	if failed=="":await _visit()
	_release()
	_trace()
	print("Следов на бортах ",collection.size()," · премий ",paid_for.size()," · сумма ",payments," · проверок по сортам ",verifications," · загрузок ",checkpoint," · ошибка ",failed)
	scene.queue_free()
	for n in 10:await process_frame
	quit(0 if failed.is_empty() else 2)
