extends "res://tests/late_routes.gd"
## Из контрольной копии на 138/500. Одна непрерывная ветка до кабины
## с работой в вагонах, дистанционным заданием и возвратом к приборам.
var origin:=.0
var turns:=[]
var station_time:=.0
var story_parallel:=[]
var lifetime:=.0
var control:={}
var access:=0
var delayed:=false
var inherited:=false
var single_job:=false
var safety_stops:=[]
var restored_stage:=-1

func go()->void:
	graphical=DisplayServer.get_name()!="headless"
	var args:=OS.get_cmdline_user_args()
	var suffix:="metal" if graphical else "logic"
	delayed="detour" in args
	inherited="earlier" in args
	single_job="single" in args
	if delayed:suffix+="_detour"
	if inherited:suffix+="_earlier"
	if single_job:suffix+="_single"
	var base:="user://" if "isolated" in args else "res://.cache/"
	folder=base+"relief_"+suffix+"/"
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
	session.save_path="user://detour_crossing_138.sav" if delayed else "user://crossing_138.sav"
	if inherited:session.save_path="user://earlier/crossing_138.sav"
	if not scene.begin(true) or session.from_backup:
		printerr("Требуется основное сохранение с аргументом forks")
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
	var story_before:bool=session.d.chapter.exchange
	restored_stage=crossing.stage()
	if inherited or delayed and not crossing.enabled:
		expect(not story_before and not session.d.chapter.panel,"отложенное дело в начальной копии")
	elif crossing.enabled:
		expect(story_before and restored_stage==(3 if delayed else 4),"при 138/500 три визита уже состоялись")
	var trace_stops:=S.Chapter.Wire.whole(session.d.chapter) and S.Chapter.Wire.branch(session.d.chapter)
	expect(trace_stops,"при полной расчистке на первом участке линия доступна")
	await _advance(20)
	await depart()
	if failed=="" and not single_job:
		await road()
	if failed=="":
		if crossing.enabled:
			expect(crossing.stage()==10 and S.Chapter.may_start(session.d),"линия готова к проверке у ключа")
			expect(crossing.events.size()+restored_stage==10,"все новые контакты произошли один раз")
			expect(story_jumps==0 and crossing.book_ticks==0,"журнал при автопроезде не используется")
			if delayed:expect(safety_stops.size()==10-restored_stage,"попытка проезда каждого рубежа")
			if inherited:expect(chapter_stops.size()==3,"старые три визита состоялись из кабины")
		if failed=="":await finale()
	if failed=="":
		if story_before:
			expect(story_parallel.is_empty() and chapter_stops.is_empty(),"нет повторных подключений")
		elif not crossing.enabled and delayed:
			expect(story_parallel.size()==3,"вся глава пройдена вместе со сменой")
	_release()
	var data={"error":failed,"checks":checks,"clicks":bench_clicks,"steps":turns,"active":session.d.elapsed-origin,"seconds":frames*tick_sec,"cleared":session.d.cleared,
		"lit":session.d.lit,"sold":session.d.sold,"produced":session.d.production,"melted":session.d.processed,"crew":session.d.shift_kg,
		"balance":session.d.money,"initial":credit,"earned":session.d.earned-seed_earn,"fees":fees,"orders":completed,"rare":session.d.discoveries.size(),
		"work":station_time,"trips":session.d.trips,"loads":loads+checkpoint+access,"inventory":verifications,"max_error":balance_err,"won":session.d.won,"ride":session.d.ride_played,
		"answered":crossing.events,"waits":safety_stops,"line_checks":crossing.checks,"earlier":inherited,
		"first_stage":restored_stage,"radio":crossing.interruptions,"jumps":story_jumps,"single_job":single_job,
		"journal_frames":crossing.book_ticks,"line_entries":crossing.panel_entries,
		"had_story":story_before,"story":session.d.chapter.exchange,"visits":chapter_stops,"concurrent":story_parallel,"max_water_error":water_error,"movement":line_midpoint}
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
	turns.append({"note":note,"time":current,"seconds":frames*tick_sec,"cleared":session.d.cleared,"fees":fees,"shift_kg":session.d.shift_kg,"crystals":session.d.crystals,"cash":session.d.money,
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
	if single_job:
		await launch_cab(499)
		await finish_leg(500)
		expect(session.d.shift_kg==0. and session.d.mined>before,"одна команда из кабины")
		return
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
	else:
		await visit_rare(i)
		access+=2 if ANSWERS[i].size()>1 else 1
		expect(session.d.discoveries.has(i),"находка")
	# Возвращаемся к улике через открытую дверь того же вагона.
	# Работа по наряду и питание от общей линии не закрывают главу.
	if not crossing.enabled and failed=="" and i in STORY_STOPS and not S.Chapter.watched(session.d.chapter,STORY_STOPS[i]):
		var kg:float=session.d.shift_kg
		var when:float=session.d.elapsed
		var count_before:int=session.d.cleared
		var entered:=frames
		expect(was_active,"комбайн в пути во время визита")
		await _case_inside(i)
		await _case_action(i)
		if failed!="":return
		var seen:Dictionary=session.d.chapter.duplicate(true)
		await restore_moving()
		expect(seen==session.d.chapter and session.d.shift_kg>kg,"дело сохранено и смена обрабатывает следующие вагоны")
		story_parallel.append({"place":i+1,"active":session.d.elapsed-when,"duration":(frames-entered)*tick_sec,
			"kg":session.d.shift_kg-kg,"before":count_before,"after":session.d.cleared})
		print("Параллельно № %03d   %.2f с   %.3f кг   %d → %d"%[i+1,session.d.elapsed-when,session.d.shift_kg-kg,count_before,session.d.cleared])
		if i<99:expect(not S.Chapter.may_start(session.d),"одной связи недостаточно для допуска")
		else:expect(session.d.chapter.receiver==1 and S.Chapter.may_start(session.d),"линия подключена в заданном гнезде")
	if was_active:station_time+=session.d.elapsed-before
	log_result("Осмотр № %03d"%(i+1))
	if failed=="" and was_active:await _automatic_call()

func finish_leg(limit:int):
	var start_time:float=session.d.elapsed
	var prev:int=session.d.cleared
	var late:=prev
	var next_load:=prev+8
	while failed.is_empty():
		var p=scene.fleet.pilot
		if not p.active() and not p.shift_active():break
		await _automatic_call()
		if failed!="":return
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
	if failed!="":return
	expect(session.d.chapter.exchange,"первые три дела до последнего перегона")
	if not crossing.enabled:
		expect(S.Chapter.may_start(session.d),"готовность линии до последнего перегона")
		expect(story_parallel.size()==chapter_stops.size(),"на каждое новое действие есть вклад смены")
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
	expect(session.d.chapter.exchange and session.d.chapter.receiver==1 and not session.d.chapter.crew_hold,"сохранение допуска после поездки")
	expect(absf(session.d.mined-session.d.sold)<.001,"продано всё")
	if not single_job:
		for t in J.TASKS:expect(J.active(session.d,t.id),"осталось "+t.option)
		expect(session.d.discoveries.size()==R.LOTS.size(),"архив после загрузки")


func _automatic_call()->void:
	if failed!="" or not crossing.enabled or crossing.stage()>=10:return
	var p=scene.fleet.pilot
	var cab:bool=p.active()
	if not cab and not p.shift_active():return
	var info:Dictionary=p.status() if cab else p.shift_status()
	var i:int=info.step
	var held:bool=crossing.api.waiting(session.d,i)
	if not held and (delayed or not crossing.ready()):return
	var label:="В кабине" if cab else "Вторая смена"
	var stage:int=crossing.stage()
	if held:
		# Водитель может не отвечать сразу. Машина сохраняет заказ,
		# смена ждёт без начисления массы и не вызывает меню сама.
		var amount:float=session.d.mined
		var done:int=session.d.cleared
		await _advance(42)
		var status:Dictionary=p.status() if cab else p.shift_status()
		expect(status.phase=="Проверка линии" and info.target==status.target,"ожидание проверки на месте")
		expect(absf(session.d.mined-amount)<.001 and session.d.cleared==done,"ожидание без добычи")
		expect(ui.page=="" and not scene.chapter.cinematic and session.d.riding==(5 if cab else -1),"управление остаётся у игрока")
		if failed!="":return
		safety_stops.append({"step":stage,"number":i+1,"cab":cab,"target":info.target+1,"cleared":done,
			"player":C.index_at(player.position.z)+1,"mass":amount,"phase":status.phase})
	await crossing.contact(label,i if held else -1)
	if failed!="":return
	p=scene.fleet.pilot
	if held and not crossing.locked(i):
		# Проверяем возобновление без второй команды с карты.
		for tick in 240:
			if session.clear_fraction(i)>=1. or session.d.mined>safety_stops.back().mass+.001:break
			await _advance()
		expect(session.d.mined>safety_stops.back().mass+.001,"ждала и продолжила ту же работу")
		if failed!="":return
	log_result("%s · связь %02d"%[label,stage+1])
