extends SceneTree
## Постановочные проверки старого формата и техники. Для чистого
## прохождения служат station_trip и station_return.
const S=preload("res://core/session.gd")
const C=preload("res://station/course.gd")
var game
var run
var course
var checks:=0
var bad:=0

func _initialize()->void:
	# Проверяем реальный путь до создания сцены и первой записи.
	if not "/.cache/" in OS.get_user_data_dir().replace("\\","/"):
		printerr("Требуется отдельный тестовый профиль внутри .cache")
		quit(2)
		return
	root.unfocusable=true
	root.mouse_passthrough=true
	if DisplayServer.get_name()!="headless":DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("go")

func test(ok:bool,reason:String):
	checks+=1
	if not ok:
		bad+=1
		printerr("Расхождение ",reason)

func open_reply(id:String,code:String):
	course.open(id)
	test(course.reply(code),id+" · "+code)

func load_old(position:Vector3):
	run.reset()
	run.d.player=position
	run.d.money=10000.
	run.d.tools=[0,1]
	run.d.bag[0]=4.2
	run.d.bag[3]=3.1
	run.d.progress[0]=1.
	run.d.cleared=1
	run.d.train=1.
	run.d.zone_clear[0]=1
	run.d.clock=19.+9.7/60.
	test(run.write_save(),"сохранение раннего формата")
	test(game.begin(true),"загрузка старого положения")
	course=game.route.local
	test(course.lit() and course.shipped(),"учтена полная расчистка")
	test(run.d.money==10000. and run.d.bag[0]==4.2 and run.d.bag[3]==3.1,"деньги и два сорта на месте")
	print("Загрузка ",position," → ",game.player.position)

func go():
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	run.save_path="user://station_legacy_test.sav"
	var p:=Vector3(12.57,.0,2.18)
	load_old(p)
	test(game.player.position.distance_to(p)>.25,"перенос из стены")
	for j in 35:await physics_frame
	test(game.player.is_on_floor(),"свободная опора")
	var q:=Vector3(11.45,.0,-3.)
	load_old(q)
	test(game.player.position==q,"свободная позиция сохранена")
	for j in 41:await physics_frame
	test(course.state.calls==1,"дежурный вызов в 19:10")
	open_reply("board","connect")
	open_reply("log","sign")
	open_reply("tower","leave")
	open_reply("box"+str(course.state.seal),"take_box")
	test(course.reply("unseal"),"пломба снята")
	open_reply("bench","fit")
	open_reply("key","call")
	for digit in course.answer():test(course.reply("pulse"+digit),"сигнал "+digit)
	test(course.reply("confirm_key"),"проверка")
	test(course.reply("signal"),"крыло")
	open_reply("yard","wire")
	open_reply("bench","jig2")
	test(run.d.crystals==3 and course.flags().count(true)==5,"получены только три кристалла")
	for i in 45:await physics_frame
	run.notice.connect(func(label,kind):print("Сообщение ",label," ",kind))
	print("Парковка ",game.fleet._find_bay(1,game.player.position)," на счету ",run.d.money, " в кабине ",run.d.riding)
	game.fleet.call_vehicle(1)

	var v=run.vehicle(1)
	if v.is_empty():
		test(false,"доступна стоянка у депо")
		quit(2)
		return
	test(run.d.money==8300.,"расчёт за снегоход")
	var receiver:Dictionary=run.new_device(1,Vector3(10.43,0.,-15.56))
	receiver.stock[4]=11.43
	receiver.stock[5]=9.6
	var stock:Array=receiver.stock.duplicate()
	game.fleet.refresh()
	game.player.warp(v.pos+Vector3.LEFT*1.76,1.51,-.14)
	game.fleet.mount(1)
	test(run.d.riding==1,"посадка")
	Input.action_press("north")
	for j in 1500:
		await physics_frame
		if game.player.position.z< -338.:break
	Input.action_release("north")
	for j in 65:await physics_frame
	test(game.route.land.station==null,"выгрузка на снегоходе")
	test(game.save_game() and game.begin(true),"загрузка с техникой вдали")
	test(run.d.riding==1 and game.route.land.station==null,"загружена кабина без станции")
	Input.action_press("south")
	for j in 1560:
		await physics_frame
		if game.player.position.z> -9.:break
	Input.action_release("south")
	for j in 68:await physics_frame
	test(game.route.land.station!=null,"вернулись на снегоходе")
	game.fleet.dismount()
	for j in 30:await physics_frame
	test(game.player.is_on_floor(),"выход на твёрдую землю")
	test(run.station(1).stock==stock and run.d.bag[0]==4.2 and run.d.bag[3]==3.1,"все четыре сорта")
	test(game.save_game() and game.begin(true),"загрузка рядом")
	course=game.route.local
	test(course.flags().count(true)==5 and course.state.jig==2,"станок и пять дел")
	for pair in [["key","signal"],["log","sign"],["yard","wire"],["board","connect"]]:
		course.open(pair[0])
		test(not course.reply(pair[1]),"исключён повтор "+pair[0])
	test(run.d.crystals==3 and is_equal_approx(run.d.money,8300.),"награда однократна")
	print("Станция на старом маршруте и снегоход ",checks," проверок, ошибок ",bad)
	if bad>0:quit(2)
	else:game._exit_clean()
