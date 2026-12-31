extends "res://tests/ui_game.gd"
## Монтаж и полный путь партий через производственный такт, без прямых
## вызовов line_tick / redirect / melt. Ускоренная физика, стартовый капитал
## и первые запасы заданы. Филиалы строятся через кассу, настройка на Metal
## проходит через прямоугольники реально отрисованных кнопок.
var metal:=false
var line
var input:=[0.,0.,0.,0.,0.,0.]
var capital:=5500000.
var spent:=0.
var sold:=0.
var loads:=0
var phases:=[]
var credits:=0.
var pump_test:=false
var prechange:=false
var snapshot:={}
var deposited:=0.
var began:=0

func _initialize():
	root.unfocusable=true
	metal=DisplayServer.get_name()!="headless"
	if metal:
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("go")

func machine(id:int) -> Dictionary:
	return run.station(id)

func ready_menu(id:int) -> void:
	scene.open_menu("network",id)
	await frames(3)
	check(run.d.stations[ui.selected].id==id,"выбрано оборудование "+str(id))

func push(key:String,data=null):
	if metal:await action(key,data)
	else:
		ui._action(key,data)
		await frames(2)

func capture(tag_name:String):
	if metal:await snap(tag_name)

func check_total():
	var total=run.d.processed.duplicate()
	for k in range(6):
		total[k]+=run.d.bag[k]
		for s in run.d.stations+run.d.vehicles+[run.d.swift]+run.d.swift.get("wing",[]):
			total[k]+=s.stock[k]
		check(absf(total[k]-input[k]-run.d.production[k])<.0005,"суммарная масса "+C.ICE[k]+" "+str(total[k])+" ожидается "+str(input[k]+run.d.production[k]))
	var cost:=.0
	for k in 6:cost+=run.price_per_litre(k)*run.d.processed[k]
	for s in run.d.stations:cost-=s.bill
	check(absf((run.d.money-capital+spent)-(cost+run.d.network_contracts*2500.))<.001,"сумма в кассе "+str(run.d.money-capital+spent)+" и цена партий "+str(cost))
	check(absf(run.d.earned-cost-run.d.network_contracts*2500.)<.001,"накопленный доход")

func put(s:Dictionary,values:Array) -> void:
	for k in 6:
		input[k]+=values[k]
		s.stock[k]+=values[k]
	check_total()

func buy(key:String):
	var price:int=run.quote(key)
	var ok:bool=run.improve(key) if key in C.UPGRADES else (run.invest(key) if key in S.P.DB else run.prototype(key))
	if ok:spent+=price
	check(ok and price>0,"покупка "+key)
	check_total()

func install(id:int,kind:int,p:Vector3):
	var paid:bool=line.build(kind,p)
	if paid:spent+=C.BUILD[kind][1]
	check(paid and machine(id).kind==kind,"постройка № "+str(id))
	check_total()

func belt(a:int,b:int,allowed:bool=true):
	var cost:float=run.d.money
	var made:bool=line.link(a,b)
	check(made==allowed,"линия %d→%d"%[a,b])
	if made:spent+=C.BUILD[2][1]
	else:check(cost==run.d.money,"отказ без списания")
	check_total()

func resume():
	var money:float=run.d.money
	var stored:Array=run.d.stations.duplicate(true)
	var ranks:Dictionary=run.d.research.duplicate(true)
	check(scene.save_game() and scene.begin(true),"загрузка")
	line=scene.logistics
	loads+=1
	check(run.d.research==ranks and run.d.money==money,"вернулись баланс и покупки")
	check(run.d.stations==stored,"вернулись все отправления и настройки")
	check_total()

func spin(ticks:int):
	var start:float=run.d.elapsed
	for j in ticks:await physics_frame
	check(run.d.elapsed>=start+.01,"игра идёт")
	check_total()

func event(name_text:String):
	var event_data:={"stage":name_text,"elapsed":run.d.elapsed,"paid":spent,"balance":run.d.money,"sales":run.d.earned,
		"settled":run.d.processed.duplicate(),"total":input.duplicate(),"network":run.d.network_litres,"tanks":run.d.network_contracts}
	for s in run.d.stations:
		event_data[str(s.id)]={"state":line.net.status(s),"kg":s.stock.duplicate(),"runs":s.get("reroutes",0),"delivered":s.get("delivered",0.),"mask":line.net.accepts(s)}
	phases.append(event_data)
	print(name_text,"  ",snappedf(run.d.elapsed,.01),"  ",C.mass(S.weight(run.d.processed)),"  ",snappedf(run.d.earned,.01)," ₽")

