extends "res://tests/ui_game.gd"
## Изолированная проверка физической границы на локомотиве.
## Не прохождение. Положение машин и допуск после узловой почты задаются здесь.
const Story=preload("res://core/chapter.gd")
const NOSE=Vector3(0.,2.2,-9989.)
var machine:Dictionary
var delivered:=.0
var initial:=.0
var sort_id:=0

func _initialize():
	root.unfocusable=true
	call_deferred("go")

func strike(p:Vector3,r:Vector3,amount:float,id:String)->float:
	var mass:float=scene.route.mine(499,p,r,amount,id,Vector3.UP,Vector3(.32,.23,-.83))
	machine.stock[sort_id]+=mass
	delivered+=mass
	return mass

func go()->void:
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	run.save_path="user://chapter_guard.sav"
	scene.begin()
	scene.open_menu("pause")
	var post=scene.route.fields[0]
	check(post.has_ice(Vector3(1.62,1.88,5.8)),"ледяная кромка в начале")
	var other:float=scene.route.mine(0,Vector3(1.85,2.,-3.5),Vector3.ONE*.66,18.,"player")
	run.d.bag[run.ice_kind(0)]+=other
	check(other>0. and not run.d.chapter.ribbon,"удар вдали от двери не освобождает бумагу")
	var edge:float=scene.route.mine(0,Vector3(1.62,1.88,5.8),Vector3.ONE*.39,16.,"player")
	run.d.bag[run.ice_kind(0)]+=edge
	check(edge>0. and run.d.chapter.ribbon,"фактическая выемка у ручки")
	machine=S.device(5,Vector3(7.,0.,-9980.),1)
	run.d.stations.append(machine)
	run.d.next_id=2
	sort_id=run.ice_kind(499)
	var field=scene.route.field_for_worker(499)
	initial=field.total_kg()
	var front:int=field._field.guard_plane(Story.NOSE)
	var stop:int=front*field._field.dimensions.x*field._field.dimensions.y
	var before:PackedFloat32Array=field._field.values.slice(0,stop)
	check(strike(NOSE,Vector3(.38,.47,.59),150.,"bot")==0.,"удар внутри закрытого участка")
	for i in 12:
		var q:=strike(NOSE+Vector3(.8,0.,1.4),Vector3(1.4,1.81,1.35),85.1+i,"line")
		check(q>=0. and q<=85.101+i,"ограничение по вместимости")
	check(strike(NOSE,Vector3.ONE*26.,1.e6,"bot")>0.,"широкий срез")
	check(field._field.values.slice(0,stop)==before,"каждая защищённая ячейка сохранена")
	check(field.guard_only() and run.d.chapter.crew_hold,"в доступной зоне лёд кончился")
	var residue:float=field.remaining_kg()
	check(run.d.cleared==0 and run.d.money==0. and not field.is_clear() and run.clear_fraction(499)<1.,"нет ранней отметки и награды")
	check(residue>0. and absf(initial-delivered-residue)<.001,"сохранение массы")
	for source in ["line","wave","player","bot","vehicle"]:
		check(strike(NOSE,Vector3.ONE*32.,1.e6,source)==0.,"преграда для "+source)
	print("Срезы до допуска   %.4f из %.4f кг, закрытая часть %.4f кг, сорт %d"%[delivered,initial,residue,sort_id])
	check(scene.save_game() and scene.begin(true),"запись и загрузка")
	scene.open_menu("pause")
	machine=run.station(1)
	check(not machine.is_empty() and absf(machine.stock[sort_id]-delivered)<.001,"после загрузки груз")
	check(run.d.chapter.crew_hold and Story.held(run.d),"после загрузки ограждение")
	field=scene.route.field_for_worker(499)
	check(field.guard_only() and absf(field.remaining_kg()-residue)<.001,"после загрузки граница")
	var stock:Array=machine.stock.duplicate()
	machine.stock=S.empty()
	scene.logistics._drill(machine,.5,true)
	check(machine.phase=="permit" and machine.active,"робот ждёт допуска")
	machine.stock=stock
	run.d.best=499
	scene.travel(499)
	scene.open_menu("pause")
	field=scene.route.fields[499]
	check(field.guard_only() and field.intersects_box(AABB(NOSE-Vector3(4.,2.,.4),Vector3(8.,5.,1.2))),"реальная преграда вблизи")
	check(not field.intersects_box(AABB(NOSE+Vector3(-3.,-2.,11.),Vector3(6.,5.,6.))),"у дверей ограждения нет")
	Story.finish(run.d,"intro",true)
	Story.finish(run.d,"switch",false)
	for i in [6,20,65]:Story.expose(run.d,i,"bot")
	# Имитируем оборванный звонком разговор о первой оплате. Он может
	# совпасть с завершением почтового автоматикой вдали от игрока.
	var timeline:Dictionary=run.d.chapter
	Story.offer(run.d,"water")
	Story.offer(run.d,"board")
	timeline.radio.erase("water")
	timeline.radio.push_front("water")
	timeline.cursor=1.28
	Story.finish(run.d,"phone",true)
	check(timeline.radio.front()=="complete" and timeline.cursor==0. and timeline.reaction>3.,"первая связь имеет приоритет")
	check(timeline.pending.get("water",.0)==1.28 and "board" in timeline.radio and Story.valid(timeline),"после связи разговоры не потеряны")
	scene.route.release_head()
	check(Story.held(run.d) and run.d.chapter.crew_hold and field.guard_only(),"первый звонок не снимает защиту")
	run.d.chapter.receiver=1
	Story.finish(run.d,"exchange",true)
	scene.route.release_head()
	check(Story.held(run.d) and field.guard_only() and not Story.may_start(run.d),"одной узловой почты недостаточно")
	preload("res://tests/line_fixture.gd").clearances(run.d)
	scene.route.release_head()
	check(not Story.held(run.d) and not run.d.chapter.crew_hold,"допуск снят")
	# Сложенный при первом срезе груз оставляем на месте. Робот получает
	# прежнее задание без нового включения после снятия запрета.
	var parked:Array=machine.stock
	machine.stock=S.empty()
	for frame in 720:
		if scene.logistics._drill(machine,1./60.,true) and S.weight(machine.stock)>.0:break
	var cut:float=S.weight(machine.stock)
	check(cut>0. and machine.stock[sort_id]==cut and machine.active,"робот продолжил прежний заказ")
	machine.stock[sort_id]+=parked[sort_id]
	delivered+=cut
	check(strike(NOSE,Vector3.ONE*22.,1.e6,"bot")>0.,"остаток добывается")
	check(field.is_clear() and run.d.cleared==1 and run.d.money>0.,"одна отметка и выплата")
	var paid:float=run.d.money
	check(strike(NOSE,Vector3.ONE*25.,1.e6,"line")==0. and run.d.money==paid,"нет второй выплаты")
	var rime:float=run.car_data(499).get("rime_kg",0.)
	check(absf(initial-delivered-rime)<.001,"снятый лёд и изморозь")
	check(scene.save_game() and scene.begin(true) and Story.may_start(run.d),"допуск сохраняется")
	print("После допуска   %.4f кг, изморозь %.4f кг, оплата %.2f ₽"%[delivered,rime,paid])
	print("Граница состава   ",good," проверок, ошибок ",bad)
	scene.queue_free()
	await frames(5)
	quit(0 if bad==0 else 1)
