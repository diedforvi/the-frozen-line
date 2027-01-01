extends "res://tests/rarities.gd"
## Повторное прохождение в любом порядке на копии честного результата 500/500.
## Ускоренный ввод, без вызова touch, телепортации внутрь или выдачи денег.
const J=preload("res://core/work_orders.gd")
const STEPS={
	0:[0],1:[0],5:[1,2],31:[0,0,0,1],109:[0],126:[0,1,0],
	179:[0],202:[1,1,0,1,0,1,1,0],218:[0,1],221:[0],257:[0,0,0,1],
	284:[0],329:[0,1,1,1,1],395:[0],423:[1,0,1,2],447:[0]
}
var loads:=0
var completed:=[]
var fees:=0.
var free_gems:=0
var credit:=0.
var start_gems:=0
var seed_stats:={}
var seed_earn:=.0
var ramp:=.0
var ramp_due:=false
var reverse:=false
var show_all:=false

func tap(act:String,arg=null):
	if failed!="":return
	if not graphical:
		ui._action(act,arg)
		return
	for k in range(3):await process_frame
	var b:=[]
	for bit in ui.buttons:
		if bit[1]==act and (arg==null or arg==bit[2]):
			b=bit
			break
	if b.is_empty():
		_fail("Кнопка %s %s не найдена в №%d, экран %s"%[act,str(arg),ui.work_id+1,ui.page])
		return
	var e:=InputEventMouseButton.new()
	e.pressed=true
	e.position=b[0].get_center()
	e.button_index=MOUSE_BUTTON_LEFT
	scene._input(e)
	e.pressed=false
	scene._input(e)
	bench_clicks+=1

func restore():
	var before:Dictionary=session.d.duplicate(true)
	expect(scene.save_game() and scene.begin(true),"повторный запуск")
	loads+=1
	player=scene.player
	smelter=session.d.stations[0]
	await _advance(20)
	for key in ["dockets","orders","permits","assignment","money","production","processed","crystals","finds","lit","train","bag"]:
		expect(before[key]==session.d[key],"изменено после загрузки "+key)

func purchase(key:String):
	if session.tier(key)>0:return
	var price:int=session.quote(key)
	var ok:bool=session.improve(key) if key in C.UPGRADES else (session.invest(key) if key in S.P.DB else session.prototype(key))
	if ok:
		if key in S.Tech.EXTRAS:free_gems-=price
		else:fees+=price
	expect(ok and price>0,"покупка "+key)

func go():
	graphical=DisplayServer.get_name()!="headless"
	reverse="reverse" in OS.get_cmdline_user_args()
	show_all="all" in OS.get_cmdline_user_args()
	var suffix:=(str(root.size.y) if graphical else "logic")+("_back" if reverse else "")
	folder="res://.cache/jobs_"+suffix+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	ui=scene.ui
	session=scene.run
	session.save_path=TEST_SAVE
	started=Time.get_ticks_msec()
	if not scene.begin(true):
		printerr("Требуется полное прохождение end_to_end")
		quit(2)
		return
	session.save_path="user://dockets_"+suffix+".sav"
	player=scene.player
	smelter=session.d.stations[0]
	await _advance(20)
	tick_sec=1./Engine.physics_ticks_per_second
	credit=session.d.money
	ramp_due=not session.d.first_ramp
	seed_earn=session.d.earned
	start_gems=session.d.crystals
	var initial:float=session.d.mined
	expect(session.d.lit==500,"база пройдена")
	expect(session.d.orders.is_empty(),"наряды ранее не выполнены")
	if session.d.riding>=0:_press("interact")
	for key in ["cargo","speed","pilot","pilot_cruise","pilot_brake","pilot_scan","pilot_roof","pilot_blade","line","transfer","dispatch","sonar","geyser","heat_reserve","heat_drive","heat_nozzle","heat_idle","heat_boost"]:purchase(key)
	var indices:Array=STEPS.keys()
	if reverse:indices.reverse()
	scene.open_menu("archive")
	await tap("tab","orders")
	await tap("order_pick",0)
	await _shot("workbook")
	await tap("order_track",0)
	expect(ui.page=="" and session.d.assignment==0,"закрепление")
	for index in indices:
		title="№ %03d"%(index+1)
		if failed!="":break
		await visit_point(index)
		expect(absf(credit+ramp-fees-session.d.money)<.0001,"баланс денег")
		expect(session.d.crystals==start_gems+free_gems,"баланс кристаллов")
		expect(is_equal_approx(initial,session.d.mined),"задания не создают лёд")
		expect(absf(session.d.earned-seed_earn-ramp)<.0001,"доход не подставлен")
	if failed=="":
		expect(session.d.orders.size()==8 and completed.size()==8,"все наряды")
		expect(session.d.assignment==-1,"отметка снята")
		expect(session.d.dockets.size()==STEPS.size(),"нет пропущенных объектов")
		await restore()
		for q in 8:
			expect(J.active(session.d,J.TASKS[q].id),"восстановлена установка")
		scene.open_menu("orders",3)
		await _shot("radio")
		await tap("order_pick",7)
		await _shot("lights")
		scene.close_menu()
		await _advance(18)
		expect(scene.route.cars[indices[-1]].has_node("Огни") and scene.route.cars[indices[-1]].get_node("Огни").visible,"видимые лампы")
		if graphical:
			# Время и точка осмотра заданы только после проверки маршрута.
			session.d.clock=23.55
			session.d.weather=1
			var base:=Vector3(0.,0.,-C.STEP*indices[-1])
			player.warp(base+Vector3(8.61,.0,7.5),-.0,.0)
			await _aim(base+Vector3(0.,2.34,-5.7))
			await _advance(232)
			await _shot("garland")
			scene.open_menu("orders",7)
			await tap("order_install",7)
			scene.close_menu()
			await _advance(30)
			await _shot("no_garland")
			scene.open_menu("orders",7)
			await tap("order_install",7)
			scene.close_menu()
			expect(absf(credit+ramp-fees-session.d.money)<.0001,"оформление не оплачивается повторно")
		await restore()
	_release()
	var data=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	data.store_string(JSON.stringify({"checks":checks,"clicks":bench_clicks,"loads":loads,"completed":completed,"gems":free_gems,"start_balance":credit,"fees":fees,"ramp":ramp,"cash":session.d.money,"dockets":session.d.dockets,"permits":session.d.permits,"error":failed,"steps":frames,"metres":walked},"\t"))
	data.close()
	print("ORDERS checks=",checks," errors=",int(not failed.is_empty())," clicks=",bench_clicks," loads=",loads," fees=",fees," order=",completed)
	if failed!="":printerr("НЕВЕРНО ",failed," ",player.position," ",scene.prompt())
	quit(0 if failed.is_empty() else 2)

