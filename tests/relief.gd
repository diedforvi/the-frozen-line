extends "res://tests/late_routes.gd"
## Из контрольной копии на 138/500. Одна непрерывная ветка до кабины
## с работой в вагонах, дистанционным заданием и возвратом к приборам.
var origin:=.0
var turns:=[]
var station_time:=.0
var lifetime:=.0
var control:={}
var access:=0

func go()->void:
	graphical=DisplayServer.get_name()!="headless"
	var suffix:="metal" if graphical else "logic"
	folder="res://.cache/relief_"+suffix+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	session=scene.run
	ui=scene.ui
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	session.save_path="user://crossing_138.sav"
	if not scene.begin(true):
		printerr("Требуется полное прохождение с аргументом forks")
		quit(2)
		return
	session.save_path="user://relief_"+suffix+".sav"
	player=scene.player
	smelter=session.d.stations[0]
	origin=session.d.elapsed
	credit=session.d.money
	seed_earn=session.d.earned
	start_gems=session.d.crystals
	ramp_due=not session.d.first_ramp
	level0=session.d.cleared
	expect(session.d.cleared==138 and session.d.riding==5 and session.d.orders.is_empty(),"Отправление из кабины")
	await _advance(20)
	await depart()
	if failed=="":
		await road()
	if failed=="":
		await finale()
	_release()
	var data={"error":failed,"checks":checks,"clicks":bench_clicks,"steps":turns,"active":session.d.elapsed-origin,"cleared":session.d.cleared,
		"lit":session.d.lit,"sold":session.d.sold,"produced":session.d.production,"melted":session.d.processed,"crew":session.d.shift_kg,
		"balance":session.d.money,"initial":credit,"earned":session.d.earned-seed_earn,"fees":fees,"orders":completed,"rare":session.d.discoveries.size(),
		"work":station_time,"trips":session.d.trips,"loads":loads+checkpoint+access,"inventory":verifications,"max_error":balance_err,"won":session.d.won,"ride":session.d.ride_played}
	var output:=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	output.store_string(JSON.stringify(data,"\t"))
	output.close()
	if failed!="":printerr("СБОЙ ",failed," · ",session.d.cleared," · ",player.position," ",scene.prompt()," ",scene.fleet.pilot.shift_status())
	else:print("ФИНИШ ",session.d.cleared,"/500  ",checks," проверок, ",data.loads," загрузок  ",data.orders.size()," нарядов, ",data.rare," особых, ",data.active," с")
	quit(0 if failed.is_empty() else 2)

func log_result(note:String):
	_inventory()
	expect(absf(session.d.money+fees-session.d.earned-credit+seed_earn)<.001,"сумма в кассе "+note)
	var current:=session.d.elapsed-origin as float
	turns.append({"note":note,"time":current,"cleared":session.d.cleared,"fees":fees,"shift_kg":session.d.shift_kg,"crystals":session.d.crystals,"cash":session.d.money,
		"locations":session.d.dockets.size(),"rare":session.d.discoveries.size(),"orders":completed.size()})
	print(note,"   ",session.d.cleared,"/500    ",C.money(session.d.money),"  ",snappedf(current,.01)," с")

func restore():
	await restore_moving()
	await _advance(16)

func depart():
	title="Заказ на перегон"
	_press("store")
	ui._action("tab","upgrades")
	for key in ["cargo","speed","pilot","pilot_cruise","pilot_brake","pilot_track","pilot_scan","pilot_roof","pilot_blade"]:
		purchase(key)
	for key in ["pilot_track","pilot_brake","pilot_cruise"]:
		var price:int=session.quote(key)
		if price>0:
			expect(session.invest(key),"старший уровень "+key)
			fees+=price
	scene.close_menu()
	log_result("Оплачен Проводник")
	await _advance(3)
	var before:float=session.d.mined
	await launch_cab(204)
	await finish_leg(205)
	expect(session.d.shift_kg==0. and session.d.mined>before,"первый перегон в кабине")
	if failed!="":return
	_press("interact")
	await _advance(24)
	expect(session.d.riding<0,"вышел из машины")
	for i in [179,202]:await workplace(i)
	expect(J.active(session.d,"shift"),"открыта вторая смена")
	if failed!="":return
	_press("store")
	ui._action("tab","upgrades")
	for key in ["line","transfer","dispatch","post","sonar"]:purchase(key)
	scene.close_menu()
	await _advance(4)
	log_result("Мастерская на мосту")

