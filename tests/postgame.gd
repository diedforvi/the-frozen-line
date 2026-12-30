extends "res://tests/expedition.gd"
## От сохранения полного заезда, работа в отдельной копии. Скрипт не выдаёт
## финансов и не корректирует ни массу, ни доступность оборудования.
var checks:=0
var original_kg:=0.
var background:={}
var shape_before:={}
var hits_post:=0
var shoot_post:=false

func _expect(v:bool,what:String) -> bool:
	checks+=1
	if not v: _fail(what)
	return v

func _picture(tag_name:String) -> void:
	if not shoot_post or not failed.is_empty(): return
	await _advance(15)
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	var fname:="res://.cache/post_"+tag_name+".png"
	if pic.save_png(fname)!=OK: _fail("Ошибка снимка")

func _post_load() -> void:
	if not failed.is_empty(): return
	var snapshot:=_now()
	if not _expect(scene.save_game(),"Запись полигона"): return
	var meta:Dictionary=session.d.quarry.duplicate(true)
	if not _expect(scene.begin(true),"Возобновление полигона"): return
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	_check_restored(snapshot)
	_expect(session.d.quarry==meta,"Снимок монолита изменился")
	_expect(session.d.ice==background and session.d.progress==shape_before and session.d.cleared==500 and session.d.won,"Повреждён исходный состав")
	await _advance(12)

func _test_player() -> void:
	scene.open_menu("map")
	scene.ui._action("group",1)
	scene.ui._action("q_shape",1)
	scene.ui._action("q_ice",3)
	await _picture("order")
	scene.ui._action("q_order",null)
	await _advance(50)
	if not _expect(scene.ui.page=="" and session.d.quarry.active,"Не прислан монолит"):return
	_expect(not session.order_ice(0,0),"Повторная поставка поверх текущей")
	_expect(session.d.quarry.seed==1 and session.ice_kind(-1)==3 and scene.route.monolith!=null,"Поставка отличается")
	_expect(not scene.logistics.valid_position(Vector3(4.,0.,20.),1),"Принята постройка внутри глыбы")
	await _aim(Vector3(0.,2.38,20.))
	await _advance(15)
	await _picture("untouched")
	if not _expect(not player.probe.is_empty() and player.probe.collider.get_meta("ice_id",-42)==-1,"Прицел не видит монолит"): return
	var money_before:float=session.d.money
	var rotor:int=session.d.tool
	player.select(6)
	await _advance(50)
	_press("primary")
	await _advance(65)
	if not _expect(session.d.bag[3]>0. and session.d.quarry.progress>0. and session.d.quarry.progress<1.,"Первый удар буром не принят"):return
	print("Проба ",session.quarry_title(),"  ",C.ICE[session.ice_kind(-1)],"  ",session.d.bag,"  ",session.d.quarry.progress)
	var cut:Dictionary=scene.route.monolith.get_state()
	await _post_load()
	if not _expect(cut==scene.route.monolith.get_state(),"Утрачен сквозной проход"):return
	await _picture("carved")
	scene.open_menu("map")
	scene.ui._action("group",1)
	await _picture("active")
	scene.travel(401)
	await _post_load()
	_expect(scene.route.monolith==null,"Дальний участок загружен без роботов")
	_expect(scene.visit_quarry(),"Не удалось посетить текущую поставку")
	await _advance(20)
	_expect(cut==scene.route.monolith.get_state(),"Потерян срез при переходе")
	player.select(rotor)
	await _advance(42)
	# Возвращаем свободную плавильню, если рабочий маршрут завершён далеко от станции.
	if smelter.pos.distance_to(player.position)>40.:
		if not _expect(scene.logistics.relocate(0,player.position),"Не удалось доставить плавильню"): return
	var before:int=session.d.quarry.count
	for j in 35:
		if not session.d.quarry.active or not failed.is_empty(): break
		if S.weight(session.d.bag)>=session.value("bag")-.002:
			await _deliver_post()
			scene.visit_quarry()
			await _advance(25)
		var aim:Vector3=scene.route.monolith.next_target()
		if aim.distance_to(player.camera.global_position)>9.7:
			await _walk(Vector3(5.74,0.,aim.z))
		await _aim(aim)
		_press("primary")
		await _advance(67)
		hits_post+=1
	if not _expect(not session.d.quarry.active,"Ротор не смог завершить поставку"): return
	await _deliver_post()
	await _advance(160)
	_expect(session.d.quarry.count==before+1 and session.d.quarry.medals.get(9,0)==1,"Нет отметки за сорт")
	_expect(absf(session.d.mined-original_kg-session.d.quarry.kg)<.002,"Нарушена масса партии")
	_expect(session.d.money>money_before,"Не продана солёная вода")
	print("Ротор ",hits_post," ударов, ",session.d.quarry.kg," кг, ",session.d.money-money_before," ₽")
	await _post_load()

