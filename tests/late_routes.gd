extends "res://tests/dockets.gd"
const Field=preload("res://ice/field.gd")
## Один и тот же подлинный срез новой партии. Никакой выдачи опыта, денег,
## оборудования и доступа к вагону. Время подготовки и работы раздельно.
var first:=0
var count:=0
var last:=0
var mode:=""
var results:=[]
var load_game:=""
var auto_key:=false
var mark_start:=0.
var mass0:=[]
var level0:=0
var reached:=false
var return_at:=0.
var tools_paid:=0
var found:=0
var command_count:=0

func _advance(n:int=1)->void:
	for tick in n:
		if failed!="":return
		var prev:Vector3=player.position
		await physics_frame
		frames+=1
		var step:=prev.distance_to(player.position)
		walked+=step
		var maximum:=.50
		if session.d.riding>=0:
			maximum=(C.VEHICLES[session.d.riding][3]*session.value("speed")*session.amount("pilot_cruise")+5.5)*tick_sec+.01
		if step>maximum:_fail("Перемещение %.4f м за такт при допустимых %.4f"%( [step,maximum] ))

func go()->void:
	var args:=OS.get_cmdline_user_args()
	first=int(args[0]) if args.size()>0 else 256
	count=int(args[1]) if args.size()>1 else 18
	last=first+count-1
	mode=args[2] if args.size()>2 else "auto"
	if (mode in ["boiler","valve","watch"] and first<330) or (mode in ["pair","shift"] and first<203) or (mode=="concurrent" and first<222):
		printerr("Выбранный срез предшествует наряду. Нужна другая контрольная точка.")
		quit(2)
		return
	graphical=DisplayServer.get_name()!="headless"
	var stem:="%03d-%02d-"%[first,count]+mode+("-metal" if graphical else "")
	folder="res://.cache/crossroads/"+stem+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	ui=scene.ui
	session=scene.run
	session.save_path="user://crossing_%03d.sav"%first
	started=Time.get_ticks_msec()
	if not scene.begin(true):
		printerr("Нет контрольного среза ",first)
		quit(2)
		return
	session.save_path="user://crossing_run_"+stem+".sav"
	player=scene.player
	smelter=session.d.stations[0]
	tick_sec=1./Engine.physics_ticks_per_second
	credit=session.d.money
	seed_earn=session.d.earned
	start_gems=session.d.crystals
	level0=session.d.cleared
	var initial:float=session.d.elapsed
	mass0=session.d.production.duplicate()
	expect(session.d.cleared==first and session.d.riding==5,"начало на предыдущем вагоне в кабине «Вихря»")
	expect(last<C.COUNT,"не нарушены границы")
	await _advance(20)
	_inventory()
	trace("В кабине перед заказом")
	if mode in ["auto","pair","shift","solo","boiler","concurrent","valve","watch"]:
		_press("store")
		ui._action("tab","upgrades")
		for key in ["cargo","speed","pilot","pilot_cruise","pilot_brake","pilot_track","pilot_scan","pilot_roof","pilot_blade"]:
			if failed!="":break
			purchase(key)
		if mode!="solo":
			for key in ["pilot_track","pilot_brake","pilot_cruise"]:
				var price:int=session.quote(key)
				if price>0 and session.d.money>=price:
					expect(session.invest(key),"старший уровень "+key)
					fees+=price
		if mode in ["boiler","valve","watch"]:
			for key in ["heat_drive","heat_reserve","heat_idle","heat_nozzle","heat_boost"]:purchase(key)
		scene.close_menu()
		await _advance(2)
		expect(not scene.fleet.pilot.shift_start(5,last),"до наряда вторая смена недоступна")
	if mode in ["pair","shift","concurrent","watch"]:
		_press("interact")
		await _advance(24)
		expect(session.d.riding==-1,"вышел из машины")
		for j in [179,202]:
			if failed!="":break
			title="Работа на мосту"
			await visit_point(j)
		expect(J.active(session.d,"shift"),"наряд на работу без водителя")
		found+=2
		if mode=="watch":
			await visit_point(329)
			expect(J.active(session.d,"governor"),"совместный заказ с паром")
			found+=1
		if mode=="pair" and failed=="":
			# Встречное движение. Сначала покупка быстрого перехода за
			# честно собранные кристаллы, затем вызов имеющегося комбайна.
			purchase("post")
			scene.open_menu("map")
			ui._action("map_aim",last)
			await tap("move",last)
			await _advance(34)
			await _vehicle(4)
		elif mode in ["shift","concurrent","watch"]:
			scene.open_menu("map")
			ui._action("map_aim",first-4)
			await tap("move",first-4)
			await _advance(40)
	if mode in ["boiler","valve"]:
		_press("interact")
		await _advance(25)
		await visit_point(329)
		expect(J.active(session.d,"governor"),"регулятор получен и включён")
		found+=1
		if mode=="valve":
			# Тот же «Гейзер» и тот же подвод к первому вагону без автоматики.
			scene.open_menu("orders",6)
			await tap("order_install",6)
			expect(not J.active(session.d,"governor"),"ручная подача пара")
			scene.close_menu()
		await back_to_vortex()
	_inventory()
	trace("Готовность к проходу")
	if absf(session.d.money+fees-session.d.earned-credit+seed_earn)>.001:expect(false,"не сходится баланс подготовки")
	var preparation:float=session.d.elapsed-initial
	var before_mass:float=session.d.mined
	var before_shift:float=session.d.shift_kg
	mark_start=session.d.elapsed
	var live_start:=frames
	var load_before:=loads
	if failed=="":
		if mode=="pair":
			var from:int=first+ceili(count*.70)
			await launch_shift(from-1)
			await launch_cab(from)
		elif mode in ["shift","concurrent","watch"]:
			await launch_shift(last)
		else:await launch_cab(last)
	if mode in ["concurrent","watch"] and failed=="":
		for q in [218,221]:
			title="Маршрут параллельно с заказом"
			await side_visit(q)
		found+=2
		return_at=session.d.elapsed-mark_start
		trace("Во время прохода получен допуск к приёмной палубе")
	var mid:=false
	var watchdog:=frames
	var previous:float=session.d.mined
	var cleared_at:=.0
	while failed.is_empty():
		var p=scene.fleet.pilot
		if session.d.cleared>=first+count and cleared_at==.0:cleared_at=session.d.elapsed-mark_start
		if not p.active() and not p.shift_active():break
		if not mid and session.d.cleared>=first+floori(count*.4):
			trace("Срез в пути")
			scene.open_menu("map")
			var copy:Dictionary=session.d.duplicate(true)
			await _advance(60)
			expect(session.d==copy,"остановка на карте")
			scene.close_menu()
			var car_order:Dictionary=session.d.pilot.duplicate(true)
			var crew_order:Dictionary=session.d.shift.duplicate(true)
			expect(scene.save_game() and scene.begin(true),"загрузка в пути")
			player=scene.player
			smelter=session.d.stations[0]
			expect(session.d.shift_kg==copy.shift_kg,"масса удалённой работы при загрузке в пути")
			loads+=1
			for key in ["target","step","kind"]:
				expect(car_order.get(key)==session.d.pilot.get(key),"вернулся маршрут кабины")
				expect(crew_order.get(key)==session.d.shift.get(key),"вернулся удалённый маршрут")
			_inventory()
			mid=true
			await _shot("reload")
		await _advance(3)
		if session.d.mined>previous:
			previous=session.d.mined
			watchdog=frames
		if frames-watchdog>60*45 or session.d.elapsed-mark_start>count*42.:
			print(scene.fleet.pilot.status(),scene.fleet.pilot.shift_status())
			expect(false,"слишком долго без работы")
		if frames%120==0:_inventory()
	var elapsed:float=session.d.elapsed-mark_start
	var wall_game:float=(frames-live_start)*tick_sec
	expect(session.d.cleared==first+count,"все вагоны в отрезке")
	expect(cleared_at>.0 or session.d.cleared==first+count,"конец")
	for k in range(first,last+1):expect(session.clear_fraction(k)==1.,"пропуск "+str(k+1))
	if last<499:expect(session.clear_fraction(last+1)==.0,"выезд за границу")
	if failed=="":
		await _advance(3)
		trace("Участок свободен")
		await _shot("finish")
		await restore_moving()
	_inventory()
	var kg:float=session.d.mined-before_mass
	var remote:float=session.d.shift_kg-before_shift
	if mode in ["shift","concurrent","watch"]:
		expect(absf(remote-kg)<.00001,"масса работы без водителя")
	elif mode=="pair":
		expect(remote>.00001 and remote<kg-.00001,"работа из кабины отдельно от второй смены")
	else:expect(absf(remote)<.00001,"нет дистанционного зачёта в кабине")
	var at_stop:float=session.d.money
	var to_deal:float=session.d.mined-session.d.melted
	var runout:float=session.d.elapsed
	while session.d.mined-session.d.sold>.001 and session.d.elapsed-runout<30. and failed=="":
		await _advance(1)
	var settlement:float=session.d.elapsed-runout
	_inventory()
	expect(absf(session.d.mined-session.d.sold)<.001,"полная продажа остатка")
	expect(absf(session.d.money+fees-session.d.earned-credit+seed_earn)<.001,"касса после продажи")
	# Считаем исходное поле отдельно, без воздействия на игровой маршрут.
	var original:=[0.,0.,0.,0.,0.,0.]
	var unused:=[]
	for i in range(first,last+1):
		var fresh=Field.new()
		fresh.setup(i,C.thickness(i),{})
		original[C.sort_id(i)]+=fresh.initial_kg
	for k in 6:
		var rest:float=original[k]-session.d.production[k]+mass0[k]
		unused.append(rest)
		expect(rest>-.001 and rest<=original[k]*Field.RESIDUE+.002,"остаток изморози "+C.ICE[k]+" "+str(rest))
	var score:={"mode":mode,"remote_kg":remote,"unpaid":unused,"stock_stop":to_deal,"cash_at_stop":at_stop,"melt_delay":settlement,"original":original,"first":first+1,"last":last+1,"cars":count,"machine_fee":fees,"cash":credit,"end":session.d.money,"income":session.d.earned-seed_earn,"before":preparation,"seconds":elapsed,"with_pause":wall_game,"cleared_at":cleared_at,"tonnes":kg*.001,"events":results,"loads":loads,"in_transit":int(mid),"missions":found,"side":return_at,"checks":checks,"clicks":bench_clicks,"mass_max_error":balance_err,"inventory_checks":verifications,"error":failed}
	var file=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(score,"\t"))
	file.close()
	_release()
	print(stem,"  Проверок ",checks,"  В пути ",elapsed,"  С подготовкой ",preparation+elapsed,"  Масса ",kg," кг  Максимальная ошибка ",balance_err)
	if failed!="":printerr("СБОЙ ",failed," ",session.d.cleared,"  ",player.position,"  ",scene.prompt())
	quit(0 if failed.is_empty() else 2)