func to_site(index:int)->void:
	scene.open_menu("map")
	ui._action("map_aim",index)
	await tap("move",index)

func visit_point(index:int):
	var base:=Vector3(0.,0.,-C.STEP*index)
	var n:=J.order(index)
	var entry:Dictionary=J.TASKS[n]
	expect(index in entry.at,"план участка")
	await to_site(index)
	await _advance(36)
	if failed!="":return
	if not session.d.cars.get(index,{}).get("open",false):
		await _walk_inside(base+Vector3(3.43,0.,5.8))
		await _aim(base+L.HANDLE)
		await _advance(16)
		_press("interact")
		await _advance(65)
	if index==0 and ramp_due:
		expect(session.d.first_ramp,"выплата за трап")
		ramp=25.
	expect(session.d.cars.get(index,{}).get("open",false) and not scene.route.ramp_blocked(index),"входная дверь")
	if failed!="":return
	await _walk_inside(base+Vector3(0.,0.,5.79))
	await _walk_inside(base+Vector3(.0,.0,7.04))
	await _aim(base+J.HIT)
	await _advance(32)
	if failed!="":return
	if show_all or index in [0,5,31,202,329]:await _shot("desk_%03d"%(index+1))
	expect(not player.cross.is_empty() and player.cross.collider.get_meta("action","")=="docket","предмет под лучом")
	if failed!="":return
	_press("interact")
	await _advance(4)
	expect(ui.page=="docket" and ui.work_id==index,"предмет")
	if show_all or index in [0,5,31,202,329]:await _shot("card_%03d"%(index+1))
	var values:Array=STEPS[index]
	var time:float=session.d.elapsed
	var k:=0
	for op in values:
		if failed!="":return
		await tap("order_part",op)
		k+=1
		expect(time==session.d.elapsed,"пауза в наряде")
		if k==1 and values.size()>1:
			expect(not J.has_site(session.d,index),"не принял ошибку")
			_press("menu")
			await restore()
			_press("interact")
			await _advance(4)
			expect(ui.page=="docket","возврат к предмету")
			time=session.d.elapsed
		if index==202 and k==7:await _shot("key")
	if failed!="":return
	expect(J.has_site(session.d,index),"не принято действие")
	if index in [31,5,202]:await _shot("done_%03d"%(index+1))
	var gems:int=prize_balance()
	var cash:float=session.d.money
	ui._action("order_part",0)
	expect(gems==prize_balance() and cash==session.d.money,"повторное нажатие")
	if J.next(session.d,n)<0:
		completed.append(n)
		free_gems+=n+1
		expect(session.d.orders[n].finished,"наряд закончен")
		await tap("order_page",n)
		await _shot("order_%02d"%(n+1))
		if entry.price>0:
			expect(not J.active(session.d,entry.id),"ждёт оплаты")
			await tap("order_install",n)
			fees+=entry.price
		expect(J.active(session.d,entry.id),"включена награда")
		await tap("order_install",n)
		expect(not J.active(session.d,entry.id),"выключена")
		await tap("order_install",n)
		expect(J.active(session.d,entry.id),"повторное включение")
		scene.close_menu()
		await restore()
		_press("interact")
		await _advance(5)
		ui._action("order_part",0)
		expect(gems==prize_balance() and absf(credit-fees+session.d.earned-seed_earn-session.d.money)<.0001,"не повторил после загрузки")
	scene.close_menu()
	await _walk_inside(base+Vector3(.0,.0,5.8))
	await _walk_inside(base+Vector3(3.41,.0,5.8))
	print("Вагон ",index+1,"  ",J.SITES[index][0],"  Готово ",J.count(session.d,n),"  ",C.money(session.d.money))