func send_batch(values:Array):
	for k in 6:
		run.d.bag[k]+=values[k]
		input[k]+=values[k]
	check(S.weight(run.d.bag)<=run.value("bag"),"вместимость тестового рюкзака")
	var e:=InputEventAction.new()
	e.action="transfer"
	e.pressed=true
	scene._input(e)
	e.pressed=false
	scene._input(e)
	check(S.weight(run.d.bag)<.00001,"передача рюкзака через действие R")
	check_total()

func go():
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	var suffix:=str(root.size.y) if metal else "logic"
	folder="res://.cache/north_"+suffix+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	run.save_path="user://network_advanced_"+suffix+".sav"
	scene.begin(false)
	scene.prefs.opts.autosave=false
	line=scene.logistics
	began=Time.get_ticks_msec()
	run.d.money=capital
	run.d.sold=1110000.
	check(run.equip(1),"скребок")
	spent+=C.TOOLS[1][1]
	scene.player.warp(Vector3(5.,.04,-13.68),-1.42,-.19)
	await frames(10)
	install(1,1,Vector3(7.,0.,-13.))
	install(2,0,Vector3(9.,0.,-34.))
	belt(1,0)
	belt(1,2,false)
	line.net.toggle(machine(3),4)
	check(line.net.accepts(machine(3))==63,"фильтр закрыт до покупки")
	await ready_menu(3)
	if metal:check(_has("sort").is_empty(),"до покупки фильтры недоступны")
	await capture("one")
	scene.close_menu()
	send_batch([4.,5.,6.,7.,8.,9.])
	await spin(27)
	check(machine(3).travel>0. and S.weight(machine(3).stock)==39.,"первая лента с шестью сортами")
	var speed0:float=line.net.line_speed()
	await spin(254)
	check(S.weight(run.d.processed)>=38.999 and machine(3).delivered==39.,"прямая линия до узла")
	check(machine(2).bill==0.,"нет второй линии")
	event("До покупки")
	buy("line")
	buy("line")
	buy("transfer")
	buy("dispatch")
	buy("line_buffer")
	buy("line_pulse")
	check(line.net.line_speed()>speed0,"ускорились ролики")
	check(run.room(machine(1))==4.*run.value("tank"),"высотный склад")
	belt(1,2,false)
	buy("line_span")
	buy("line_hub")
	buy("line_remote")
	await ready_menu(1)
	await push("dispatch")
	await push("remote_link",1)
	await capture("office")
	await push("remote_link",2)
	if not machine(4).is_empty():spent+=C.BUILD[2][1]
	check(not machine(4).is_empty(),"вторая лента из диспетчерской")
	belt(1,2,false)
	install(5,1,Vector3(6.7,0.,-71.))
	belt(1,5)
	belt(5,1,false)
	belt(5,2)
	install(8,1,Vector3(7.85,.0,-3.3))
	belt(1,8,false)
	belt(5,8)
	belt(8,1,false)
	check(line.net.branches[1].size()==3,"ограничение трёх выходов, циклы проверены по разным веткам")
	await ready_menu(6)
	await push("sort",[6,-2])
	for pair in [[3,[0,3,5]],[4,[1,2,4]]]:
		await ready_menu(pair[0])
		await push("sort",[pair[0],-2])
		for k in pair[1]:await push("sort",[pair[0],k])
	check(line.net.accepts(machine(3))==41 and line.net.accepts(machine(4))==22,"первый сортировочный план")
	check(line.net.accepts(machine(6))==0,"третий выход закрыт по сортам")
	var grouped:=[102.,137.,55.,91.,66.,221.]
	scene.close_menu()
	send_batch(grouped)
	await spin(18)
	check(machine(3).stock==[102.,0.,0.,91.,0.,221.],"группа на первую печь")
	check(machine(4).stock==[.0,137.,55.,0.,66.,0.],"группа на вторую печь")
	await ready_menu(3)
	var before:Dictionary=run.d.duplicate(true)
	await capture("filter")
	await frames(11)
	check(before==run.d,"распределение на паузе")
	await push("sort",[3,-2])
	check(machine(3).stock[5]==221.,"отключение фильтра не отменяет занятую партию")
	await push("sort",[3,-1])
	await ready_menu(4)
	await push("sort",[4,-1])
	await push("standby",[4,true])
	await capture("backup")
	resume()
	await spin(230)
	check(machine(3).delivered==453. and machine(4).delivered==258.,"после загрузки все шесть сортов доставлены")
	check(run.d.processed==[106.,142.,61.,98.,74.,230.],"плавка по сортам")
	event("Разделение по сортам")
	await ready_menu(1)
	await capture("outputs")
	scene.close_menu()
	var baseline:float=machine(4).delivered
	send_batch([.0,.0,330.,.0,.0,.0])
	await spin(36)
	check(machine(3).travel>.09 and S.weight(machine(4).stock)<.001 and S.weight(machine(3).stock)==330.,"запасной выход ждёт")
	await ready_menu(0)
	await push("toggle",machine(0))
	scene.close_menu()
	await spin(8)
	check(machine(3).get("reversing",false),"приёмник выключен в пути, груз пошёл назад")
	await ready_menu(3)
	await capture("reverse")
	event("Отказ на середине пути")
	resume()
	await spin(262)
	check(machine(4).delivered==baseline+330. and S.weight(machine(3).stock)==.0,"резерв получил груз основной ленты")
	check(machine(3).get("reroutes",0)==1,"единственный возврат")
	event("Доставлен резервному приёмнику")
	put(machine(1),[.0,55.,.0,.0,.0,.0])
	await spin(25)
	check(machine(4).stock[1]==55.,"закрытая печь пропущена при погрузке")
	await ready_menu(4)
	await push("reclaim",4)
	check(not machine(4).active and machine(1).stock[1]==55.,"ручной возврат на склад")
	await push("toggle",machine(4))
	await ready_menu(0)
	await push("toggle",machine(0))
	scene.close_menu()
	await spin(170)
	check(machine(3).delivered==508.,"восстановлен обычный маршрут")
	await combined()
	check_total()
	event("Конец контроля")
	var f:=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":good,"errors":bad,"loads":loads,"clicks":clicks,"events":phases,"sec":(Time.get_ticks_msec()-began)*.001},"\t"))
	f.close()
	print("Север · ",good," проверок, ",bad," ошибок, ",loads," загрузок, ",clicks," нажатий")
	if bad>0:quit(2)
	else:scene._exit_clean()