func _deliver_post() -> void:
	await _walk(smelter.pos+Vector3(-1.75,0.,1.89))
	await _aim(smelter.pos+Vector3.UP*1.1)
	_press("interact")
	await _advance(31)
	if not _expect(S.weight(session.d.bag)<.001 and scene.ui.page=="","Разгрузка полигона не прошла"): return

func _test_robot() -> void:
	if not failed.is_empty(): return
	_expect(scene.visit_quarry(4,5),"Вторая поставка не принята")
	await _advance(20)
	var kg:float=session.d.quarry.kg
	var added:float=session.d.auto_kg
	if not _expect(scene.logistics.build(5,Vector3(8.65,0.,24.67)),"Не построен «Паук»"): return
	for part in ["drill","drill","robot","robot","robot","drill"]:
		if session.upgrade_cost(part)>0: _expect(session.improve(part),"Не удалось купить "+part)
	var id:int=session.d.stations.back().id
	scene.open_menu("network",id)
	scene.ui._action("range",[session.station(id),-1,0])
	await _picture("robot")
	scene.close_menu()
	var total:float=scene.route.monolith.total_kg()
	var trips:int=0
	var least:float=1.
	var reloaded:=false
	for j in 6000:
		if not failed.is_empty():return
		await _advance(4)
		var s:Dictionary=session.station(id)
		if s.trips!=trips:
			trips=s.trips
			least=minf(least,session.d.quarry.progress)
		if trips==2 and not reloaded:
			scene.travel(206)
			await _advance(31)
			await _post_load()
			reloaded=true
		if not session.d.quarry.active and s.phase=="done": break
	if not _expect(not session.d.quarry.active and session.d.quarry.count==2,"Робот не закончил зону"): return
	_expect(least<.23 and trips>=7 and reloaded,"Полигон очищен за один выезд")
	_expect(absf(session.d.quarry.kg-kg-(session.d.auto_kg-added))<.003,"Масса второй партии не совпала")
	print("Паук  ",trips," рейсов, ",session.d.quarry.kg-kg," кг из ",total,", ",session.d.quarry.medals)
	await _post_load()

func _test_vehicle() -> void:
	if not failed.is_empty(): return
	_expect(scene.visit_quarry(3,4),"Третья поставка не принята")
	await _advance(42)
	var sold:float=session.d.sold
	var before:float=session.d.quarry.kg
	scene.open_menu("vehicles")
	scene.ui._action("call",5)
	await _advance(12)
	var v:Dictionary=session.vehicle(5)
	if not _expect(v.pos.distance_to(player.position)<6.5,"Нет места для «Вихря»"): return
	scene.fleet.mount(5)
	await _advance(15)
	if not _expect(session.d.riding==5,"Не удаётся сесть"): return
	Input.action_press("primary")
	for k in 195:
		await _advance(5)
		if not session.d.quarry.active or not failed.is_empty():break
	Input.action_release("primary")
	await _advance(220)
	_expect(session.d.quarry.count==3 and session.d.quarry.medals.size()==3,"Шнекоход не освободил монолит")
	_expect(absf(session.d.sold-sold-(session.d.quarry.kg-before))<.002,"Не реализована партия с машины")
	print("Вихрь  ",session.d.sold-sold," л.  ",session.d.quarry.kg," кг на полигоне")
	await _post_load()

func go() -> void:
	graphical=DisplayServer.get_name()!="headless"
	shoot_post=graphical
	goal=9
	folder="user://route_post_test/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.run.save_path="user://route_all_test.sav"
	if not scene.begin(true) or not scene.run.d.ride_played:
		printerr("Требуется полное прохождение tests/end_to_end.gd")
		quit(2)
		return
	session=scene.run
	session.save_path="user://route_post_test.sav"
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	original_kg=session.d.mined
	background=session.d.ice.duplicate(true)
	shape_before=session.d.progress.duplicate(true)
	await _advance(38)
	await _test_player()
	await _test_robot()
	await _test_vehicle()
	_release()
	print("Полигон ",checks," проверок   ",failed)
	quit(0 if failed.is_empty() else 2)

