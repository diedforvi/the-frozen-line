extends SceneTree
## Проверка эстафеты через главное игровое состояние и обычные такты физики.
## Исходная комплектация и полные склады заданы. Добыча и перевозка настоящие.
const Session=preload("res://core/session.gd")
const SAVE="user://relay_intake.sav"
var game
var run
var robot:Dictionary
var store:Dictionary
var initial_sorts:Array
var checks:=0
var failures:=0
var notices:=0

func _initialize()->void:
	root.unfocusable=true
	root.mouse_passthrough=true
	_start.call_deferred()

func expect(value:bool,note:String)->void:
	checks+=1
	if not value:
		failures+=1
		printerr("Расхождение · ",note)

func frames(count:int)->void:
	for tick in count:await physics_frame

func watch(message:String,_tone:String)->void:
	if "освободите приёмник" in message:notices+=1

func fixture()->void:
	game.begin()
	run.save_path=SAVE
	game.prefs.opts.autosave=false
	run.d.mods.relay=true
	run.d.mods.dispatch=true
	run.d.stations[0].active=false
	Session.Chapter.note_edge(run.d,true)
	Session.Chapter.finish(run.d,"switch",true)
	game.route.release_head()
	run.progress(0,1.,"bot")
	store=run.new_device(1,Vector3(8.,0.,-13.))
	robot=run.new_device(3,Vector3(8.,0.,-18.))
	game.logistics.set_zone(robot,0,1)
	robot.extend=true
	var capacity:float=run.room(store)
	store.stock=[10.,4.,5.,6.,7.,capacity-32.]
	game.logistics.layout_changed.emit()
	notices=0
	initial_sorts=accounted()

func accounted()->Array:
	var result:Array=run.d.processed.duplicate()
	for k in range(6):
		result[k]+=run.d.bag[k]-run.d.production[k]
		for s in run.d.stations+run.d.vehicles:
			result[k]+=s.stock[k]
	return result

func balanced(note:String)->void:
	var actual:=accounted()
	for k in range(6):
		expect(absf(actual[k]-initial_sorts[k])<.00001,note+" · сорт "+str(k))

func wait_drop()->void:
	for tick in 4200:
		if robot.trips>0:return
		await physics_frame
	expect(false,"Доставка за 70 игровых секунд")

func _before()->void:
	fixture()
	await frames(9)
	expect(robot.zone==1 and robot.active,"Старый пакет принял участок при единственном полном складе")
	for tick in 2100:
		if robot.phase=="blocked":break
		await physics_frame
	expect(robot.phase=="blocked" and Session.weight(robot.stock)>0.,"Старая игра добыла груз и остановилась")
	print("До правки · зона ",robot.zone+1," · ",robot.phase," · груз ",Session.weight(robot.stock)," кг")
	balanced("Старое поведение")

func _full()->void:
	fixture()
	await frames(150)
	expect(robot.active and robot.zone==0 and robot.phase=="await_capacity","Полный склад оставил эстафету в прежней зоне")
	expect(game.logistics.net.status(robot)=="Ждёт места для эстафеты","Состояние на карточке управления")
	expect(notices==1 and Session.weight(robot.stock)==0. and run.d.mined==0.,"Один запрос, лишней добычи нет")
	balanced("До освобождения склада")
	expect(game.save_game(),"Записано ожидание перед новым процессом")
	if DisplayServer.get_name()!="headless":
		game.open_menu("network",robot.id)
		await process_frame
		await RenderingServer.frame_post_draw
		expect(root.get_texture().get_image().save_png("user://relay_wait.png")==OK,"Снимок карточки ожидания")
		game.close_menu()