func combined():
	buy("line_pump")
	buy("line_furnace")
	buy("line_vault")
	var first:=machine(0)
	var other:=machine(2)
	test_multiplier(first,2.)
	buy("line_furnace")
	test_multiplier(other,3.)
	await ready_menu(0)
	await capture("triple")
	scene.close_menu()
	line.net.index()
	var car:=S.device(0,Vector3(7.4,0.,-12.),0)
	car.vehicle=true
	run.d.vehicles.append(car)
	put(car,[410.,0.,0.,0.,0.,0.])
	run.toggle_part("line_pump")
	await spin(27)
	check(car.stock[0]==410.,"насос выключен")
	run.toggle_part("line_pump")
	await spin(13)
	check(S.weight(car.stock)<.001 and machine(1).pumped==410.,"машина разгружена сквозь склад")
	await spin(211)
	resume()
	buy("auto")
	buy("line")
	buy("line_pulse")
	check(run.d.network_contracts==0,"до 20 000 л выплаты нет")
	var batch:=[3951.,5993.,7118.,4831.,4550.,9785.]
	put(machine(1),batch)
	await spin(59)
	resume()
	await spin(840)
	check(run.d.network_contracts==1,"премия после 20 000 л")
	check(absf(run.d.network_litres-16638.)<.002,"остаток сетевых партий")
	check(S.weight(machine(1).stock)==.0 and S.weight(machine(3).stock)==.0,"очередь складов опустела")
	var amount:float=run.d.money
	resume()
	await spin(180)
	check(absf(run.d.money-amount)<.001 and run.d.network_contracts==1,"нет повторной выплаты")
	await ready_menu(4)
	await capture("after")
	scene.close_menu()

func test_multiplier(s:Dictionary,value:float):
	check(line.net.multiplier(s)==value,"число котлов")

