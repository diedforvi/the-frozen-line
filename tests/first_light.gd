extends "res://tests/field_door.gd"
## Рейс после реальной покупки скребка. Режим full включает всю расчистку
## проёма. Для быстрых повторов берётся точка возврата из field_door.
var n:=0

func expect(ok:bool,desc:String) -> void:
	n+=1
	if not ok:_fail(desc)

func screenshot(name_text:String) -> void:
	if not graphical or not failed.is_empty():return
	await _advance(20)
	await _snap(name_text)

func go() -> void:
	graphical=DisplayServer.get_name()!="headless"
	folder="res://.cache/lights_%d/"%root.size.y
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.prefs.defaults()
	var full:bool="full" in OS.get_cmdline_user_args()
	scene.run.save_path="user://field_early.sav" if full else "user://field_door_early.sav"
	if not FileAccess.file_exists(scene.run.save_path):scene.run.save_path=SAVE if full else OUT
	if not scene.begin(true):
		printerr("Нужна точка входа. Пройдите field_trip -- 1 и field_door.")
		quit(2)
		return
	n+=1
	session=scene.run
	session.save_path="user://first_light_test_%d.sav"%root.size.y
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	if full: await _tour()
	if failed=="":await _inside()
	if failed=="":await _send()
	_release()
	var data:=_now()
	if failed!="":printerr("ОШИБКА ",failed," ",player.position," ",session.goal()," ",scene.prompt())
	print("Почта  ",n," проверок · ",data," · ",failed)
	quit(0 if failed.is_empty() else 2)

func _inside() -> void:
	session.d.clock=22.3
	session.d.weather=1
	scene.route.air.update_sky(22.3,1)
	var car=scene.route.cars[0]
	expect(session.d.cars[0].loot and session.d.cars[0].bonus,"чемодан и тайник уже открыты")
	expect(not session.d.cars[0].get("powered",false) and not car.ramp_blocked(),"вагон пока обесточен")
	await _walk(STAND)
	await _aim(L.HANDLE)
	await screenshot("01_entry")
	await _walk(Vector3(0.,0.,5.8))
	await _aim(Vector3(0.,2.16,-5.7))
	await screenshot("02_dark")
	expect(session.goal().contains("щиток"),"подсказка про свет")
	await _aim(car.breaker_pos())
	await _advance(12)
	await screenshot("03_before")
	expect(_tag()=="breaker" and "свет" in scene.prompt(),"доступ к автомату")
	var cash:float=session.d.money
	var jewels:int=session.d.crystals
	var amount:float=session.d.mined
	_press("interact")
	await _take_lever()
	await _advance(51)
	expect(session.d.cars[0].get("powered",false) and session.d.cars[0].get("switched",false),"щиток включён")
	expect(session.d.crystals==jewels+1 and session.d.lit==1,"первый кристалл")
	expect(session.d.mined==amount and session.d.money==cash,"свет сам не снимает лёд")
	await screenshot("04_breaker")
	_press("interact")
	await _advance(20)
	expect(session.d.crystals==jewels+1 and session.d.lit==1,"нет награды при повторе")
	await _aim(Vector3(0.,2.16,-5.7))
	await _advance(173)
	await screenshot("05_mail")
	var pos:Vector3=player.position
	expect(scene.save_game() and scene.begin(true),"сохранение со светом")
	player=scene.player
	smelter=session.d.stations[0]
	await _advance(20)
	expect(player.position.distance_to(pos)<.2 and session.d.lit==1,"возврат в вагон")
	expect(session.d.cars[0].powered and session.d.cars[0].switched,"оба флага загружены")
	await screenshot("06_reload")
	await _aim(scene.route.cars[0].breaker_pos())
	await _advance(14)
	expect(_tag()=="breaker","доступ после загрузки")
	_press("interact")
	await _advance(12)
	expect(session.d.crystals==jewels+1 and session.d.lit==1,"нет награды после загрузки")
	await _walk(Vector3(0.,0.,5.79))
	await _walk(Vector3(3.75,0.,5.8))

func _send() -> void:
	if S.weight(session.d.bag)<.05:
		await _aim(Vector3(1.84,1.35,4.23))
		await _advance(13)
		_press("primary")
		await _advance(50)
	var kg:=S.weight(session.d.bag)
	expect(kg>.001,"наполнить рюкзак скребком")
	var bag:Array=session.d.bag.duplicate()
	var totals:Array=smelter.stock.duplicate()
	for k in range(6):totals[k]+=bag[k]+session.d.processed[k]
	expect(scene.logistics.nearest(player.position,[0,1],5.).is_empty(),"вне обычного радиуса разгрузки")
	expect(scene.logistics.port_at(player.position)==0,"лоток у порога")
	await _aim(Vector3(1.54,1.4,5.86))
	await _advance(28)
	await screenshot("07_port")
	_press("transfer")
	await _advance(3)
	expect(S.weight(session.d.bag)<.0001 and session.d.cars[0].get("shipped",false),"ледяная посылка")
	expect(scene.logistics.swarm.units().is_empty(),"без дрона")
	scene.open_menu("map")
	var snapshot:Dictionary=session.d.duplicate(true)
	await screenshot("08_map")
	await _advance(91)
	expect(session.d==snapshot,"пауза в меню")
	scene.close_menu()
	while not failed and S.weight(smelter.stock)>.0001:await _advance()
	for k in range(6):expect(absf(session.d.processed[k]+smelter.stock[k]-totals[k])<.0001,"вес "+C.ICE[k])
	var due:float=smelter.bill
	var old:float=session.d.money
	_press("transfer")
	await _advance(3)
	expect(due>0. and is_equal_approx(session.d.money,old+due) and smelter.bill==0.,"выручка через лоток")
	old=session.d.money
	_press("transfer")
	expect(is_equal_approx(session.d.money,old),"повтор без денег")
	print("Лоток, дистанция ",player.position.distance_to(smelter.pos)," м  ·  ",kg," кг  ·  ",due," ₽")
	await _walk(Vector3(8.15,0.,2.1))
	await _aim(Vector3(0.,2.18,3.8))
	await _advance(220)
	await screenshot("09_exterior")
	expect(scene.save_game() and scene.begin(true),"повторная запись")
	player=scene.player
	smelter=session.d.stations[0]
	await _advance(12)
	expect(session.d.cars[0].powered and session.d.cars[0].shipped and is_equal_approx(session.d.money,old),"питание, приём и выручка при загрузке")

