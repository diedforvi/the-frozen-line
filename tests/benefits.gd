extends "res://tests/advanced_line.gd"
## Стенд эффекта. Документы и оборудование переносим из пройденных
## нарядов, сохраняя новую геометрию льда и задавая позиции и грузы.
const J=preload("res://core/work_orders.gd")
const R=preload("res://core/rarities.gd")
var earned:Dictionary={}
var metrics:={}
var suffix:=""
var waypoint:=0

func go():
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	run=scene.run
	ui=scene.ui
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	suffix=str(root.size.y) if metal else "logic"
	folder="res://.cache/benefits_"+suffix+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var finished=S.new()
	finished.save_path="user://dockets_logic.sav"
	if not finished.load_save() or finished.d.permits.size()!=8:
		printerr("Требуется исходное прохождение dockets")
		quit(2)
		return
	earned=finished.d
	await post()
	await hot()
	await docks()
	for tool in [8,9]:
		await echoes(tool)
	for a in ["north","sprint","primary","secondary"]:Input.action_release(a)
	print("Проверки ",good+bad,"  Ошибки ",bad,"  Загрузки ",loads,"  Кнопки ",clicks,"   ",metrics)
	var f=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":good+bad,"errors":bad,"loads":loads,"clicks":clicks,"figures":metrics},"\t"))
	f.close()
	scene.queue_free()
	await frames()
	quit(0 if bad==0 else 1)

func fresh():
	waypoint+=1
	run.save_path="user://benefits_"+suffix+"_"+str(waypoint)+".sav"
	check(scene.begin(false),"новый контрольный разрез")
	line=scene.logistics
	capital=29000000.
	spent=.0
	input=S.empty()
	run.d.sold=C.SALES[-1]
	run.d.money=capital
	for key in ["orders","dockets","permits","levels","mods","research","tools"]:
		run.d[key]=earned[key].duplicate(true)
	for key in run.d.permits:run.d.permits[key]=false
	run.d.mods.erase("swift")
	run.d.mods.erase("geyser")
	run.d.tool=1
	run.d.objective=false
	scene.player.switch()
	await frames(9)

func phys(ticks:int):
	for j in ticks:await physics_frame

func enable(n:int):
	var was:=J.active(run.d,J.TASKS[n].id)
	scene.open_menu("orders",n)
	var saved:Dictionary=run.d.duplicate(true)
	await phys(11)
	check(run.d==saved,"пауза с грузом и работой")
	await push("order_install",n)
	check(J.active(run.d,J.TASKS[n].id)!=was,"выключатель оснащения "+str(n))
	scene.close_menu()
	check_total()

func post():
	await fresh()
	for key in ["cars","ice","progress"]:
		run.d[key][0]=earned[key][0].duplicate(true) if key!="progress" else 1.
	run.d.cars[0].open=true
	run.d.cleared=1
	run.d.zone_clear[0]=1
	run.d.lit=1
	run.d.train=1.
	run.d.player=Vector3(4.04,.0,3.4)
	run.d.yaw=2.36
	run.d.pitch=-.05
	# Геометрию разреза надо загрузить до первой записи текущего поля.
	check(run.write_save() and scene.begin(true),"подключение расчищенной почты")
	line=scene.logistics
	check(scene.player.position.distance_to(machine(0).pos)>run.value("transfer"),"за пределами рукава")
	await phys(74)
	check(line.port_at(scene.player.position)==0,"лоток работает")
	var cap:float=run.value("bag")
	input=[.5,35.,.25,44.5,310.,cap-390.25]
	run.d.bag=input.duplicate()
	await spin(10)
	check(S.weight(run.d.bag)==cap,"без обратной почты нужен ручной перенос")
	await capture("port_off")
	var trips:int=run.d.trips
	await enable(0)
	await spin(15)
	check(S.weight(run.d.bag)<.001 and run.d.trips==trips+1,"авторазгрузка шести сортов")
	resume()
	await spin(450)
	check(run.d.trips==trips+1 and absf(run.d.melted-cap)<.001,"каждый сорт дошёл ровно один раз")
	metrics["полная_сумка_кг"]=cap
	await capture("port_return")

func lap(sprint:bool)->float:
	scene.player.warp(Vector3(6.39,.0,-43.),.0,.0)
	await phys(20)
	Input.action_press("north")
	if sprint:Input.action_press("sprint")
	await phys(35)
	var start:float=scene.player.position.z
	await phys(60)
	var metres:float=start-scene.player.position.z
	Input.action_release("north")
	Input.action_release("sprint")
	await phys(35)
	return metres

func hot():
	await fresh()
	run.d.orders.erase(7)
	run.d.dockets.erase(447)
	var a:=await lap(false)
	var b:=await lap(true)
	check(not R.can_see(run.d,489) and not J.known(run.d,7),"дальние работы ещё скрыты")
	await enable(1)
	await enable(2)
	resume()
	var c:=await lap(false)
	var d:=await lap(true)
	check(absf(a-c)<.01 and absf(1.18*b-d)<.02,"быстрее только бег")
	check(R.can_see(run.d,489) and J.known(run.d,7) and ui._atlas_lot()>=0,"атлас открыл дальние отметки")
	check(not scene.can_travel(489),"отметка не разрешает бесплатный перенос")
	metrics["шаг_и_бег"]=[a,b,c,d]
	scene.open_menu("map")
	ui._action("map_aim",489)
	await capture("atlas")
	scene.close_menu()
	await enable(2)
	resume()
	check(not R.can_see(run.d,489),"выключение атласа сохраняется")