func _resume()->void:
	run.save_path=SAVE
	if not game.begin(true):
		expect(false,"Загрузка ожидания")
		return
	store=run.station(1)
	robot=run.station(2)
	initial_sorts=accounted()
	expect(not run.from_backup and robot.zone==0 and robot.phase=="await_capacity","Восстановлено прежнее ожидание")
	await frames(90)
	expect(notices==0 and robot.trips==0 and robot.zone==0,"После загрузки ещё ждёт молча")
	game.logistics.take(store)
	var prior:Array=store.stock.duplicate()
	await wait_drop()
	robot.active=false
	var delivered:float=robot.get("delivered",0.)
	expect(robot.zone==1 and delivered>0. and robot.trips==1,"После освобождения сам принял участок и сдал лёд")
	expect(absf(Session.weight(store.stock)-Session.weight(prior)-delivered)<.00001,"Один приход на склад")
	await frames(120)
	expect(robot.trips==1 and robot.get("delivered",0.)==delivered,"Остановка после первого рейса")
	balanced("Разгрузка после перезапуска")
	print("После загрузки · зона ",robot.zone+1," · рейсов ",robot.trips," · принято ",delivered," кг")

func _belt()->void:
	fixture()
	# Конец ленты за пределами рабочей дальности следующего вагона.
	store.pos=Vector3(8.,0.,-849.)
	store.anchor=store.pos
	var dst:Dictionary=run.new_device(1,Vector3(8.,0.,-871.))
	run.d.money=10000.
	expect(run.equip(1),"Покупка скребка перед монтажом сети")
	expect(game.logistics.link(store.id,dst.id),"Лента до внешнего склада")
	var belt:Dictionary=run.d.stations.back()
	belt.active=false
	await frames(72)
	expect(robot.phase=="await_capacity" and robot.zone==0,"При остановленной ленте склад полон")
	belt.active=true
	await frames(72)
	expect(robot.zone==1 and run.room(store)>0.,"Робот сам принял участок после пуска ленты")
	expect(Session.weight(belt.stock)+Session.weight(dst.stock)>0.,"Лёд ушёл по ленте")
	balanced("Работа ленты")
	print("Лента · зона ",robot.zone+1," · ушло со склада ",run.room(store)," кг")

func _second()->void:
	fixture()
	var other:Dictionary=run.new_device(1,Vector3(8.,0.,-23.))
	await wait_drop()
	robot.active=false
	expect(robot.zone==1 and notices==0 and run.room(store)<.000001,"Свободный соседний склад разрешил работу")
	expect(robot.trips==1 and other.stock==run.d.production,"Первая партия на другом складе по сорту")
	balanced("Второй склад")
	print("Второй склад · рейсов ",robot.trips," · принято ",Session.weight(other.stock)," кг")

func _deck()->void:
	fixture()
	var car:=Session.device(4,Vector3(8.,0.,-24.),4)
	car.vehicle=true
	run.d.vehicles.append(car)
	run.d.next_id+=1
	run.d.permits.deck=true
	car.active=false
	await frames(72)
	expect(robot.phase=="await_capacity","Недоступная машина не заменяет свободный склад")
	store.active=false
	await frames(90)
	expect(robot.active and robot.zone==0 and robot.phase=="await_capacity","Заказ остался в очереди, пока приёмники выключены")
	car.active=true
	car.stock[2]=run.room(car)
	initial_sorts=accounted()
	# Обе тяжёлые машины плавят лёд даже стоя. До первого такта печи
	# проверяем адрес с полным кузовом, затем разрешаем ей освободить место.
	expect(game.logistics.net.relay_intake(Vector3(0.,2.,-20.),837.)==game.logistics.net.RelayIntake.FULL,"В полном мобильном складе пока нет места")
	await wait_drop()
	robot.active=false
	expect(notices==1 and run.d.melted>0.,"Печь освободила место без повторного предупреждения")
	expect(robot.zone==1 and robot.trips==1 and Session.weight(robot.stock)+robot.get("delivered",0.)>0.,"Свободная платформа принимает первую партию")
	balanced("Мобильная приёмка")
	print("Передвижная платформа · рейсов ",robot.trips," · принято ",robot.get("delivered",0.)," кг")

func _start()->void:
	var modes:=OS.get_cmdline_user_args()
	if modes.size()!=1 or modes[0] not in ["before","wait","resume","cases"]:
		quit(2)
		return
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	run.notice.connect(watch)
	match modes[0]:
		"before":await _before()
		"wait":await _full()
		"resume":await _resume()
		"cases":
			await _belt()
			await _second()
			await _deck()
	print("RELAY_INTAKE ",modes[0]," checks=",checks," errors=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)