func launch_shift(destination:int):
	scene.open_menu("map")
	ui._action("map_aim",destination)
	await tap("station_tab",2)
	await tap("shift_pick",5)
	await _shot("shift_order")
	await tap("shift_go",[5,destination])
	expect(scene.fleet.pilot.shift_active(),"вторая смена на линии")
	await _advance(3)
	trace("Уехала машина без водителя")

func launch_cab(destination:int):
	scene.open_menu("map")
	ui._action("map_aim",destination)
	await _shot("cab_order")
	await tap("pilot_go",[destination,true])
	expect(scene.fleet.pilot.active(),"водитель и автозахват")
	await _advance(3)
	trace("Кабина в пути")

func trace(label:String):
	var point:={"label":label,"time":session.d.elapsed,"cash":session.d.money,"clear":session.d.cleared,"trip":session.d.mined,"position":str(player.position),"rider":session.d.riding,"vehicle":scene.fleet.pilot.status(),"wing":scene.fleet.pilot.shift_status(),"trips":session.d.trips,"sold":session.d.sold}
	results.append(point)
	print(label,"   ",snappedf(session.d.elapsed,.01),"   ",session.d.cleared,"/500  ",C.money(session.d.money),"  ",session.d.riding)

func restore_moving():
	var before:Dictionary=session.d.duplicate(true)
	expect(scene.save_game() and scene.begin(true),"сохранение и возврат")
	loads+=1
	player=scene.player
	smelter=session.d.stations[0]
	for key in ["dockets","orders","permits","assignment","shift_kg","money","production","processed","crystals","lit","train","bag","sold"]:
		expect(before[key]==session.d[key],"изменено при загрузке "+key)

func side_visit(index:int):
	if failed!="":return
	var base:=Vector3(0.,0.,-C.STEP*index)
	scene.open_menu("map")
	ui._action("map_aim",index)
	await tap("move",index)
	await _advance(26)
	await _walk_inside(base+Vector3(3.43,0.,5.8))
	await _aim(base+L.HANDLE)
	await _advance(12)
	_press("interact")
	await _advance(62)
	expect(session.d.cars[index].get("open",false),"дверь рядом с работающей машиной")
	await _walk_inside(base+Vector3(0.,0.,5.8))
	await _walk_inside(base+Vector3(.0,.0,7.0))
	await _aim(base+J.HIT)
	await _advance(12)
	_press("interact")
	await _advance(4)
	expect(ui.page=="docket","дошёл до прибора")
	for action in STEPS[index]:await tap("order_part",action)
	await _shot("parallel_%03d"%(index+1))
	expect(J.has_site(session.d,index),"получение предмета")
	scene.close_menu()
	await restore_moving()
	await _advance(14)

func back_to_vortex():
	if failed!="":return
	# Вход через справочник маршрутов, без подстановки положения машины.
	scene.open_menu("map")
	scene.travel(first-1)
	await _advance(20)
	await _vehicle(5)