func workplace(i:int):
	if failed!="":return
	title="Вагон %03d"%(i+1)
	expect(session.clear_fraction(i)>=1.,"доступ к вагону")
	expect(scene.can_travel(i),"доступ с карты")
	if failed!="":return
	var before:float=session.d.elapsed
	var was_active:bool=scene.fleet.pilot.shift_active()
	if i in STEPS:
		await visit_point(i)
		expect(J.has_site(session.d,i),"предмет из наряда")
		# Поручаем дальнюю работу машине и возвращаемся в тот же салон.
		# Работа по наряду и питание от общей линии не закрывают главу.
		if failed=="" and i==0 and not session.d.chapter.panel:
			await _case_inside(0)
			await _aim(scene.route.cars[0].breaker_pos())
			await _case_id("switch")
			await restore_moving()
			expect(session.d.chapter.panel and not session.d.chapter.answer,"первая часть у щитка")
		elif failed=="" and i==31 and not session.d.chapter.answer:
			await _case_inside(31)
			await _walk_inside(Vector3(.01,.94,-625.94))
			await _aim(scene.route.services[31].clue.far_point())
			await _case_id("phone")
			await restore_moving()
			expect(session.d.chapter.answer and session.d.shift_kg>.0,"связь во время второй смены")
	else:
		await visit_rare(i)
		access+=2 if ANSWERS[i].size()>1 else 1
		expect(session.d.discoveries.has(i),"находка")
	if was_active:station_time+=session.d.elapsed-before
	log_result("Осмотр № %03d"%(i+1))

func finish_leg(limit:int):
	var start_time:float=session.d.elapsed
	var prev:int=session.d.cleared
	var late:=prev
	var next_load:=prev+8
	while failed.is_empty():
		var p=scene.fleet.pilot
		if not p.active() and not p.shift_active():break
		if session.d.cleared>=next_load:
			next_load+=49
			await restore_moving()
			scene.open_menu("map")
			var invariant:Dictionary=session.d.duplicate(true)
			await _advance(69)
			expect(session.d==invariant,"карта не пропускает движение")
			scene.close_menu()
		if session.d.cleared>=late+10:
			late=session.d.cleared
			log_result("Путь к № %03d"%limit)
		await _advance(12)
		if session.d.elapsed-start_time>float(limit-prev)*12.+15.:
			expect(false,"слишком долго идёт расчистка")
			break
	expect(abs(session.d.cleared-limit)==0,"граница участка "+str(limit))
	if failed=="":
		for i in range(limit):
			expect(session.clear_fraction(i)==1.,"полный проход "+str(i+1))
		if limit<500:expect(session.clear_fraction(limit)==0.,"остановка точно перед следующим")
		log_result("Перегон до № %03d окончен"%limit)

func road():
	var kg:float=session.d.mined
	await launch_shift(334)
	for i in [0,1,5,6,31,52,99,109,126,148,185]:
		await workplace(i)
	await finish_leg(335)
	if failed!="":return
	_press("store")
	ui._action("tab","upgrades")
	for key in ["heat_drive","heat_reserve","heat_idle","heat_nozzle","heat_boost"]:purchase(key)
	scene.close_menu()
	await _advance(5)
	await workplace(329)
	expect(J.active(session.d,"governor"),"получен регулятор")
	if failed!="":return
	await launch_shift(459)
	for i in [218,220,221,257,266,284]:
		await workplace(i)
	await finish_leg(460)
	if failed!="":return
	await launch_shift(499)
	for i in [343,382,395,423,447]:
		await workplace(i)
	await finish_leg(500)
	if failed!="":return
	expect(absf(session.d.shift_kg+kg-session.d.mined)<.00001,"масса всей вахты")
	for i in [461,489]:await workplace(i)
	expect(session.d.lit==500,"питание всех вагонов")
	expect(session.d.discoveries.size()==R.LOTS.size(),"найдены уникальные вагоны")
	expect(completed.size()==8 and session.d.dockets.size()==16,"наряды")
	for t in J.TASKS:expect(J.active(session.d,t.id),"включено "+t.option)
	expect(not session.d.won,"нужно повернуть ключ")
	await restore_moving()
	log_result("Последние находки")

func finale():
	await _cabin()
	log_result("Первое движение и свободная игра")
	expect(session.d.won and session.d.ride_played and ui.page=="","возврат в игру")
	expect(absf(session.d.mined-session.d.sold)<.001,"продано всё")
	for t in J.TASKS:expect(J.active(session.d,t.id),"осталось "+t.option)
	expect(session.d.discoveries.size()==R.LOTS.size(),"архив после загрузки")