func docks():
	await fresh()
	scene.player.warp(Vector3(7.7,.0,-1475.),PI,.0)
	await phys(9)
	scene.fleet.call_vehicle(5)
	var v=run.vehicle(5)
	check(not v.is_empty(),"вызов машины")
	if v.is_empty():return
	spent+=C.VEHICLES[5][1]
	install(1,1,Vector3(8.15,.0,-1444.))
	install(2,4,Vector3(7.66,.0,-1437.))
	line.set_zone(machine(2),72,1)
	put(machine(1),[40.,50.,60.,70.,80.,90.])
	await spin(116)
	check(machine(2).phase=="blocked" and S.weight(machine(2).stock)==390.,"до установки груз ждёт в 1,4 км от базы")
	await capture("deck_off")
	await enable(4)
	await spin(24)
	check(machine(2).phase=="unload" and machine(2).destination==-105,"курс на борт «Вихря»")
	await capture("deck_loading")
	resume()
	check(machine(2).destination==-105 and S.weight(machine(2).stock)==390.,"адрес и шесть сортов после возврата")
	await spin(433)
	check(machine(2).delivered==390. and machine(2).trips==1,"один рейс")
	check(machine(0).stock==S.empty() and run.d.processed==input,"вся партия на борту растаяла")
	check(run.d.sold-C.SALES[-1]==390.,"продажа с борта")
	metrics["палуба_кг"]=machine(2).delivered
	metrics["палуба_руб"]=run.d.earned
	resume()
	await spin(46)
	check(machine(2).trips==1 and run.d.processed==input,"повтора продажи нет")
	await capture("deck_result")

func press(act:String):
	var e:=InputEventAction.new()
	e.action=act
	e.pressed=true
	scene._input(e)
	e.pressed=false
	scene._input(e)

func strike(tool:int,mirrored:bool,gap:float)->Vector2:
	await fresh()
	run.d.levels.bag=6
	run.d.levels.width=0
	run.d.levels.power=0
	run.d.levels.hold=1
	run.d.tool=tool
	scene.player.switch()
	var idx:=270
	var cap:float=run.value("bag")
	if gap>0.:
		input[0]=cap-gap
		run.d.bag[0]=cap-gap
	scene.player.warp(Vector3(7.46,.0,-C.STEP*idx),PI*.5,.014)
	await phys(42)
	if mirrored:await enable(5)
	resume()
	await phys(27)
	var before:float=scene.route.fields[idx].remaining_kg()
	var hits:int=run.d.hits
	# Не отпускаем мышь после кнопки меню.
	scene.open_menu("pause")
	Input.action_press("primary")
	await push("back")
	await phys(103)
	check(ui.page=="" and run.d.hits==hits and scene.player.wait_release,"зажатая кнопка интерфейса не начинает серию")
	Input.action_release("primary")
	await phys(4)
	press("secondary")
	await phys(40)
	var kg:float=run.d.manual
	var bonus:float=scene.player.miner.reflected
	print("Оба борта ",tool,"  ",mirrored,"  ",gap,"  ",kg,"  ",bonus,"   ",cap)
	check(kg>.001 and run.d.hits==hits+1,"один оплаченный удар")
	check(S.weight(run.d.bag)<=cap+.001,"обе выемки поместились")
	check(absf(scene.route.fields[idx].remaining_kg()+kg-before)<.002,"списание выемки с обоих бортов")
	check(absf(S.weight(run.d.production)-kg)<.002,"однократное зачисление за обе стороны")
	if gap>0.:check(absf(kg-gap)<.01,"не добыли лишнего с другого борта")
	if not mirrored:check(bonus==.0,"без прибора нет отражения")
	if mirrored and gap==.0:await capture("echo_"+str(tool))
	check_total()
	var bag:Array=run.d.bag.duplicate()
	resume()
	await phys(24)
	check(bag==run.d.bag and J.active(run.d,"echo")==mirrored,"вместимость и подключение после возврата")
	check(absf(scene.route.fields[idx].remaining_kg()+kg-before)<.002,"обе выемки пережили сохранение")
	return Vector2(kg,bonus)

func echoes(tool:int):
	var start:=await strike(tool,false,.0)
	var both:=await strike(tool,true,.0)
	check(both.y>.0 and both.x>start.x and absf(start.x+both.y-both.x)<.004,"вторая волна ценна на нетронутом разрезе")
	var last:=await strike(tool,true,start.x+minf(1.,both.y))
	check(absf(last.y-minf(1.,both.y))<.003,"остаток занимает только зеркальная выемка")
	metrics[str(tool)]=[start.x,both.x,both.y,last.x,last.y]
